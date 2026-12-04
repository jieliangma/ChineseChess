import XCTest
@testable import XiangqiCore

final class ChineseNotationTests: XCTestCase {
    func testStandardRedOpeningMoves() {
        let board = Board()
        XCTAssertEqual(ChineseNotation.string(for: Move(uci: "h2e2")!, in: board, side: .red), "炮二平五")
        XCTAssertEqual(ChineseNotation.string(for: Move(uci: "b0c2")!, in: board, side: .red), "马八进七")

        var afterHorse = board
        _ = afterHorse.make(Move(uci: "b0c2")!)
        XCTAssertEqual(ChineseNotation.string(for: Move(uci: "a0b0")!, in: afterHorse, side: .red), "车九平八")
    }

    func testBlackUsesArabicFileNumbers() {
        XCTAssertEqual(ChineseNotation.string(for: Move(uci: "h9g7")!, in: Board(), side: .black), "马8进7")
    }

    func testFrontPrefixForSameFileRooks() {
        let fen = "4k4/9/9/9/9/R8/9/9/9/R2K5"
        let board = Board(placementFEN: fen)!
        XCTAssertEqual(ChineseNotation.string(for: Move(uci: "a4a7")!, in: board, side: .red), "前车进三")
    }

    func testFourthPawnUsesNumberedPrefix() {
        let fen = "3k5/9/9/4P4/4P4/4P4/4P4/9/9/4K4"
        let board = Board(placementFEN: fen)!
        XCTAssertEqual(ChineseNotation.string(for: Move(uci: "e5f5")!, in: board, side: .red), "二兵平四")
    }
}
