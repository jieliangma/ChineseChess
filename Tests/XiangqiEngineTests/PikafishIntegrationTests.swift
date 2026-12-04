import Foundation
import XCTest
@testable import XiangqiCore
@testable import XiangqiEngine

final class PikafishIntegrationTests: XCTestCase {
    func testPikafishReturnsLegalMove() async throws {
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let engineURL = repo.appendingPathComponent("Vendor/Pikafish/pikafish")
        let netURL = repo.appendingPathComponent("Vendor/Pikafish/pikafish.nnue")

        try XCTSkipUnless(
            FileManager.default.isExecutableFile(atPath: engineURL.path),
            "Pikafish not built; run Scripts/fetch-engine.sh"
        )

        let engine = UCIEngine(executableURL: engineURL, networkURL: netURL)
        try await engine.start(threads: 2, hashMB: 64)
        let result = try await engine.search(
            moves: [],
            limit: .depth(8),
            multiPV: 1,
            onInfo: { _ in }
        )
        XCTAssertTrue(GameState().legalMoves.contains(result.bestMove))
        await engine.quit()
    }
}
