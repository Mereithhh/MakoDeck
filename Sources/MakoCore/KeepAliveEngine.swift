import Foundation
import AVFoundation

/// Optional inaudible audio keep-alive engine (-88 dBFS pulse) as a secondary anti-sleep safeguard
/// when using Razer Mako X over pure Bluetooth or in environments where audio silence triggers standby.
public final class KeepAliveEngine: @unchecked Sendable {
    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var phase: Double = 0
    private let lock = NSLock()
    public private(set) var isRunning: Bool = false

    public init() {}

    deinit {
        stop()
    }

    public func start() {
        lock.lock()
        defer { lock.unlock() }
        guard !isRunning else { return }

        let engine = AVAudioEngine()
        let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
        // 22 Hz at amplitude 0.00004 (~ -88 dBFS) — completely inaudible yet keeps BT/USB DAC awake.
        let frequency = 22.0
        let amplitude: Float = 0.00004
        let sampleRate = format.sampleRate

        let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let phaseInc = 2.0 * Double.pi * frequency / sampleRate
            for frame in 0..<Int(frameCount) {
                let sample = Float(sin(self.phase)) * amplitude
                self.phase += phaseInc
                if self.phase > 2.0 * Double.pi { self.phase -= 2.0 * Double.pi }
                for buffer in abl {
                    if let ptr = buffer.mData?.assumingMemoryBound(to: Float.self) {
                        ptr[frame] = sample
                    }
                }
            }
            return noErr
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
            self.engine = engine
            self.sourceNode = node
            self.isRunning = true
        } catch {
            self.engine = nil
            self.sourceNode = nil
            self.isRunning = false
        }
    }

    public func stop() {
        lock.lock()
        defer { lock.unlock() }
        engine?.stop()
        engine = nil
        sourceNode = nil
        isRunning = false
    }
}
