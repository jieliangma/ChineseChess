import XCTest
@testable import XiangqiCore

final class MoveGeneratorTests: XCTestCase {
    private func square(_ file: Int, _ rank: Int) -> Square { Square(file: file, rank: rank)! }
    private func moves(_ fen: String, side: Side = .red) -> [Move] {
        MoveGenerator.legalMoves(side: side, in: Board(placementFEN: fen)!)
    }

    func testKingsFacingIsCheckForBothSides() {
        let board = Board(placementFEN: "4k4/9/9/9/9/9/9/9/9/4K4")!
        XCTAssertTrue(MoveGenerator.isInCheck(.red, in: board))
        XCTAssertTrue(MoveGenerator.isInCheck(.black, in: board))
    }

    func testMovingTheOnlyBlockerExposesFlyingGeneral() {
        // Black king e0, Red king e9, Red horse e4 is the only piece between them.
        let fen = "4k4/9/9/9/4N4/9/9/9/9/4K4"
        let legal = moves(fen)
        XCTAssertFalse(legal.contains(Move(from: square(4, 4), to: square(3, 6))))
    }

    func testHorseLegBlock() {
        // Horse e4; pawn e5 blocks moves to d6/f6, d2/f2 stays open.
        let fen = "4k4/9/9/9/4N4/4P4/9/9/9/4K4"
        let legal = moves(fen)
        XCTAssertFalse(legal.contains(Move(from: square(4, 4), to: square(3, 6))))
        XCTAssertTrue(legal.contains(Move(from: square(4, 4), to: square(3, 2))))
    }

    func testElephantEyeAndRiver() {
        // Elephant c5; pawn b6 blocks a7; e7 is open; a3/e3 cross the river.
        let fen = "4k4/9/9/9/9/2B1P4/1P7/9/9/4K4"
        let legal = moves(fen)
        XCTAssertFalse(legal.contains(Move(from: square(2, 5), to: square(0, 7))))
        XCTAssertTrue(legal.contains(Move(from: square(2, 5), to: square(4, 7))))
        XCTAssertFalse(legal.contains(where: { $0.from == square(2, 5) && $0.to.rank == 3 }))
    }

    func testCannonNeedsExactlyOneScreenToCapture() {
        let withScreen = "3kr4/9/9/4P4/9/4C4/9/9/9/4K4"
        XCTAssertTrue(moves(withScreen).contains(Move(from: square(4, 5), to: square(4, 0))))

        let withoutScreen = "3kr4/9/9/9/9/4C4/9/9/9/4K4"
        XCTAssertFalse(moves(withoutScreen).contains(Move(from: square(4, 5), to: square(4, 0))))
    }

    func testPawnSidewaysOnlyAfterCrossingRiver() {
        let fen = "3k5/9/9/9/4P4/9/4P4/9/9/4K4"
        let legal = moves(fen)
        let beforeRiver = square(4, 6)
        let afterRiver = square(4, 4)
        XCTAssertEqual(Set(legal.filter { $0.from == beforeRiver }.map(\.to)),
                       Set([square(4, 5)]))
        XCTAssertEqual(Set(legal.filter { $0.from == afterRiver }.map(\.to)),
                       Set([square(3, 4), square(5, 4), square(4, 3)]))
    }

    func testKingCannotLeavePalace() {
        let fen = "4k4/9/9/9/9/9/9/9/9/3K5"
        let legal = moves(fen)
        XCTAssertEqual(Set(legal.filter { $0.from == square(3, 9) }.map(\.to)),
                       Set([square(3, 8)]))
    }
}
