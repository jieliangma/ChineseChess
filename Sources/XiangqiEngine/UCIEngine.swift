import Darwin
import Foundation
import XiangqiCore

public enum EngineError: Error, Equatable, Sendable {
    case notRunning
    case launchFailed(String)
    case timeout
    case terminated(Int32)
    case noBestMove
    case invalidCommand(String)
}

struct UCIOutputBuffer {
    private var buffer = ""

    mutating func append(_ data: Data) -> [String] {
        buffer += String(decoding: data, as: UTF8.self)
        var lines: [String] = []

        while let newline = buffer.firstIndex(of: "\n") {
            let line = String(buffer[..<newline])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            buffer.removeSubrange(buffer.startIndex...newline)
            if !line.isEmpty {
                lines.append(line)
            }
        }

        return lines
    }

    mutating func reset() {
        buffer.removeAll(keepingCapacity: true)
    }
}

public actor UCIEngine: EngineProtocol {
    private let executableURL: URL
    private let networkURL: URL

    private var process: Process?
    private var processToken: UUID?
    private var inputPipe: Pipe?
    private var outputPipe: Pipe?
    private var outputContinuation: AsyncStream<Data>.Continuation?
    private var readTask: Task<Void, Never>?
    private var lineBuffer = UCIOutputBuffer()

    private var startupWait: StartupWait?
    private var activeSearch: SearchContext?
    private var stopWaiters: [CheckedContinuation<Void, Never>] = []

    public init(executableURL: URL, networkURL: URL) {
        self.executableURL = executableURL
        self.networkURL = networkURL
    }

    public func start(threads: Int, hashMB: Int) async throws {
        teardown()

        guard FileManager.default.isExecutableFile(atPath: executableURL.path) else {
            throw EngineError.launchFailed("找不到引擎：\(executableURL.path)")
        }

        // A dead engine pipe must surface as a recoverable error, not kill the app.
        _ = Darwin.signal(SIGPIPE, SIG_IGN)

        let process = Process()
        process.executableURL = executableURL

        let input = Pipe()
        let output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            throw EngineError.launchFailed(error.localizedDescription)
        }

        let token = UUID()
        self.process = process
        self.processToken = token
        self.inputPipe = input
        self.outputPipe = output
        self.lineBuffer.reset()

        process.terminationHandler = { [weak self] terminatedProcess in
            let status = terminatedProcess.terminationStatus
            Task { await self?.handleTermination(token: token, status: status) }
        }

        let (stream, continuation) = AsyncStream<Data>.makeStream()
        outputContinuation = continuation
        output.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty {
                continuation.yield(data)
            }
        }

        readTask = Task { [weak self] in
            for await data in stream {
                await self?.consume(data)
            }
        }

        do {
            try await request("uci", token: "uciok", timeout: .seconds(10))
            send(UCIProtocol.setOption("EvalFile", value: networkURL.path))
            send(UCIProtocol.setOption("Threads", value: String(threads)))
            send(UCIProtocol.setOption("Hash", value: String(hashMB)))
            try await request("isready", token: "readyok", timeout: .seconds(10))
        } catch {
            teardown()
            throw error
        }
    }

    public func newGame() async throws {
        guard process?.isRunning == true else {
            throw EngineError.notRunning
        }
        guard activeSearch == nil else {
            throw EngineError.invalidCommand("search already active")
        }
        send("ucinewgame")
        try await request("isready", token: "readyok", timeout: .seconds(10))
    }

    public func search(
        moves: [Move],
        limit: SearchLimit,
        multiPV: Int,
        onInfo: @escaping @Sendable (EngineInfo) -> Void
    ) async throws -> EngineSearchResult {
        guard process?.isRunning == true, startupWait == nil else {
            throw EngineError.notRunning
        }
        guard activeSearch == nil else {
            throw EngineError.invalidCommand("search already active")
        }

        let search = SearchContext(multiPV: multiPV, onInfo: onInfo)
        activeSearch = search

        send(UCIProtocol.setOption("MultiPV", value: String(multiPV)))
        send(UCIProtocol.position(moves: moves))
        send(UCIProtocol.go(limit))

        return try await withCheckedThrowingContinuation { continuation in
            search.continuation = continuation
        }
    }

    public func stop() async {
        guard let search = activeSearch else {
            return
        }

        send("stop")
        search.timeoutTask?.cancel()
        search.timeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else {
                return
            }
            await self?.abortSearch(search)
        }

        await withCheckedContinuation { continuation in
            if activeSearch == nil {
                continuation.resume()
            } else {
                stopWaiters.append(continuation)
            }
        }
    }

    public func quit() async {
        guard let process, process.isRunning else {
            teardown()
            return
        }

        send("quit")
        try? await Task.sleep(for: .milliseconds(200))
        if process.isRunning {
            process.terminate()
        }
        teardown()
    }

    private func request(_ command: String, token: String, timeout: Duration) async throws {
        guard process?.isRunning == true else {
            throw EngineError.notRunning
        }
        guard startupWait == nil else {
            throw EngineError.invalidCommand("startup wait already active")
        }

        let wait = StartupWait(token: token)
        startupWait = wait
        wait.timeoutTask = Task { [weak self] in
            try? await Task.sleep(for: timeout)
            guard !Task.isCancelled else {
                return
            }
            await self?.timeoutStartup(wait)
        }

        send(command)
        try await withCheckedThrowingContinuation { continuation in
            wait.continuation = continuation
        }
    }

    private func send(_ command: String) {
        guard let process, process.isRunning, let inputPipe else {
            return
        }
        do {
            try inputPipe.fileHandleForWriting.write(
                contentsOf: Data((command + "\n").utf8)
            )
        } catch {
            // The termination handler reports the engine failure to the caller.
        }
    }

    private func consume(_ data: Data) {
        for line in lineBuffer.append(data) {
            guard let output = UCIProtocol.parse(line) else {
                continue
            }

            switch output {
            case .uciok:
                completeStartup(token: "uciok")
            case .readyok:
                completeStartup(token: "readyok")
            case .info(let info):
                handleInfo(info)
            case .bestMove(let move, _):
                finishSearch(move: move)
            case .id, .option, .other:
                break
            }
        }
    }

    private func completeStartup(token: String) {
        guard let wait = startupWait, wait.token == token else {
            return
        }
        startupWait = nil
        wait.finish(.success(()))
    }

    private func timeoutStartup(_ wait: StartupWait) {
        guard startupWait === wait, !wait.isFinished else {
            return
        }
        startupWait = nil
        wait.finish(.failure(EngineError.timeout))
        terminateProcess()
    }

    private func handleInfo(_ info: EngineInfo) {
        guard let search = activeSearch, !search.isFinished else {
            return
        }
        if let firstMove = info.pv.first {
            search.candidatesByPV[info.multipv] = firstMove
        }
        search.onInfo(info)
    }

    private func finishSearch(move: Move?) {
        guard let search = activeSearch else {
            return
        }
        activeSearch = nil

        guard let move else {
            search.finish(.failure(EngineError.noBestMove))
            resumeStopWaiters()
            return
        }

        var candidates: [Move] = []
        for key in search.candidatesByPV.keys.sorted() {
            if let candidate = search.candidatesByPV[key], !candidates.contains(candidate) {
                candidates.append(candidate)
            }
        }
        if candidates.isEmpty {
            candidates = [move]
        }

        search.finish(.success(EngineSearchResult(bestMove: move, candidates: candidates)))
        resumeStopWaiters()
    }

    private func abortSearch(_ search: SearchContext) {
        guard activeSearch === search, !search.isFinished else {
            return
        }
        activeSearch = nil
        search.finish(.failure(EngineError.timeout))
        terminateProcess()
        resumeStopWaiters()
    }

    private func resumeStopWaiters() {
        guard !stopWaiters.isEmpty else {
            return
        }
        let waiters = stopWaiters
        stopWaiters.removeAll()
        for waiter in waiters {
            waiter.resume()
        }
    }

    private func terminateProcess() {
        if let process, process.isRunning {
            process.terminate()
        }
    }

    private func handleTermination(token: UUID, status: Int32) {
        guard processToken == token else {
            return
        }

        cleanupProcessState()

        if let wait = startupWait {
            startupWait = nil
            wait.finish(.failure(EngineError.terminated(status)))
        }
        if let search = activeSearch {
            activeSearch = nil
            search.finish(.failure(EngineError.terminated(status)))
        }
        resumeStopWaiters()
    }

    private func teardown() {
        if let process, process.isRunning {
            process.terminate()
        }
        cleanupProcessState()

        if let wait = startupWait {
            startupWait = nil
            wait.finish(.failure(EngineError.notRunning))
        }
        if let search = activeSearch {
            activeSearch = nil
            search.finish(.failure(EngineError.notRunning))
        }
        resumeStopWaiters()
    }

    private func cleanupProcessState() {
        outputPipe?.fileHandleForReading.readabilityHandler = nil
        outputContinuation?.finish()
        outputContinuation = nil
        readTask?.cancel()
        readTask = nil
        inputPipe = nil
        outputPipe = nil
        process = nil
        processToken = nil
        lineBuffer.reset()
    }
}

private final class StartupWait: @unchecked Sendable {
    let token: String
    var continuation: CheckedContinuation<Void, Error>?
    var timeoutTask: Task<Void, Never>?
    var isFinished = false

    init(token: String) {
        self.token = token
    }

    func finish(_ result: Result<Void, Error>) {
        guard !isFinished else {
            return
        }
        isFinished = true
        timeoutTask?.cancel()
        continuation?.resume(with: result)
        continuation = nil
    }
}

private final class SearchContext: @unchecked Sendable {
    let multiPV: Int
    let onInfo: @Sendable (EngineInfo) -> Void
    var continuation: CheckedContinuation<EngineSearchResult, Error>?
    var candidatesByPV: [Int: Move] = [:]
    var timeoutTask: Task<Void, Never>?
    var isFinished = false

    init(multiPV: Int, onInfo: @escaping @Sendable (EngineInfo) -> Void) {
        self.multiPV = multiPV
        self.onInfo = onInfo
    }

    func finish(_ result: Result<EngineSearchResult, Error>) {
        guard !isFinished else {
            return
        }
        isFinished = true
        timeoutTask?.cancel()
        continuation?.resume(with: result)
        continuation = nil
    }
}
