import AVFoundation
import os

/// タイマーや休憩が終わったときの音。
@MainActor
protocol CompletionFeedback {
    func play()
}

/// Web 版と同じ音をその場で作って鳴らす。音声ファイルは使わない。
/// 三角波で、0.5 秒かけて 523Hz から 880Hz へ上がり、音量は 0.3 から 1 秒で小さくなる。
/// 消音モードでは鳴らさず、ほかのアプリの音楽とは重ねて鳴らす。
@MainActor
final class LiveCompletionSound: CompletionFeedback {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var buffer: AVAudioPCMBuffer?
    /// 鳴らした回数。古い音の「鳴り終わり」で新しい音を止めないために使う。
    private var generation = 0
    private let logger = Logger(subsystem: "dev.rawstone.RawStone", category: "Sound")

    func play() {
        guard let buffer = buffer ?? makeBuffer() else { return }
        self.buffer = buffer
        // 音が鳴らなくてもワークアウトは続けられるので、失敗は記録するだけにする。
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            if !engine.attachedNodes.contains(player) {
                engine.attach(player)
                do {
                    try engine.connectNode(player, to: engine.mainMixerNode, format: buffer.format)
                } catch {
                    engine.detach(player)
                    throw error
                }
            }
            if !engine.isRunning {
                try engine.start()
            }
            generation += 1
            let current = generation
            player.stop()
            player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak self] _ in
                Task { @MainActor in self?.stopIfStillCurrent(current) }
            }
            try player.playAudio()
        } catch {
            logger.error("完了音を鳴らせませんでした: \(error.localizedDescription)")
        }
    }

    /// 鳴り終わったら止める。その間に次の音が始まっていたら止めない。
    private func stopIfStillCurrent(_ playedGeneration: Int) {
        guard playedGeneration == generation else { return }
        player.stop()
        engine.stop()
    }

    private func makeBuffer() -> AVAudioPCMBuffer? {
        let sampleRate = 44_100.0
        let duration = 1.0
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard
            let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
            let samples = buffer.floatChannelData?[0]
        else { return nil }

        var phase = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let frequency = t < 0.5 ? 523 + (880 - 523) * (t / 0.5) : 880
            let gain = 0.3 * pow(0.01 / 0.3, t / duration)
            let triangle = 1 - 4 * abs(phase - 0.5)
            samples[i] = Float(triangle * gain)
            phase += frequency / sampleRate
            phase -= phase.rounded(.down)
        }
        buffer.frameLength = frameCount
        return buffer
    }
}
