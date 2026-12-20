import Foundation
import XCTest
@testable import XiangqiCore
@testable import XiangqiGame
@testable import XiangqiEngine

@MainActor
final class GameViewModelTests: XCTestCase {
    func testHumanMoveTriggersComputerAndAppliesBestMove() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake })
        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "e2")!)
        try await waitUntil { vm.state.history.count == 2 }
        XCTAssertEqual(vm.state.history.last?.move.uci, "h9g7")
        XCTAssertEqual(vm.state.sideToMove, .red)
    }

    func testUndoWhileThinkingDoesNotApplyStaleMove() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        fake.suspendsSearch = true
        let vm = GameViewModel(settings: settings, makeEngine: { fake })
        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "e2")!)
        try await waitUntil { vm.isThinking }
        await vm.undo()
        fake.resumeSearch()
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertTrue(vm.state.history.isEmpty)
        XCTAssertEqual(vm.state.sideToMove, .red)
        XCTAssertFalse(vm.isThinking)
    }

    func testPlayerIsRedMovesFirstAndStartsAtBottom() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake })

        XCTAssertEqual(vm.playerSide, .red)
        XCTAssertEqual(vm.state.sideToMove, .red)
        XCTAssertFalse(vm.boardFlipped)
        XCTAssertEqual(sideAtBottom(flipped: vm.boardFlipped), .red)

        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)

        XCTAssertEqual(vm.playerSide, .red)
        XCTAssertEqual(vm.state.sideToMove, .red)
        XCTAssertFalse(vm.boardFlipped)
        XCTAssertEqual(sideAtBottom(flipped: vm.boardFlipped), .red)
        XCTAssertTrue(vm.state.history.isEmpty)

        try await Task.sleep(for: .milliseconds(50))
        XCTAssertTrue(vm.state.history.isEmpty)
        XCTAssertFalse(vm.isThinking)

        vm.flipBoard()
        XCTAssertEqual(sideAtBottom(flipped: vm.boardFlipped), .black)

        await vm.startNewGame(difficulty: .grandmaster)
        XCTAssertFalse(vm.boardFlipped)
        XCTAssertEqual(sideAtBottom(flipped: vm.boardFlipped), .red)
    }

    /// Mirrors `BoardGeometry`: an unflipped board shows Red at the bottom,
    /// while a flipped board shows Black at the bottom.
    private func sideAtBottom(flipped: Bool) -> Side {
        flipped ? .black : .red
    }

    func testHintReturnsLegalMove() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h2e2")!,
            candidates: [Move(uci: "h2e2")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake })
        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)
        await vm.hint()
        XCTAssertEqual(vm.hintMove, Move(uci: "h2e2"))
    }

    func testEngineFailureSurfacesChineseError() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        fake.failsSearch = true
        fake.failsRestart = true

        let vm = GameViewModel(settings: settings, makeEngine: { fake })
        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "e2")!)

        try await waitUntil { vm.errorMessage != nil }
        XCTAssertFalse(vm.engineReady)
        XCTAssertEqual(vm.state.history.count, 1)
        XCTAssertFalse(vm.isThinking)
    }

    func testPlayerMovePlaysMoveSound() async {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake }, soundPlayer: sound)

        await vm.startNewGame(difficulty: .grandmaster)
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "e2")!)

        XCTAssertEqual(sound.played, [.move])
    }

    func testPlayerCapturePlaysCaptureSound() async {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake }, soundPlayer: sound)

        await vm.startNewGame(difficulty: .grandmaster)
        // 炮二打马：h7 的黑炮正好作炮架。
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "h9")!)

        XCTAssertEqual(sound.played, [.capture])
    }

    func testDisabledSoundPlaysNothing() async {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        settings.soundEnabled = false
        let sound = RecordingSoundPlayer()
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake }, soundPlayer: sound)

        await vm.startNewGame(difficulty: .grandmaster)
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "e2")!)

        XCTAssertTrue(sound.played.isEmpty)
    }

    func testComputerMovePlaysMoveSound() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake }, soundPlayer: sound)

        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "e2")!)
        try await waitUntil { vm.state.history.count == 2 }

        XCTAssertEqual(sound.played, [.move, .move])
    }

    func testHintStaysSilent() async {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h2e2")!,
            candidates: [Move(uci: "h2e2")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake }, soundPlayer: sound)

        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)
        await vm.hint()

        XCTAssertEqual(vm.hintMove, Move(uci: "h2e2"))
        XCTAssertTrue(sound.played.isEmpty)
    }

    func testUndoAndNewGameStaySilent() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "h9g7")!,
            candidates: [Move(uci: "h9g7")!]
        ))
        let vm = GameViewModel(settings: settings, makeEngine: { fake }, soundPlayer: sound)

        await vm.startEngine()
        await vm.startNewGame(difficulty: .grandmaster)

        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "e2")!)
        try await waitUntil { vm.state.history.count == 2 }
        XCTAssertEqual(sound.played, [.move, .move])

        await vm.undo()
        XCTAssertEqual(sound.played, [.move, .move])

        await vm.startNewGame(difficulty: .grandmaster)
        XCTAssertEqual(sound.played, [.move, .move])
    }

    func testPlayerCheckingMoveAnnouncesCheck() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let voice = RecordingVoiceAnnouncer()
        let state = try GameState(fen: "4k4/9/9/9/9/9/9/R8/9/3K5 w - - 0 1")
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            soundPlayer: sound,
            voiceAnnouncer: voice,
            initialState: state
        )

        vm.tap(Square(uci: "a2")!)
        vm.tap(Square(uci: "e2")!)

        XCTAssertEqual(sound.played, [.move])
        XCTAssertEqual(voice.announced, [.check])
    }

    func testCapturingCheckPlaysCaptureSoundAndAnnouncesCheck() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let voice = RecordingVoiceAnnouncer()
        let state = try GameState(fen: "4k4/9/9/9/9/9/9/R3r4/9/3K5 w - - 0 1")
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            soundPlayer: sound,
            voiceAnnouncer: voice,
            initialState: state
        )

        vm.tap(Square(uci: "a2")!)
        vm.tap(Square(uci: "e2")!)

        XCTAssertEqual(sound.played, [.capture])
        XCTAssertEqual(voice.announced, [.check])
    }

    func testComputerCheckingMoveAnnouncesCheck() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let voice = RecordingVoiceAnnouncer()
        let fake = FakeEngine(result: EngineSearchResult(
            bestMove: Move(uci: "a4d4")!,
            candidates: [Move(uci: "a4d4")!]
        ))
        let state = try GameState(fen: "4k4/9/9/9/9/r8/9/9/9/3K5 b - - 0 1")
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { fake },
            soundPlayer: sound,
            voiceAnnouncer: voice,
            initialState: state
        )

        await vm.startEngine()
        try await waitUntil { vm.state.history.count == 1 }

        XCTAssertEqual(sound.played, [.move])
        XCTAssertEqual(voice.announced, [.check])
    }

    func testSelfCheckAttemptAnnouncesInCheckWithoutMoving() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = RecordingSoundPlayer()
        let voice = RecordingVoiceAnnouncer()
        let state = try GameState(fen: "4k4/9/9/9/4r4/9/9/4R4/9/4K4 w - - 0 1")
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            soundPlayer: sound,
            voiceAnnouncer: voice,
            initialState: state
        )
        let before = vm.state.fen

        vm.tap(Square(uci: "e2")!)
        vm.tap(Square(uci: "d2")!)

        XCTAssertEqual(voice.announced, [.inCheck])
        XCTAssertTrue(sound.played.isEmpty)
        XCTAssertEqual(vm.state.fen, before)
        XCTAssertTrue(vm.state.history.isEmpty)
        XCTAssertNil(vm.selectedSquare)
    }

    func testIgnoringCheckAttemptAnnouncesInCheck() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let voice = RecordingVoiceAnnouncer()
        let state = try GameState(fen: "4k4/9/9/9/4r4/9/9/R8/9/4K4 w - - 0 1")
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            voiceAnnouncer: voice,
            initialState: state
        )
        let before = vm.state.fen

        vm.tap(Square(uci: "a2")!)
        vm.tap(Square(uci: "b2")!)

        XCTAssertEqual(voice.announced, [.inCheck])
        XCTAssertEqual(vm.state.fen, before)
    }

    func testQuietAndInvalidTapsStaySilent() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let voice = RecordingVoiceAnnouncer()
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            voiceAnnouncer: voice
        )

        // 非伪合法目标：静默，取消选中
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "a1")!)
        XCTAssertTrue(voice.announced.isEmpty)
        XCTAssertNil(vm.selectedSquare)

        // 点击己方棋子重新选中：静默
        vm.tap(Square(uci: "h2")!)
        vm.tap(Square(uci: "b2")!)
        XCTAssertTrue(voice.announced.isEmpty)
        XCTAssertEqual(vm.selectedSquare, Square(uci: "b2"))

        // 普通走棋（炮二平五）：静默
        vm.tap(Square(uci: "e2")!)
        XCTAssertTrue(voice.announced.isEmpty)
        XCTAssertEqual(vm.state.history.count, 1)
    }

    func testVoiceDisabledKeepsWoodSoundAndSilencesSelfCheckCue() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        settings.voiceEnabled = false
        let sound = RecordingSoundPlayer()
        let voice = RecordingVoiceAnnouncer()
        let checkState = try GameState(fen: "4k4/9/9/9/9/9/9/R8/9/3K5 w - - 0 1")
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            soundPlayer: sound,
            voiceAnnouncer: voice,
            initialState: checkState
        )
        vm.tap(Square(uci: "a2")!)
        vm.tap(Square(uci: "e2")!)
        XCTAssertEqual(sound.played, [.move])
        XCTAssertTrue(voice.announced.isEmpty)

        let pinnedState = try GameState(fen: "4k4/9/9/9/4r4/9/9/4R4/9/4K4 w - - 0 1")
        let pinnedVM = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            soundPlayer: sound,
            voiceAnnouncer: voice,
            initialState: pinnedState
        )
        pinnedVM.tap(Square(uci: "e2")!)
        pinnedVM.tap(Square(uci: "d2")!)
        XCTAssertTrue(voice.announced.isEmpty)
    }

    func testMoveSoundDisabledStillAnnouncesCheck() async throws {
        let settings = AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
        settings.soundEnabled = false
        let sound = RecordingSoundPlayer()
        let voice = RecordingVoiceAnnouncer()
        let state = try GameState(fen: "4k4/9/9/9/9/9/9/R8/9/3K5 w - - 0 1")
        let vm = GameViewModel(
            settings: settings,
            makeEngine: { FakeEngine(result: EngineSearchResult(
                bestMove: Move(uci: "h9g7")!,
                candidates: [Move(uci: "h9g7")!]
            )) },
            soundPlayer: sound,
            voiceAnnouncer: voice,
            initialState: state
        )

        vm.tap(Square(uci: "a2")!)
        vm.tap(Square(uci: "e2")!)

        XCTAssertTrue(sound.played.isEmpty)
        XCTAssertEqual(voice.announced, [.check])
    }

    private func waitUntil(
        timeout: TimeInterval = 2,
        _ condition: @MainActor () -> Bool
    ) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            if Date() >= deadline {
                throw TestError.timeout
            }
            try await Task.sleep(for: .milliseconds(10))
        }
    }
}

