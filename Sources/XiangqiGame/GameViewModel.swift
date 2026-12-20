import Foundation
import Observation
import XiangqiCore
import XiangqiEngine

@MainActor
@Observable
public final class GameViewModel {
    public private(set) var state: GameState
    public let playerSide: Side = .red
    public var difficulty: Difficulty
    public private(set) var selectedSquare: Square?
    public private(set) var legalTargets: Set<Square> = []
    public private(set) var isThinking = false
    public private(set) var isHinting = false
    public private(set) var hintMove: Move?
    public private(set) var engineInfo: EngineInfo?
    public private(set) var errorMessage: String?
    // The unflipped board has Red at the bottom and Black at the top.
    // The player is always Red and moves first, so new games start
    // unflipped; the user can still flip the board manually.
    public private(set) var boardFlipped = false
    public private(set) var engineReady = false
    public var isNewGamePresented = false

    public let settings: AppSettings

    private let makeEngine: @MainActor () throws -> any EngineProtocol
    private let soundPlayer: (any MoveSoundPlaying)?
    private let voiceAnnouncer: (any VoiceAnnouncing)?
    private var engine: (any EngineProtocol)?
    private var searchGeneration = 0
    private var engineRestartAttempted = false
    private var engineScoreForDisplay: EngineScore?

    private var computerSide: Side {
        playerSide.opponent
    }

    public init(
        settings: AppSettings,
        makeEngine: @escaping @MainActor () throws -> any EngineProtocol,
        soundPlayer: (any MoveSoundPlaying)? = nil,
        voiceAnnouncer: (any VoiceAnnouncing)? = nil,
        initialState: GameState = GameState()
    ) {
        self.settings = settings
        self.makeEngine = makeEngine
        self.soundPlayer = soundPlayer
        self.voiceAnnouncer = voiceAnnouncer
        self.state = initialState
        self.difficulty = settings.difficulty
    }

    public func startEngine() async {
        guard engine == nil else {
            return
        }

        do {
            let newEngine = try makeEngine()
            engine = newEngine
            try await newEngine.start(
                threads: settings.threads,
                hashMB: settings.hashMB
            )
            engineReady = true
            engineRestartAttempted = false
            triggerComputerMoveIfNeeded()
        } catch {
            engine = nil
            engineReady = false
            errorMessage = "引擎启动失败：\(errorText(error))"
        }
    }

    public func startNewGame(difficulty: Difficulty) async {
        searchGeneration &+= 1
        isThinking = false
        isHinting = false
        selectedSquare = nil
        legalTargets = []
        hintMove = nil
        engineInfo = nil
        engineScoreForDisplay = nil

        if engineReady, let engine {
            await engine.stop()
            try? await engine.newGame()
        }

        state = GameState()
        self.difficulty = difficulty
        settings.difficulty = difficulty
        boardFlipped = false

        if engineReady {
            triggerComputerMoveIfNeeded()
        }
    }

    public func tap(_ square: Square) {
        guard state.result == nil,
              !isThinking,
              !isHinting,
              state.sideToMove == playerSide else {
            return
        }

        hintMove = nil

        if let piece = state.board[square], piece.side == playerSide {
            selectedSquare = square
            legalTargets = Set(state.legalMoves(from: square).map(\.to))
            return
        }

        guard let from = selectedSquare,
              legalTargets.contains(square),
              let move = state.legalMoves(from: from).first(where: { $0.to == square }) else {
            if let from = selectedSquare,
               settings.voiceEnabled,
               state.isSelfCheckMove(Move(from: from, to: square)) {
                voiceAnnouncer?.announce(.inCheck)
            }
            selectedSquare = nil
            legalTargets = []
            return
        }

        do {
            let record = try state.makeMove(move)
            playSound(for: record)
            announceCheckIfNeeded(for: record)
            selectedSquare = nil
            legalTargets = []
            hintMove = nil
            engineInfo = nil
            engineScoreForDisplay = nil
            triggerComputerMoveIfNeeded()
        } catch {
            errorMessage = "无法走这步棋"
        }
    }

