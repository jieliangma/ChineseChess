import XCTest
@testable import XiangqiCore
@testable import XiangqiEngine

final class UCIProtocolTests: XCTestCase {
    func testHandshakeLines() {
        XCTAssertEqual(UCIProtocol.parse("uciok"), .uciok)
        XCTAssertEqual(UCIProtocol.parse("readyok"), .readyok)
        XCTAssertEqual(UCIProtocol.parse("id name Pikafish 2026-09-06"), .id("Pikafish 2026-09-06"))
    }

    func testInfoLine() {
        let line = "info depth 24 seldepth 32 multipv 1 score cp 31 nodes 123456 nps 1000000 time 500 pv h2e2 h9g7"
        guard case .info(let info)? = UCIProtocol.parse(line) else {
            return XCTFail("expected info")
        }
        XCTAssertEqual(info.depth, 24)
        XCTAssertEqual(info.seldepth, 32)
        XCTAssertEqual(info.multipv, 1)
        XCTAssertEqual(info.score, .centipawns(31))
        XCTAssertEqual(info.nodes, 123456)
        XCTAssertEqual(info.pv.map(\.uci), ["h2e2", "h9g7"])
    }

    func testMateScoreAndBestMove() {
        guard case .info(let info)? = UCIProtocol.parse("info depth 3 score mate -2 pv a0a1") else {
            return XCTFail("expected info")
        }
        XCTAssertEqual(info.score, .mate(-2))
        XCTAssertEqual(UCIProtocol.parse("bestmove h2e2 ponder h9g7"),
                       .bestMove(Move(uci: "h2e2"), ponder: Move(uci: "h9g7")))
        XCTAssertEqual(UCIProtocol.parse("bestmove (none)"), .bestMove(nil, ponder: nil))
    }

    func testCommandBuilders() {
        XCTAssertEqual(UCIProtocol.setOption("Threads", value: "4"),
                       "setoption name Threads value 4")
        XCTAssertEqual(UCIProtocol.position(moves: []), "position startpos")
        XCTAssertEqual(UCIProtocol.position(moves: [Move(uci: "h2e2")!]),
                       "position startpos moves h2e2")
        XCTAssertEqual(UCIProtocol.go(.depth(8)), "go depth 8")
        XCTAssertEqual(UCIProtocol.go(.movetime(5000)), "go movetime 5000")
    }

    func testMalformedLinesAreIgnored() {
        XCTAssertNil(UCIProtocol.parse("info depth x"))
        XCTAssertNil(UCIProtocol.parse("bestmove zzzz"))
        XCTAssertEqual(UCIProtocol.parse("info string NNUE loaded"), .other("info string NNUE loaded"))
    }
}
