import XCTest
@testable import XiangqiCore

final class GameStateTests: XCTestCase {
    func testMakeAndUndoRestoreStartPosition() throws {
        var game = GameState()
        let record = try game.makeMove(Move(uci: "h2e2")!)
        XCTAssertEqual(record.notation, "炮二平五")
        XCTAssertEqual(game.sideToMove, .black)
        XCTAssertEqual(game.history.count, 1)
        XCTAssertEqual(game.undoLastMove()?.move.uci, "h2e2")
        XCTAssertEqual(game.board.placementFEN, Board().placementFEN)
        XCTAssertEqual(game.sideToMove, .red)
        XCTAssertTrue(game.history.isEmpty)
        XCTAssertNil(game.result)
    }

    func testCheckmateFEN() throws {
        let game = try GameState(fen: "4k4/3aRa3/3C1C3/9/9/9/9/9/9/3KR4 b - - 0 1")
        XCTAssertEqual(game.result, .win(.red, .checkmate))
    }

    func testStalemateIsLossForSideToMove() throws {
        let game = try GameState(fen: "4k4/3R1R3/9/9/9/9/9/9/9/3K5 b - - 0 1")
        XCTAssertEqual(game.result, .win(.red, .stalemate))
    }

    func testThreefoldRepetitionDraw() throws {
        var game = GameState()
        for uci in ["b0c2", "b9c7", "c2b0", "c7b9", "b0c2", "b9c7", "c2b0", "c7b9"] {
            try game.makeMove(Move(uci: uci)!)
        }
        XCTAssertEqual(game.result, .draw(.threefoldRepetition))
    }

    func testSixtyMoveRuleDraw() throws {
        let start = "rnbakabnr/9/1c5c1/p1p1p1p1p/9/9/P1P1P1P1P/1C5C1/9/RNBAKABNR w - - 119 60"
        var game = try GameState(fen: start)
        try game.makeMove(Move(uci: "b0c2")!)
        XCTAssertEqual(game.result, .draw(.sixtyMoveRule))
    }

    func testResignation() {
        var game = GameState()
        game.resign(.red)
        XCTAssertEqual(game.result, .win(.black, .resignation))
    }

    func testIllegalMoveIsRejected() {
        var game = GameState()
        XCTAssertThrowsError(try game.makeMove(Move(uci: "a0a5")!)) { error in
            XCTAssertEqual(error as? GameStateError, .illegalMove)
        }
    }

    func testFENRoundTripPreservesTurnAndClocks() throws {
        let fen = "rnbakabnr/9/1c5c1/p1p1p1p1p/9/9/P1P1P1P1P/1C5C1/9/RNBAKABNR b - - 7 23"
        XCTAssertEqual(try GameState(fen: fen).fen, fen)
    }

    func testSelfCheckMoveDetectsPinnedPiece() throws {
        let game = try GameState(fen: "4k4/9/9/9/4r4/9/9/4R4/9/4K4 w - - 0 1")
        let before = game.fen
        XCTAssertTrue(game.isSelfCheckMove(Move(uci: "e2d2")!))
        XCTAssertFalse(game.isSelfCheckMove(Move(uci: "e2e3")!))
        XCTAssertFalse(game.isSelfCheckMove(Move(uci: "e2e5")!))
        XCTAssertFalse(game.isSelfCheckMove(Move(uci: "e2h5")!))
        XCTAssertEqual(game.fen, before)
    }

    func testSelfCheckMoveDetectsIgnoringCheck() throws {
        let game = try GameState(fen: "4k4/9/9/9/4r4/9/9/R8/9/4K4 w - - 0 1")
        let before = game.fen
        XCTAssertTrue(game.isSelfCheckMove(Move(uci: "a2b2")!))
        XCTAssertTrue(game.isSelfCheckMove(Move(uci: "e0e1")!))
        XCTAssertFalse(game.isSelfCheckMove(Move(uci: "e0d0")!))
        XCTAssertEqual(game.fen, before)
    }
}
