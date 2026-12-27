import Foundation

public enum HuntsmanProfileSlot: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case factoryDefault = 2
    case fpsRapidTrigger = 3
    case analogWASD = 4
    case racing = 5
    case highSensitivity = 6

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .factoryDefault:  return "Factory Default"
        case .fpsRapidTrigger: return "FPS Rapid Trigger"
        case .analogWASD:      return "Analog WASD"
        case .racing:          return "Racing"
        case .highSensitivity: return "High Sensitivity"
        }
    }

    public var subtitle: String {
        switch self {
        case .factoryDefault:  return "2.0mm 标准触发"
        case .fpsRapidTrigger: return "1.2mm + 快速触发"
        case .analogWASD:      return "模拟摇杆线性移动"
        case .racing:          return "赛车线性油门"
        case .highSensitivity: return "极速超短键程"
        }
    }
}

public struct HuntsmanV3ProSnapshot: Equatable, Sendable {
    public var isConnected: Bool = false
    public var firmwareVersion: String = "—"
    public var serialNumber: String = "—"

    // 8KHz HyperPolling & Gaming Controls
    public var pollingRateHz: Int = 1000
    public var gameModeEnabled: Bool = false
    public var activeProfileSlot: HuntsmanProfileSlot = .factoryDefault

    // Backlight Chroma RGB (Region 0x05)
    public var brightness: UInt8 = 255
    public var chromaEffect: Razer25ChromaEffect = .spectrum
    public var waveDirection: UInt8 = 1 // 1 = Right, 2 = Left
    public var primaryColor: MakoRGB = .razerGreen

    public init() {}

    public var brightnessPercent: Int {
        Int(round(Double(brightness) / 255.0 * 100.0))
    }
}

/// Pluggable driver for Razer Huntsman V3 Pro Tenkeyless 8KHz (VID 0x1532, PID 0x02D0).
public final class HuntsmanV3ProDriver: RazerDeviceDriver, @unchecked Sendable {
    public static let descriptor = RazerDriverRegistry.huntsmanV3ProTKL8K
    public static let productID = 0x02D0
    public static let controlInterface: UInt16 = 3
    public static let backlightRegion: UInt8 = 0x05

    public static let supportedPollingRates: [Int] = [125, 250, 500, 1000, 2000, 4000, 8000]

    private let usb: RazerUSB90Client

    public init(usb: RazerUSB90Client) {
        self.usb = usb
    }

    public var isConnected: Bool {
        usb.isDevicePresent(productID: Self.productID)
    }

    // MARK: - Protocol 2.5 Command Builders (Verified live on Huntsman V3 Pro TKL 8KHz v1.0.3.0)

