import XCTest
@testable import XiangqiCore

final class PerftTests: XCTestCase {
    func testStartPositionPerftDepths1To3() {
        let board = Board()
        XCTAssertEqual(board.perft(depth: 1, side: .red), 44)
        XCTAssertEqual(board.perft(depth: 2, side: .red), 1_920)
        XCTAssertEqual(board.perft(depth: 3, side: .red), 79_666)
    }

    func testStartPositionPerftDepth4() {
        XCTAssertEqual(Board().perft(depth: 4, side: .red), 3_290_240)
    }
}
