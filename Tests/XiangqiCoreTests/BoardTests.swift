import XCTest
@testable import XiangqiCore

final class BoardTests: XCTestCase {
    private let startFEN = "rnbakabnr/9/1c5c1/p1p1p1p1p/9/9/P1P1P1P1P/1C5C1/9/RNBAKABNR"

    func testStartPositionHas32Pieces() {
        let board = Board()
        XCTAssertEqual(board.squares(for: .red).count, 16)
        XCTAssertEqual(board.squares(for: .black).count, 16)
        XCTAssertEqual(board[Square(uci: "e0")!], Piece(side: .red, kind: .king))
        XCTAssertEqual(board[Square(uci: "e9")!], Piece(side: .black, kind: .king))
        XCTAssertEqual(board.kingSquare(for: .red), Square(uci: "e0"))
        XCTAssertEqual(board.kingSquare(for: .black), Square(uci: "e9"))
    }

    func testStartFENRoundTrip() {
        XCTAssertEqual(Board(placementFEN: startFEN)?.placementFEN, startFEN)
    }

    func testMalformedFENIsRejected() {
        XCTAssertNil(Board(placementFEN: "rnbakabnr/9/1c5c1"))
        XCTAssertNil(Board(placementFEN: "rnbakabnx/9/1c5c1/p1p1p1p1p/9/9/P1P1P1P1P/1C5C1/9/RNBAKABNR"))
    }
}
