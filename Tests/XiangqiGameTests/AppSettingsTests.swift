import XCTest
@testable import XiangqiGame

@MainActor
final class AppSettingsTests: XCTestCase {
    func testDefaultsAndPersistence() {
        let suite = "AppSettingsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let first = AppSettings(defaults: defaults)
        XCTAssertEqual(first.difficulty, .grandmaster)
        XCTAssertEqual(first.maxThinkTimeSeconds, 5)
        XCTAssertTrue((1...8).contains(first.threads))
        XCTAssertEqual(first.hashMB, 512)

        first.difficulty = .skilled
        first.maxThinkTimeSeconds = 10
        let second = AppSettings(defaults: defaults)
        XCTAssertEqual(second.difficulty, .skilled)
        XCTAssertEqual(second.maxThinkTimeSeconds, 10)
    }

    func testSoundEnabledDefaultsToTrueAndPersists() {
        let suite = "AppSettingsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let first = AppSettings(defaults: defaults)
        XCTAssertTrue(first.soundEnabled)

        first.soundEnabled = false
        let second = AppSettings(defaults: defaults)
        XCTAssertFalse(second.soundEnabled)
    }

    func testVoiceEnabledDefaultsToTrueAndPersists() {
        let suite = "AppSettingsTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let first = AppSettings(defaults: defaults)
        XCTAssertTrue(first.voiceEnabled)

        first.voiceEnabled = false
        let second = AppSettings(defaults: defaults)
        XCTAssertFalse(second.voiceEnabled)
    }
}