    public static func getHighSpeedPollingRate() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get 8KHz Polling Rate", dataSize: 2, commandClass: 0x00, commandID: 0xC0, args: [0x00, 0x00])
    }

    public static func setHighSpeedPollingRate(hz: Int) -> MakoProtocol.Command {
        let code: UInt8
        switch hz {
        case 8000: code = 0x01
        case 4000: code = 0x02
        case 2000: code = 0x04
        case 1000: code = 0x08
        case 500:  code = 0x10
        case 250:  code = 0x20
        case 125:  code = 0x40
        default:   code = 0x08
        }
        return MakoProtocol.Command(name: "Set Polling Rate (\(hz)Hz)", dataSize: 2, commandClass: 0x00, commandID: 0x40, args: [0x01, code])
    }

    public static func parseHighSpeedPollingRate(_ data: [UInt8]) -> Int {
        guard data.count >= 2 else { return 1000 }
        switch data[1] {
        case 0x01: return 8000
        case 0x02: return 4000
        case 0x04: return 2000
        case 0x08: return 1000
        case 0x10: return 500
        case 0x20: return 250
        case 0x40: return 125
        default:   return 1000
        }
    }

    public static func getGameMode() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Game Mode", dataSize: 3, commandClass: 0x03, commandID: 0x80, args: [0x01, 0x08, 0x00])
    }

    public static func setGameMode(_ enabled: Bool) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Game Mode", dataSize: 3, commandClass: 0x03, commandID: 0x00, args: [0x01, 0x08, enabled ? 1 : 0])
    }

    public static func getActiveProfileSlot() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Active Profile Slot", dataSize: 1, commandClass: 0x05, commandID: 0x84)
    }

    public static func setActiveProfileSlot(_ slot: HuntsmanProfileSlot) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Active Profile Slot (\(slot.displayName))", dataSize: 1, commandClass: 0x05, commandID: 0x04, args: [slot.rawValue])
    }

    // MARK: - Live Hardware Operations

    private func send(_ cmd: MakoProtocol.Command, logPacket: Bool = true) async throws -> MakoProtocol.Response {
        try await usb.send(deviceLabel: "Huntsman V3 Pro", productID: Self.productID, interfaceIndex: Self.controlInterface, command: cmd, logPacket: logPacket)
    }

    public func readSnapshot() async -> HuntsmanV3ProSnapshot {
        var snap = HuntsmanV3ProSnapshot()
        guard isConnected else { return snap }
        snap.isConnected = true

        if let r = try? await send(MakoProtocol.getExtendedFirmwareVersion()), r.isSuccess {
            snap.firmwareVersion = MakoProtocol.parseFirmwareVersion(r.data)
        }
        if let r = try? await send(MakoProtocol.getSerialNumber()), r.isSuccess {
            snap.serialNumber = MakoProtocol.parseSerialNumber(r.data)
        }
        if let r = try? await send(Self.getHighSpeedPollingRate()), r.isSuccess {
            snap.pollingRateHz = Self.parseHighSpeedPollingRate(r.data)
        }
        if let r = try? await send(Self.getGameMode()), r.isSuccess, r.data.count >= 3 {
            snap.gameModeEnabled = r.data[2] != 0
        }
        if let r = try? await send(Self.getActiveProfileSlot()), r.isSuccess, let slotByte = r.data.first,
           let slot = HuntsmanProfileSlot(rawValue: slotByte) {
            snap.activeProfileSlot = slot
        }
        if let r = try? await send(RazerProtocol25.getChromaBrightness(region: Self.backlightRegion)), r.isSuccess, r.data.count >= 3 {
            snap.brightness = r.data[2]
        }
        if let r = try? await send(RazerProtocol25.getChromaEffect(region: 0x00)), r.isSuccess, r.data.count >= 3 {
            snap.chromaEffect = Razer25ChromaEffect(rawValue: r.data[2]) ?? .spectrum
            if r.data.count >= 9 && r.data[5] >= 1 {
                snap.primaryColor = MakoRGB(r: r.data[6], g: r.data[7], b: r.data[8])
            }
        }
        return snap
    }

    public func setBrightness(_ brightness: UInt8) async throws {
        _ = try await send(RazerProtocol25.setChromaBrightness(region: Self.backlightRegion, brightness: brightness))
    }

    public func applyChromaEffect(_ effect: Razer25ChromaEffect, primary: MakoRGB, secondary: MakoRGB? = nil, random: Bool = false, waveDirection: UInt8 = 1) async throws {
        let cmd: MakoProtocol.Command
        switch effect {
        case .off:       cmd = RazerProtocol25.setChromaOff(region: Self.backlightRegion)
        case .static:    cmd = RazerProtocol25.setChromaStatic(region: Self.backlightRegion, color: primary)
        case .breathing: cmd = RazerProtocol25.setChromaBreathing(region: Self.backlightRegion, primary: primary, secondary: secondary, random: random)
        case .spectrum:  cmd = RazerProtocol25.setChromaSpectrum(region: Self.backlightRegion)
        case .wave:      cmd = RazerProtocol25.setChromaWave(region: Self.backlightRegion, direction: waveDirection, speed: 0x28)
        case .reactive:  cmd = RazerProtocol25.setChromaReactive(region: Self.backlightRegion, color: primary)
        case .starlight: cmd = RazerProtocol25.setChromaStarlight(region: Self.backlightRegion, primary: primary, secondary: secondary, random: random)
        }
        _ = try await send(cmd)
    }

    public func execute(_ cmd: MakoProtocol.Command) async throws -> MakoProtocol.Response {
        try await send(cmd)
    }
}
