import Foundation

public enum WoodSoundSynthesizer {
    public static let sampleRate: Double = 44_100
    public static let variantCount = 3

    /// Deterministic per `(sound, variant)`; `variant` wraps into `0..<variantCount`.
    public static func samples(for sound: MoveSound, variant: Int) -> [Float] {
        let wrapped = ((variant % variantCount) + variantCount) % variantCount
        var rng = SplitMix64(seed: seed(for: sound, variant: wrapped))

        let pitch = 0.95 + rng.nextDouble() * 0.10
        let gain = 0.84 + rng.nextDouble() * 0.35

        switch sound {
        case .move:
            return render(
                duration: 0.15,
                partials: [
                    (1_150, 1.0, 0.035),
                    (2_300, 0.5, 0.035),
                    (3_400, 0.25, 0.035),
                ],
                noiseGain: 0.8,
                lowThump: nil,
                secondKnock: nil,
                pitch: pitch,
                gain: gain,
                peak: 0.45,
                rng: &rng
            )

        case .capture:
            return render(
                duration: 0.25,
                partials: [
                    (720, 1.0, 0.060),
                    (1_450, 0.5, 0.060),
                    (2_500, 0.3, 0.060),
                ],
                noiseGain: 0.6,
                lowThump: (180, 0.5, 0.080),
                secondKnock: (offset: 0.045, gain: 0.45),
                pitch: pitch,
                gain: gain,
                peak: 0.85,
                rng: &rng
            )
        }
    }

    private static func render(
        duration: Double,
        partials: [(frequency: Double, gain: Double, tau: Double)],
        noiseGain: Double,
        lowThump: (frequency: Double, gain: Double, tau: Double)?,
        secondKnock: (offset: Double, gain: Double)?,
        pitch: Double,
        gain: Double,
        peak: Float,
        rng: inout SplitMix64
    ) -> [Float] {
        let count = Int(duration * sampleRate)
        var output = [Double](repeating: 0, count: count)

        func addKnock(at offset: Double, scale: Double) {
            let start = Int(offset * sampleRate)
            guard start < count else {
                return
            }

            for index in start..<count {
                let t = Double(index - start) / sampleRate
                var value = 0.0

                for partial in partials {
                    value += partial.gain
                        * sin(2 * .pi * partial.frequency * pitch * t)
                        * exp(-t / partial.tau)
                }

                value += noiseGain
                    * (rng.nextDouble() * 2 - 1)
                    * exp(-t / 0.004)

                if let lowThump {
                    value += lowThump.gain
                        * sin(2 * .pi * lowThump.frequency * pitch * t)
                        * exp(-t / lowThump.tau)
                }

                output[index] += value * scale
            }
        }

        addKnock(at: 0, scale: gain)
        if let secondKnock {
            addKnock(at: secondKnock.offset, scale: gain * secondKnock.gain)
        }

        let attack = max(1, Int(0.001 * sampleRate))
        let release = max(1, Int(0.005 * sampleRate))
        for index in 0..<count {
            let attackEnvelope = min(1, Double(index) / Double(attack))
            let releaseEnvelope = min(1, Double(count - 1 - index) / Double(release))
            output[index] *= attackEnvelope * releaseEnvelope
        }

        let maxAbs = output.map { abs($0) }.max() ?? 0
        let normalization = maxAbs > 0 ? Double(peak) / maxAbs : 0
        return output.map { Float($0 * normalization) }
    }

    private static func seed(for sound: MoveSound, variant: Int) -> UInt64 {
        let base: UInt64 = sound == .move
            ? 0x9E37_79B9_7F4A_7C15
            : 0xD1B5_4A32_D192_ED03
        return base &+ UInt64(variant) &* 0x9E37_79B9_7F4A_7C15
    }
}

private struct SplitMix64 {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    mutating func nextDouble() -> Double {
        Double(next() >> 11) / Double(1 << 53)
    }
}
