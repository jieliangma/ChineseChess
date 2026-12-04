import Foundation
import XCTest
@testable import XiangqiCore
@testable import XiangqiEngine

final class UCIEngineTests: XCTestCase {
    func testStartSearchAndQuit() async throws {
        let stub = try makeStubEngine()
        defer { try? FileManager.default.removeItem(at: stub) }

        let engine = UCIEngine(executableURL: stub, networkURL: stub)
        try await engine.start(threads: 1, hashMB: 16)
        let result = try await engine.search(moves: [], limit: .depth(1), multiPV: 1) { _ in }
        XCTAssertEqual(result.bestMove, Move(uci: "h2e2"))
        await engine.quit()
    }

    func testMissingExecutableFails() async {
        let engine = UCIEngine(
            executableURL: URL(fileURLWithPath: "/nonexistent/pikafish"),
            networkURL: URL(fileURLWithPath: "/nonexistent/pikafish.nnue")
        )
        do {
            try await engine.start(threads: 1, hashMB: 16)
            XCTFail("expected failure")
        } catch {
            // expected
        }
    }

    func testPartialStdoutLinesAreReassembled() {
        var buffer = UCIOutputBuffer()
        XCTAssertEqual(buffer.append(Data("info depth 1 score cp ".utf8)), [])
        XCTAssertEqual(
            buffer.append(Data("0 pv h2e2\nbestmove h2e2\n".utf8)),
            ["info depth 1 score cp 0 pv h2e2", "bestmove h2e2"]
        )
    }

    func testStopWaitsForPendingBestMoveBeforeNewGame() async throws {
        let stub = try makeSlowStubEngine()
        defer { try? FileManager.default.removeItem(at: stub) }

        let engine = UCIEngine(executableURL: stub, networkURL: stub)
        try await engine.start(threads: 1, hashMB: 16)

        let (infos, infoContinuation) = AsyncStream<Void>.makeStream()
        let searchTask = Task {
            try await engine.search(moves: [], limit: .depth(1), multiPV: 1) { _ in
                infoContinuation.yield()
            }
        }

        var iterator = infos.makeAsyncIterator()
        _ = await iterator.next()

        await engine.stop()
        try await engine.newGame()

        _ = try? await searchTask.value
        await engine.quit()
    }

    func testStopAfterClosedStdinDoesNotCrash() async throws {
        let stub = try makeClosedStdinStubEngine()
        defer { try? FileManager.default.removeItem(at: stub) }

        let engine = UCIEngine(executableURL: stub, networkURL: stub)
        try await engine.start(threads: 1, hashMB: 16)

        let (infos, infoContinuation) = AsyncStream<Void>.makeStream()
        let searchTask = Task {
            try await engine.search(moves: [], limit: .depth(1), multiPV: 1) { _ in
                infoContinuation.yield()
            }
        }

        var iterator = infos.makeAsyncIterator()
        _ = await iterator.next()

        await engine.stop()
        await engine.quit()
        _ = try? await searchTask.value
    }

    private func makeStubEngine() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pikafish-stub-\(UUID().uuidString).sh")
        let script = """
        #!/bin/sh
        while IFS= read -r line; do
          case "$line" in
            uci)
              printf 'id name Stub Engine\\n'
              printf 'option name Threads type spin default 1 min 1 max 8\\n'
              printf 'uciok\\n'
              ;;
            isready)
              printf 'readyok\\n'
              ;;
            go*)
              printf 'info depth 1 seldepth 1 multipv 1 score cp 0 nodes 1 pv h2e2\\n'
              printf 'bestmove h2e2\\n'
              ;;
            stop)
              printf 'bestmove h2e2\\n'
              ;;
            quit)
              exit 0
              ;;
          esac
        done
        """
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: url.path
        )
        return url
    }

    private func makeSlowStubEngine() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pikafish-slow-\(UUID().uuidString).sh")
        let script = """
        #!/bin/sh
        while IFS= read -r line; do
          case "$line" in
            uci)
              printf 'id name Slow Stub\\n'
              printf 'uciok\\n'
              ;;
            isready)
              printf 'readyok\\n'
              ;;
            go*)
              printf 'info depth 1 seldepth 1 multipv 1 score cp 0 nodes 1 pv h2e2\\n'
              sleep 0.35
              printf 'bestmove h2e2\\n'
              ;;
            quit)
              exit 0
              ;;
          esac
        done
        """
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: url.path
        )
        return url
    }

    private func makeClosedStdinStubEngine() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pikafish-closed-stdin-\(UUID().uuidString).sh")
        let script = """
        #!/bin/sh
        while IFS= read -r line; do
          case "$line" in
            uci)
              printf 'id name Closed Stdin Stub\\n'
              printf 'uciok\\n'
              ;;
            isready)
              printf 'readyok\\n'
              ;;
            go*)
              printf 'info depth 1 seldepth 1 multipv 1 score cp 0 nodes 1 pv h2e2\\n'
              exec 0<&-
              sleep 100
              ;;
          esac
        done
        """
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: url.path
        )
        return url
    }
}