    public func undo() async {
        searchGeneration &+= 1
        isThinking = false
        isHinting = false
        selectedSquare = nil
        legalTargets = []
        hintMove = nil
        engineInfo = nil
        engineScoreForDisplay = nil

        if engineReady, let engine {
            await engine.stop()
        }

        guard !state.history.isEmpty else {
            return
        }

        _ = state.undoLastMove()
        while state.sideToMove != playerSide, state.undoLastMove() != nil {}

        if state.result == nil, state.sideToMove == computerSide {
            triggerComputerMoveIfNeeded()
        }
    }

    public func hint() async {
        guard state.result == nil,
              state.sideToMove == playerSide,
              !isThinking,
              !isHinting,
              engineReady,
              let engine else {
            return
        }

        isHinting = true
        let generation = searchGeneration
        let moves = state.history.map(\.move)

        do {
            let result = try await engine.search(
                moves: moves,
                limit: .movetime(1_000),
                multiPV: 1,
                onInfo: { _ in }
            )

            guard generation == searchGeneration else {
                return
            }
            guard state.result == nil, state.legalMoves.contains(result.bestMove) else {
                errorMessage = "提示失败：引擎返回了非法走法"
                isHinting = false
                return
            }
            hintMove = result.bestMove
        } catch {
            if generation == searchGeneration {
                errorMessage = "提示失败：\(errorText(error))"
            }
        }

        if generation == searchGeneration {
            isHinting = false
        }
    }

    public func resign() {
        guard state.result == nil else {
            return
        }

        searchGeneration &+= 1
        state.resign(playerSide)
        isThinking = false
        isHinting = false
        selectedSquare = nil
        legalTargets = []
        hintMove = nil
        engineInfo = nil
        engineScoreForDisplay = nil

        if let engine {
            Task { await engine.stop() }
        }
    }

    public func flipBoard() {
        boardFlipped.toggle()
    }

    public func chooseDifficulty(_ difficulty: Difficulty) {
        self.difficulty = difficulty
        settings.difficulty = difficulty
    }

    public func dismissError() {
        errorMessage = nil
    }

    public var statusText: String {
        if let result = state.result {
            switch result {
            case .win(let winner, let reason):
                let outcome = winner == playerSide ? "你赢了" : "你输了"
                return "\(outcome) · \(winReasonText(reason))"
            case .draw(let reason):
                return "和棋 · \(drawReasonText(reason))"
            }
        }

        if isThinking {
            return "电脑思考中…"
        }
        if isHinting {
            return "正在计算提示…"
        }
        if state.sideToMove == playerSide {
            return state.isInCheck ? "将军！" : "轮到你走"
        }
        if !engineReady {
            return "引擎准备中…"
        }
        return state.isInCheck ? "将军！" : "轮到电脑"
    }

