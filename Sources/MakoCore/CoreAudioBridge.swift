import Foundation
import CoreAudio

public struct MacAudioOutputDevice: Identifiable, Equatable, Sendable {
    public let id: AudioDeviceID
    public let name: String
    public let uid: String
    public let isMako: Bool
    public let isDefault: Bool
}

public struct MacAudioInputDevice: Identifiable, Equatable, Sendable {
    public let id: AudioDeviceID
    public let name: String
    public let uid: String
    public let isSeiren: Bool
    public let isRazer: Bool
    public let isDefault: Bool
}

/// Native macOS CoreAudio bridge for both Audio Outputs (Mako X) and Audio Inputs (Seiren V3 Mini).
public enum CoreAudioBridge {
    // MARK: - Output Devices

    public static func defaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID)
        return deviceID
    }

    public static func listOutputDevices() -> [MacAudioOutputDevice] {
        let ids = allAudioDeviceIDs()
        let defaultID = defaultOutputDeviceID()
        return ids.compactMap { id in
            guard hasChannels(id, scope: kAudioDevicePropertyScopeOutput) else { return nil }
            let name = stringProperty(id, selector: kAudioObjectPropertyName) ?? "Unknown Output"
            let uid = stringProperty(id, selector: kAudioDevicePropertyDeviceUID) ?? ""
            return MacAudioOutputDevice(
                id: id,
                name: name,
                uid: uid,
                isMako: name.localizedCaseInsensitiveContains("Mako"),
                isDefault: id == defaultID
            )
        }
    }

    @discardableResult
    public static func setDefaultOutputDevice(_ deviceID: AudioDeviceID) -> Bool {
        var id = deviceID
        let size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var outAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let s1 = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &outAddr, 0, nil, size, &id)

        var sysAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultSystemOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        _ = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &sysAddr, 0, nil, size, &id)
        return s1 == noErr
    }

    public static func getVolume(for deviceID: AudioDeviceID) -> Float {
        getVolume(for: deviceID, scope: kAudioDevicePropertyScopeOutput)
    }

    public static func setVolume(_ volume: Float, for deviceID: AudioDeviceID) {
        setVolume(volume, for: deviceID, scope: kAudioDevicePropertyScopeOutput)
    }

    public static func isMuted(for deviceID: AudioDeviceID) -> Bool {
        isMuted(for: deviceID, scope: kAudioDevicePropertyScopeOutput)
    }

    public static func setMuted(_ muted: Bool, for deviceID: AudioDeviceID) {
        setMuted(muted, for: deviceID, scope: kAudioDevicePropertyScopeOutput)
    }

    // MARK: - Input Devices (Microphones)

    public static func defaultInputDeviceID() -> AudioDeviceID {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID)
        return deviceID
    }

    public static func listInputDevices() -> [MacAudioInputDevice] {
        let ids = allAudioDeviceIDs()
        let defaultID = defaultInputDeviceID()
        return ids.compactMap { id in
            guard hasChannels(id, scope: kAudioDevicePropertyScopeInput) else { return nil }
            let name = stringProperty(id, selector: kAudioObjectPropertyName) ?? "Unknown Input"
            let uid = stringProperty(id, selector: kAudioDevicePropertyDeviceUID) ?? ""
            return MacAudioInputDevice(
                id: id,
                name: name,
                uid: uid,
                isSeiren: name.localizedCaseInsensitiveContains("Seiren"),
                isRazer: name.localizedCaseInsensitiveContains("Razer") || name.localizedCaseInsensitiveContains("Seiren") || name.localizedCaseInsensitiveContains("Mako"),
                isDefault: id == defaultID
            )
        }
    }

    @discardableResult
    public static func setDefaultInputDevice(_ deviceID: AudioDeviceID) -> Bool {
        var id = deviceID
        let size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        return AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, size, &id) == noErr
    }

    public static func getInputVolume(for deviceID: AudioDeviceID) -> Float {
        getVolume(for: deviceID, scope: kAudioDevicePropertyScopeInput)
    }

    public static func setInputVolume(_ volume: Float, for deviceID: AudioDeviceID) {
        setVolume(volume, for: deviceID, scope: kAudioDevicePropertyScopeInput)
    }

    public static func getSampleRate(for deviceID: AudioDeviceID) -> Int {
        var sr: Float64 = 48_000
        var size = UInt32(MemoryLayout<Float64>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &sr) == noErr {
            return Int(round(sr))
        }
        return 48_000
    }

    @discardableResult
    public static func setSampleRate(_ hz: Int, for deviceID: AudioDeviceID) -> Bool {
        var sr = Float64(hz)
        let size = UInt32(MemoryLayout<Float64>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        return AudioObjectSetPropertyData(deviceID, &addr, 0, nil, size, &sr) == noErr
    }

    public static func getAvailableSampleRates(for deviceID: AudioDeviceID) -> [Int] {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyAvailableNominalSampleRates,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(deviceID, &addr, 0, nil, &size) == noErr, size > 0 else {
            return [44_100, 48_000, 96_000]
        }
        let count = Int(size) / MemoryLayout<AudioValueRange>.size
        var ranges = [AudioValueRange](repeating: AudioValueRange(), count: count)
        guard AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &ranges) == noErr else {
            return [44_100, 48_000, 96_000]
        }
        let rates = Set(ranges.map { Int(round($0.mMinimum)) })
        return rates.sorted()
    }

    // MARK: - Shared Helpers

    private static func allAudioDeviceIDs() -> [AudioDeviceID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &dataSize) == noErr else {
            return []
        }
        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var ids = [AudioDeviceID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &dataSize, &ids) == noErr else {
            return []
        }
        return ids
    }

    private static func getVolume(for deviceID: AudioDeviceID, scope: AudioObjectPropertyScope) -> Float {
        var volume: Float32 = 0.5
        var size = UInt32(MemoryLayout<Float32>.size)
        for element: UInt32 in [kAudioObjectPropertyElementMain, 1] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: scope,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &addr),
               AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &volume) == noErr {
                return volume
            }
        }
        return volume
    }

    private static func setVolume(_ volume: Float, for deviceID: AudioDeviceID, scope: AudioObjectPropertyScope) {
        var clamped = max(0.0, min(1.0, volume))
        let size = UInt32(MemoryLayout<Float32>.size)
        var mainAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &mainAddr) {
            AudioObjectSetPropertyData(deviceID, &mainAddr, 0, nil, size, &clamped)
            return
        }
        for ch: UInt32 in [1, 2] {
            var chAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: scope,
                mElement: ch
            )
            if AudioObjectHasProperty(deviceID, &chAddr) {
                AudioObjectSetPropertyData(deviceID, &chAddr, 0, nil, size, &clamped)
            }
        }
    }

    private static func isMuted(for deviceID: AudioDeviceID, scope: AudioObjectPropertyScope) -> Bool {
        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &addr) {
            AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &muted)
        }
        return muted != 0
    }

    private static func setMuted(_ muted: Bool, for deviceID: AudioDeviceID, scope: AudioObjectPropertyScope) {
        var value: UInt32 = muted ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &addr) {
            AudioObjectSetPropertyData(deviceID, &addr, 0, nil, size, &value)
        }
    }

    private static func hasChannels(_ deviceID: AudioDeviceID, scope: AudioObjectPropertyScope) -> Bool {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(deviceID, &addr, 0, nil, &size) == noErr, size > 0 else {
            return false
        }
        let rawPtr = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { rawPtr.deallocate() }
        let listPtr = rawPtr.bindMemory(to: AudioBufferList.self, capacity: 1)
        guard AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, listPtr) == noErr else {
            return false
        }
        let buffers = UnsafeMutableAudioBufferListPointer(listPtr)
        return buffers.reduce(0) { $0 + Int($1.mNumberChannels) } > 0
    }

    private static func stringProperty(_ deviceID: AudioDeviceID, selector: AudioObjectPropertySelector) -> String? {
        var addr = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var cfStr: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &cfStr)
        guard status == noErr, let str = cfStr?.takeRetainedValue() else { return nil }
        return str as String
    }
}
