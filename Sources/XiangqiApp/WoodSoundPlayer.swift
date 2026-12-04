import AVFoundation
import XiangqiGame

@MainActor
final class WoodSoundPlayer: MoveSoundPlaying {
    private let engine = AVAudioEngine()
    private var nodes: [AVAudioPlayerNode] = []
    private var buffers: [MoveSound: [AVAudioPCMBuffer]] = [:]
    private var nextNode = 0
    private var started = false

    init() {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: WoodSoundSynthesizer.sampleRate,
            channels: 1
        )!

        for _ in 0..<4 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            nodes.append(node)
        }

        for sound in [MoveSound.move, .capture] {
            buffers[sound] = (0..<WoodSoundSynthesizer.variantCount).compactMap { variant in
                let samples = WoodSoundSynthesizer.samples(for: sound, variant: variant)
                guard let buffer = AVAudioPCMBuffer(
                    pcmFormat: format,
                    frameCapacity: AVAudioFrameCount(samples.count)
                ) else {
                    return nil
                }
                buffer.frameLength = AVAudioFrameCount(samples.count)
                buffer.floatChannelData?[0].update(from: samples, count: samples.count)
                return buffer
            }
        }
    }

    func play(_ sound: MoveSound) {
        startIfNeeded()
        guard started,
              let variants = buffers[sound],
              !variants.isEmpty,
              !nodes.isEmpty else {
            return
        }

        let node = nodes[nextNode]
        nextNode = (nextNode + 1) % nodes.count
        node.stop()
        node.scheduleBuffer(variants.randomElement()!, at: nil, options: .interrupts)
        node.play()
    }

    private func startIfNeeded() {
        guard !started else {
            return
        }
        do {
            try engine.start()
            started = true
        } catch {
            started = false
        }
    }
}