@MainActor
private final class FakeEngine: EngineProtocol {
    var result: EngineSearchResult
    var suspendsSearch = false
    var failsSearch = false
    var failsRestart = false

    private var startCount = 0
    private var searchContinuation: CheckedContinuation<EngineSearchResult, Error>?

    init(result: EngineSearchResult) {
        self.result = result
    }

    func start(threads: Int, hashMB: Int) async throws {
        startCount += 1
        if startCount > 1 && failsRestart {
            throw TestError.startFailed
        }
    }

    func newGame() async throws {}

    func search(
        moves: [Move],
        limit: SearchLimit,
        multiPV: Int,
        onInfo: @escaping @Sendable (EngineInfo) -> Void
    ) async throws -> EngineSearchResult {
        if failsSearch {
            throw TestError.searchFailed
        }
        if suspendsSearch {
            return try await withCheckedThrowingContinuation { continuation in
                self.searchContinuation = continuation
            }
        }
        onInfo(EngineInfo(
            depth: 1,
            score: .centipawns(0),
            pv: [result.bestMove]
        ))
        return result
    }

    func stop() async {
        resumeSearch()
    }

    func quit() async {}

    func resumeSearch() {
        guard let continuation = searchContinuation else {
            return
        }
        searchContinuation = nil
        continuation.resume(returning: result)
    }
}

private enum TestError: Error {
    case timeout
    case startFailed
    case searchFailed
}

@MainActor
private final class RecordingSoundPlayer: MoveSoundPlaying {
    private(set) var played: [MoveSound] = []

    func play(_ sound: MoveSound) {
        played.append(sound)
    }
}

@MainActor
private final class RecordingVoiceAnnouncer: VoiceAnnouncing {
    private(set) var announced: [VoiceCue] = []

    func announce(_ cue: VoiceCue) {
        announced.append(cue)
    }
}
