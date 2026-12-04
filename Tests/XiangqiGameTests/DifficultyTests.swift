import XCTest
@testable import XiangqiGame
@testable import XiangqiEngine

final class DifficultyTests: XCTestCase {
    func testSearchLimits() {
        XCTAssertEqual(Difficulty.beginner.searchLimit(maxThinkTimeSeconds: 5), .depth(1))
        XCTAssertEqual(Difficulty.beginner.multiPV, 3)
        XCTAssertTrue(Difficulty.beginner.randomizesTopMoves)
        XCTAssertEqual(Difficulty.amateur.searchLimit(maxThinkTimeSeconds: 5), .depth(4))
        XCTAssertEqual(Difficulty.skilled.searchLimit(maxThinkTimeSeconds: 5), .depth(8))
        XCTAssertEqual(Difficulty.master.searchLimit(maxThinkTimeSeconds: 5), .movetime(2_000))
        XCTAssertEqual(Difficulty.grandmaster.searchLimit(maxThinkTimeSeconds: 5), .movetime(5_000))
        XCTAssertEqual(Difficulty.grandmaster.searchLimit(maxThinkTimeSeconds: 10), .movetime(10_000))
        XCTAssertEqual(Difficulty.grandmaster.multiPV, 1)
        XCTAssertFalse(Difficulty.grandmaster.randomizesTopMoves)
    }

    func testTitles() {
        XCTAssertEqual(Difficulty.allCases.map(\.title), ["入门", "业余", "高手", "大师", "特级大师"])
    }
}
