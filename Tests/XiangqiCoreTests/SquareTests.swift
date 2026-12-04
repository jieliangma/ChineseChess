import XCTest
@testable import XiangqiCore

final class SquareTests: XCTestCase {
    func testUCIRanksCountFromRedsHomeRank() {
        XCTAssertEqual(Square(file: 0, rank: 9)?.uci, "a0")
        XCTAssertEqual(Square(file: 8, rank: 0)?.uci, "i9")
        XCTAssertEqual(Square(uci: "h2")?.file, 7)
        XCTAssertEqual(Square(uci: "h2")?.rank, 7)
    }

    func testOutOfRangeSquaresAreRejected() {
        XCTAssertNil(Square(file: -1, rank: 0))
        XCTAssertNil(Square(file: 9, rank: 0))
        XCTAssertNil(Square(file: 0, rank: 10))
        XCTAssertNil(Square(uci: "j0"))
        XCTAssertNil(Square(uci: "a10"))
    }
}
