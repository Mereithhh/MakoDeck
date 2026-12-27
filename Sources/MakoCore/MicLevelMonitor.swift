import Foundation
import AVFoundation

/// On-demand live microphone level meter (dBFS + Peak Hold) for testing Razer Seiren V3 Mini input gain.
/// Only runs when explicitly started by the user — zero background CPU or mic usage when idle.
public final class MicLevelMonitor: @unchecked Sendable {
    private var engine: AVAudioEngine?
    private let lock = NSLock()
    public private(set) var isRunning: Bool = false

    public var onLevelUpdate: (@Sendable (_ rmsNormalized: Float, _ peakDB: Float) -> Void)?

    public init() {}

    deinit {
        stop()
    }

    public func start() throws {
        lock.lock()
        defer { lock.unlock() }
        guard !isRunning else { return }

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { return }

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self, let channelData = buffer.floatChannelData?[0] else { return }
            let frames = Int(buffer.frameLength)
            guard frames > 0 else { return }

            var sumSquares: Float = 0
            var peak: Float = 0
            for i in 0..<frames {
                let s = abs(channelData[i])
                sumSquares += s * s
                if s > peak { peak = s }
            }
            let rms = sqrt(sumSquares / Float(frames))
            let db = 20.0 * log10(max(peak, 0.00001))
            // Map -60 dB .. 0 dB -> 0.0 .. 1.0
            let normalized = max(0, min(1, (20.0 * log10(max(rms, 0.00001)) + 60.0) / 60.0))
            self.onLevelUpdate?(normalized, db)
        }

        engine.prepare()
        try engine.start()
        self.engine = engine
        self.isRunning = true
    }

    public func stop() {
        lock.lock()
        defer { lock.unlock() }
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        engine = nil
        isRunning = false
    }
}
