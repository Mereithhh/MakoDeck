import Foundation

/// Snapshot of Razer Seiren V3 Mini hardware + CoreAudio input state.
public struct SeirenV3MiniSnapshot: Equatable, Sendable {
    public var isConnected: Bool = false
    public var productName: String = "Razer Seiren V3 Mini"
    public var firmwareVersion: String = "—"
    public var latestKnownFirmware: String = "v1.1.0.0"
    public var serialNumber: String = "—"
    public var locationID: UInt32 = 0

    // Hardware HID state (Class 0x08 / 0x0F)
    public var isHardwareMuted: Bool = false
    public var muteLEDEnabled: Bool = true

    // CoreAudio USB Audio Class state
    public var coreAudioDeviceID: UInt32 = 0
    public var isDefaultMacInput: Bool = false
    public var inputGain: Double = 1.0 // 0.0 ... 1.0
    public var sampleRateHz: Int = 48_000
    public var supportedSampleRates: [Int] = [44_100, 48_000, 96_000]

    public init() {}

    public var gainPercent: Int {
        Int(round(inputGain * 100.0))
    }

    public var sampleRateLabel: String {
        switch sampleRateHz {
        case 96_000: return "96 kHz (录音室)"
        case 48_000: return "48 kHz (直播/视频)"
        case 44_100: return "44.1 kHz (CD 标准)"
        default: return "\(sampleRateHz) Hz"
        }
    }

    public var hasFirmwareUpdateAvailable: Bool {
        FirmwareUpdateService.isNewerVersion(latestKnownFirmware, than: firmwareVersion)
    }
}

/// Protocol commands & pluggable driver for Razer Seiren V3 Mini (VID 0x1532, PID 0x056A).
public final class SeirenV3MiniDriver: RazerDeviceDriver, @unchecked Sendable {
    public static let descriptor = RazerDriverRegistry.seirenV3Mini
    public static let productID = 0x056A

    private let bus: RazerHIDBus

    public init(bus: RazerHIDBus) {
        self.bus = bus
    }

    public func descriptorPresent(in devices: [DiscoveredRazerDevice]) -> Bool {
        devices.contains { $0.productID == Self.productID } || bus.isConnected(productID: Self.productID)
    }

    // MARK: - Protocol Command Builders (Verified on real Seiren V3 Mini v1.0.4.0)

    public static func getMicMuteState(profileID: UInt8 = 0) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Mic Hardware Mute", dataSize: 2, commandClass: 0x08, commandID: 0x88, args: [profileID, 0])
    }

    public static func setMicMuteState(muted: Bool, profileID: UInt8 = 0) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Mic Hardware Mute", dataSize: 2, commandClass: 0x08, commandID: 0x08, args: [profileID, muted ? 1 : 0])
    }

    public static func getLEDIndicatorSwitch(profileID: UInt8 = 0, mode: UInt8 = 0) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Status LED Switch", dataSize: 3, commandClass: 0x0F, commandID: 0x92, args: [profileID, mode, 0])
    }

    public static func setLEDIndicatorSwitch(enabled: Bool, profileID: UInt8 = 0, mode: UInt8 = 0) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Status LED Switch", dataSize: 3, commandClass: 0x0F, commandID: 0x12, args: [profileID, mode, enabled ? 1 : 0])
    }

    public static func parseMicMute(_ data: [UInt8]) -> Bool {
        guard data.count >= 2 else { return false }
        return data[1] != 0
    }

    // MARK: - Live Hardware Operations

    public func readSnapshot() async -> SeirenV3MiniSnapshot {
        var snap = SeirenV3MiniSnapshot()
        snap.isConnected = bus.isConnected(productID: Self.productID)

        if let devInfo = bus.currentDevices().first(where: { $0.productID == Self.productID }) {
            snap.locationID = devInfo.locationID
        }

        if snap.isConnected {
            if let fw = try? await bus.sendAudioReport7(productID: Self.productID, command: MakoProtocol.getExtendedFirmwareVersion()), fw.isSuccess {
                snap.firmwareVersion = MakoProtocol.parseFirmwareVersion(fw.data)
            }
            if let sn = try? await bus.sendAudioReport7(productID: Self.productID, command: MakoProtocol.getSerialNumber()), sn.isSuccess {
                snap.serialNumber = MakoProtocol.parseSerialNumber(sn.data)
            }
            if let mute = try? await bus.sendAudioReport7(productID: Self.productID, command: Self.getMicMuteState()), mute.isSuccess {
                snap.isHardwareMuted = Self.parseMicMute(mute.data)
            }
        }

        // Hydrate CoreAudio input gain, sample rate & default input status
        let inputs = CoreAudioBridge.listInputDevices()
        if let seiren = inputs.first(where: { $0.isSeiren }) {
            snap.coreAudioDeviceID = seiren.id
            snap.isDefaultMacInput = seiren.isDefault
            snap.inputGain = Double(CoreAudioBridge.getInputVolume(for: seiren.id))
            snap.sampleRateHz = CoreAudioBridge.getSampleRate(for: seiren.id)
            let avail = CoreAudioBridge.getAvailableSampleRates(for: seiren.id).filter { [44_100, 48_000, 96_000].contains($0) }
            if !avail.isEmpty {
                snap.supportedSampleRates = avail
            }
        }

        return snap
    }

    public func readHardwareMuteOnly() async -> Bool? {
        guard bus.isConnected(productID: Self.productID) else { return nil }
        guard let resp = try? await bus.sendAudioReport7(productID: Self.productID, command: Self.getMicMuteState(), logPacket: false),
              resp.isSuccess else {
            return nil
        }
        return Self.parseMicMute(resp.data)
    }

    public func setHardwareMute(_ muted: Bool) async throws -> Bool {
        let resp = try await bus.sendAudioReport7(productID: Self.productID, command: Self.setMicMuteState(muted: muted))
        if !resp.isSuccess {
            throw MakoHIDError.deviceReturnedError(resp.status)
        }
        if let verify = try? await bus.sendAudioReport7(productID: Self.productID, command: Self.getMicMuteState()), verify.isSuccess {
            return Self.parseMicMute(verify.data)
        }
        return muted
    }
}
