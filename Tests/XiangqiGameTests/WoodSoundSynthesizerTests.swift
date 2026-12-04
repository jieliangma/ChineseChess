import XCTest
@testable import XiangqiGame

final class WoodSoundSynthesizerTests: XCTestCase {
    func testMoveShape() {
        let samples = WoodSoundSynthesizer.samples(for: .move, variant: 0)
        XCTAssertEqual(samples.count, 6_615)
        XCTAssertEqual(samples.map { abs($0) }.max() ?? 0, 0.45, accuracy: 0.001)
    }

    func testCaptureShape() {
        let samples = WoodSoundSynthesizer.samples(for: .capture, variant: 0)
        XCTAssertEqual(samples.count, 11_025)
        XCTAssertEqual(samples.map { abs($0) }.max() ?? 0, 0.85, accuracy: 0.001)
    }

    func testSamplesAreFiniteAndBounded() {
        for sound in [MoveSound.move, .capture] {
            for variant in 0..<WoodSoundSynthesizer.variantCount {
                let samples = WoodSoundSynthesizer.samples(for: sound, variant: variant)
                XCTAssertTrue(samples.allSatisfy { $0.isFinite })
                XCTAssertTrue(samples.allSatisfy { abs($0) <= 1 })
            }
        }
    }

    func testCaptureIsHeavierThanMove() {
        let move = WoodSoundSynthesizer.samples(for: .move, variant: 1)
        let capture = WoodSoundSynthesizer.samples(for: .capture, variant: 1)
        XCTAssertGreaterThan(capture.count, move.count)
        XCTAssertGreaterThan(
            capture.map { abs($0) }.max() ?? 0,
            move.map { abs($0) }.max() ?? 0
        )
    }

    func testSynthesisIsDeterministic() {
        for sound in [MoveSound.move, .capture] {
            XCTAssertEqual(
                WoodSoundSynthesizer.samples(for: sound, variant: 2),
                WoodSoundSynthesizer.samples(for: sound, variant: 2)
            )
        }
    }

    func testVariantsDiffer() {
        XCTAssertNotEqual(
            WoodSoundSynthesizer.samples(for: .move, variant: 0),
            WoodSoundSynthesizer.samples(for: .move, variant: 1)
        )
    }

    func testVariantWrapsDeterministically() {
        XCTAssertEqual(
            WoodSoundSynthesizer.samples(for: .move, variant: -1),
            WoodSoundSynthesizer.samples(for: .move, variant: 2)
        )
        XCTAssertEqual(
            WoodSoundSynthesizer.samples(for: .capture, variant: 3),
            WoodSoundSynthesizer.samples(for: .capture, variant: 0)
        )
    }
}
