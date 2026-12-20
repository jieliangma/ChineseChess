import AVFoundation
import XiangqiGame

@MainActor
final class GameSoundPlayer: MoveSoundPlaying, VoiceAnnouncing {
    private let engine = AVAudioEngine()
    private let format: AVAudioFormat
    private var effectNodes: [AVAudioPlayerNode] = []
    private let voiceNode = AVAudioPlayerNode()
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var nextEffectNode = 0
    private var enginePrepared = false

    init(bundle: Bundle = .main) {
        format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

        for _ in 0..<4 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            effectNodes.append(node)
        }
        engine.attach(voiceNode)
        engine.connect(voiceNode, to: engine.mainMixerNode, format: format)

        for name in MoveSound.allCases.map(\.resourceName) + VoiceCue.allCases.map(\.resourceName) {
            if let buffer = Self.loadBuffer(named: name, format: format, bundle: bundle) {
                buffers[name] = buffer
            }
        }

        startEngineIfNeeded()
    }

    func play(_ sound: MoveSound) {
        guard let buffer = buffers[sound.resourceName], startEngineIfNeeded() else {
            return
        }
        let node = effectNodes[nextEffectNode]
        nextEffectNode = (nextEffectNode + 1) % effectNodes.count
        node.stop()
        node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        node.play()
    }

    func announce(_ cue: VoiceCue) {
        guard let buffer = buffers[cue.resourceName], startEngineIfNeeded() else {
            return
        }
        voiceNode.stop()
        voiceNode.scheduleBuffer(buffer, at: nil, options: .interrupts)
        voiceNode.play()
    }

    @discardableResult
    private func startEngineIfNeeded() -> Bool {
        if engine.isRunning {
            return true
        }
        if !enginePrepared {
            engine.prepare()
            enginePrepared = true
        }
        do {
            try engine.start()
            return true
        } catch {
            enginePrepared = false
            return false
        }
    }

    private static func loadBuffer(
        named name: String,
        format: AVAudioFormat,
        bundle: Bundle
    ) -> AVAudioPCMBuffer? {
        guard let url = bundle.url(forResource: name, withExtension: "wav"),
              let file = try? AVAudioFile(forReading: url),
              file.processingFormat.sampleRate == format.sampleRate,
              file.processingFormat.channelCount == format.channelCount,
              let buffer = AVAudioPCMBuffer(
                  pcmFormat: format,
                  frameCapacity: AVAudioFrameCount(file.length)
              ) else {
            return nil
        }
        do {
            try file.read(into: buffer)
            return buffer
        } catch {
            return nil
        }
    }
}