    public var displayedEngineStatus: String? {
        guard let info = engineInfo else {
            return nil
        }

        var parts: [String] = []
        if let depth = info.depth {
            parts.append("深度 \(depth)")
        }
        if let score = engineScoreForDisplay {
            switch score {
            case .centipawns(let value):
                parts.append("评分 " + String(format: "%+.2f", Double(value) / 100.0))
            case .mate(let moves):
                if moves == 0 {
                    parts.append("绝杀")
                } else {
                    parts.append("绝杀 \(moves > 0 ? "红方" : "黑方") \(abs(moves)) 步")
                }
            }
        }

        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func playSound(for record: MoveRecord) {
        guard settings.soundEnabled else {
            return
        }
        soundPlayer?.play(record.captured == nil ? .move : .capture)
    }

    private func announceCheckIfNeeded(for record: MoveRecord) {
        guard settings.voiceEnabled, record.wasCheck else {
            return
        }
        voiceAnnouncer?.announce(.check)
    }

    private func triggerComputerMoveIfNeeded() {
        guard engineReady,
              engine != nil,
              !isThinking,
              !isHinting,
              state.result == nil,
              state.sideToMove == computerSide else {
            return
        }

        isThinking = true
        let generation = searchGeneration
        Task { @MainActor [weak self] in
            await self?.runComputerMove(generation: generation)
        }
    }

    private func runComputerMove(generation: Int) async {
        guard generation == searchGeneration else {
            return
        }
        guard let engine,
              engineReady,
              state.result == nil,
              state.sideToMove == computerSide else {
            if generation == searchGeneration {
                isThinking = false
            }
            return
        }

        let moves = state.history.map(\.move)
        let sideAtSearch = state.sideToMove
        let limit = difficulty.searchLimit(
            maxThinkTimeSeconds: settings.maxThinkTimeSeconds
        )
        let multiPV = difficulty.multiPV
        let randomizes = difficulty.randomizesTopMoves
        engineInfo = nil
        engineScoreForDisplay = nil

        do {
            let result = try await engine.search(
                moves: moves,
                limit: limit,
                multiPV: multiPV
            ) { [weak self] info in
                Task { @MainActor [weak self] in
                    guard let self,
                          generation == self.searchGeneration,
                          self.isThinking,
                          info.multipv == 1 else {
                        return
                    }
                    self.engineInfo = info
                    if let score = info.score {
                        self.engineScoreForDisplay = Self.redPerspective(
                            score,
                            sideToMove: sideAtSearch
                        )
                    }
                }
            }

            guard generation == searchGeneration else {
                return
            }
            guard state.result == nil, state.sideToMove == computerSide else {
                isThinking = false
                return
            }

            let legal = state.legalMoves
            let candidates = result.candidates.filter { legal.contains($0) }
            let chosen: Move
            if randomizes, !candidates.isEmpty {
                chosen = candidates.randomElement()!
            } else {
                chosen = result.bestMove
            }

            guard legal.contains(chosen) else {
                isThinking = false
                errorMessage = "引擎返回了非法走法"
                return
            }

            do {
                let record = try state.makeMove(chosen)
                playSound(for: record)
                announceCheckIfNeeded(for: record)
            } catch {
                isThinking = false
                errorMessage = "无法应用引擎走法"
                return
            }

            isThinking = false
            engineInfo = nil
            engineScoreForDisplay = nil
        } catch {
            guard generation == searchGeneration else {
                return
            }
            isThinking = false
            engineInfo = nil
            engineScoreForDisplay = nil
            await handleEngineFailure(error, generation: generation)
        }
    }

    private func handleEngineFailure(_ error: Error, generation: Int) async {
        guard generation == searchGeneration else {
            return
        }

        if !engineRestartAttempted, let engine {
            engineRestartAttempted = true
            engineReady = false
            do {
                try await engine.start(
                    threads: settings.threads,
                    hashMB: settings.hashMB
                )
                engineReady = true
                errorMessage = nil
                triggerComputerMoveIfNeeded()
                return
            } catch {
                // Fall through to the unavailable state.
            }
        }

        engineReady = false
        errorMessage = "引擎不可用：\(errorText(error))"
    }

    private func errorText(_ error: Error) -> String {
        guard let engineError = error as? EngineError else {
            return error.localizedDescription
        }

        switch engineError {
        case .notRunning:
            return "引擎未运行"
        case .launchFailed(let message):
            return message
        case .timeout:
            return "引擎响应超时"
        case .terminated(let status):
            return "引擎进程已退出（\(status)）"
        case .noBestMove:
            return "引擎没有返回走法"
        case .invalidCommand(let message):
            return message
        }
    }

    private static func redPerspective(_ score: EngineScore, sideToMove: Side) -> EngineScore {
        guard sideToMove == .black else {
            return score
        }
        switch score {
        case .centipawns(let value):
            return .centipawns(-value)
        case .mate(let moves):
            return .mate(-moves)
        }
    }

    private func winReasonText(_ reason: WinReason) -> String {
        switch reason {
        case .checkmate: return "绝杀"
        case .stalemate: return "困毙"
        case .resignation: return "认输"
        }
    }

    private func drawReasonText(_ reason: DrawReason) -> String {
        switch reason {
        case .threefoldRepetition: return "三次重复"
        case .sixtyMoveRule: return "120 回合无吃子"
        }
    }
}
