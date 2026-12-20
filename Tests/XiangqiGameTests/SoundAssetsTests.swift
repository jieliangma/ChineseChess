import Foundation
import XCTest
@testable import XiangqiGame

final class SoundAssetsTests: XCTestCase {
    func testSoundResourceNames() {
        XCTAssertEqual(MoveSound.allCases.map(\.resourceName), ["move", "capture"])
        XCTAssertEqual(VoiceCue.allCases.map(\.resourceName), ["check", "in-check"])
    }

    func testBundledSoundAssetsExistAndAreWav() throws {
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let soundsDir = repo.appendingPathComponent("Resources/Sounds")

        let names = MoveSound.allCases.map(\.resourceName)
            + VoiceCue.allCases.map(\.resourceName)
        for name in names {
            let data = try Data(contentsOf: soundsDir.appendingPathComponent("\(name).wav"))
            XCTAssertGreaterThan(data.count, 44, "\(name).wav should contain audio data")
            XCTAssertEqual(String(data: data.prefix(4), encoding: .ascii), "RIFF")
        }
    }

    func testBundledSoundAssetsAreAudiblyLoud() throws {
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let soundsDir = repo.appendingPathComponent("Resources/Sounds")

        let names = MoveSound.allCases.map(\.resourceName)
            + VoiceCue.allCases.map(\.resourceName)
        for name in names {
            let samples = try pcmSamples(at: soundsDir.appendingPathComponent("\(name).wav"))
            let rms = sqrt(samples.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(samples.count)) / 32768.0
            XCTAssertGreaterThanOrEqual(
                rms,
                0.08,
                "\(name).wav is too quiet to be heard reliably (RMS \(rms))"
            )
        }
    }

    private func pcmSamples(at url: URL) throws -> [Int16] {
        let data = try Data(contentsOf: url)
        guard let marker = data.range(of: Data("data".utf8)) else {
            XCTFail("Missing data chunk in \(url.lastPathComponent)")
            return []
        }
        let start = marker.upperBound + 4
        return stride(from: start, to: data.count - 1, by: 2).map { index in
            Int16(bitPattern: UInt16(data[index]) | UInt16(data[index + 1]) << 8)
        }
    }
}
