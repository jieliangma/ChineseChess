import Foundation
import Observation

@MainActor
@Observable
public final class AppSettings {
    public var difficulty: Difficulty {
        didSet {
            defaults.set(difficulty.rawValue, forKey: Keys.difficulty)
        }
    }

    public var maxThinkTimeSeconds: Int {
        didSet {
            let clamped = Self.clampThinkTime(maxThinkTimeSeconds)
            defaults.set(clamped, forKey: Keys.maxThinkTime)
            if clamped != maxThinkTimeSeconds {
                maxThinkTimeSeconds = clamped
            }
        }
    }

    public var threads: Int {
        didSet {
            let clamped = Self.clampThreads(threads)
            defaults.set(clamped, forKey: Keys.threads)
            if clamped != threads {
                threads = clamped
            }
        }
    }

    public var hashMB: Int {
        didSet {
            let clamped = Self.clampHash(hashMB)
            defaults.set(clamped, forKey: Keys.hashMB)
            if clamped != hashMB {
                hashMB = clamped
            }
        }
    }

    public var soundEnabled: Bool {
        didSet {
            defaults.set(soundEnabled, forKey: Keys.soundEnabled)
        }
    }

    public var voiceEnabled: Bool {
        didSet {
            defaults.set(voiceEnabled, forKey: Keys.voiceEnabled)
        }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let difficulty = "yi.settings.difficulty"
        static let maxThinkTime = "yi.settings.maxThinkTimeSeconds"
        static let threads = "yi.settings.threads"
        static let hashMB = "yi.settings.hashMB"
        static let soundEnabled = "yi.settings.soundEnabled"
        static let voiceEnabled = "yi.settings.voiceEnabled"
    }

    private static let allowedThinkTimes = [3, 5, 10, 20]

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let savedDifficulty = defaults.string(forKey: Keys.difficulty)
        difficulty = Difficulty(rawValue: savedDifficulty ?? "") ?? .grandmaster

        let savedThinkTime = defaults.object(forKey: Keys.maxThinkTime) as? Int ?? 5
        maxThinkTimeSeconds = Self.clampThinkTime(savedThinkTime)

        let savedThreads = defaults.object(forKey: Keys.threads) as? Int
        threads = Self.clampThreads(savedThreads ?? Hardware.performanceCoreCount)

        let savedHash = defaults.object(forKey: Keys.hashMB) as? Int ?? 512
        hashMB = Self.clampHash(savedHash)

        let savedSound = defaults.object(forKey: Keys.soundEnabled) as? Bool ?? true
        soundEnabled = savedSound

        let savedVoice = defaults.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        voiceEnabled = savedVoice
    }

    private static func clampThinkTime(_ value: Int) -> Int {
        allowedThinkTimes.contains(value) ? value : 5
    }

    private static func clampThreads(_ value: Int) -> Int {
        min(max(value, 1), 8)
    }

    private static func clampHash(_ value: Int) -> Int {
        min(max(value, 64), 2_048)
    }
}
