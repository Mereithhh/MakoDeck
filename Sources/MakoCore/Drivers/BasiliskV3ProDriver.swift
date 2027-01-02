import Foundation

public enum BasiliskScrollMode: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case tactile = 0
    case freeSpin = 1

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .tactile: return "段落滚动 (Tactile)"
        case .freeSpin: return "无极疾速 (Free-Spin)"
        }
    }

    public var shortName: String {
        switch self {
        case .tactile: return "段落"
        case .freeSpin: return "无极"
        }
    }
}

public enum Razer25ChromaEffect: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case off = 0
    case `static` = 1
    case breathing = 2
    case spectrum = 3
    case wave = 4
    case reactive = 5
    case starlight = 7

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .off: return "关闭"
        case .static: return "静态纯色"
        case .breathing: return "呼吸"
        case .spectrum: return "光谱循环"
        case .wave: return "波浪流光"
        case .reactive: return "按键响应"
        case .starlight: return "星光闪烁"
        }
    }
}

public struct BasiliskV3ProSnapshot: Equatable, Sendable {
    public var isConnected: Bool = false
    public var activeProductID: Int = 0x00CC
    public var isWirelessDongle: Bool = false
    public var firmwareVersion: String = "—"
    public var serialNumber: String = "—"

    // Power & Battery
    public var batteryPercent: Int = 100
    public var isCharging: Bool = false
    public var idleSleepSeconds: Int = 300
    public var lowBatteryThresholdPercent: Int = 30

    // Performance & DPI (100..35000)
    public var pollingRateHz: Int = 1000
    public var dpiX: Int = 1600
    public var dpiY: Int = 1600
    public var activeDPIStage: Int = 3 // 1..5
    public var dpiStages: [Int] = [400, 800, 1600, 3200, 6400]

    // HyperScroll Tilt Wheel
    public var scrollMode: BasiliskScrollMode = .tactile
    public var smartReelEnabled: Bool = false
    public var scrollAccelEnabled: Bool = false

    // 3-Region Chroma RGB
    public var brightnessScroll: UInt8 = 84
    public var brightnessLogo: UInt8 = 84
    public var brightnessUnderglow: UInt8 = 84
    public var chromaEffect: Razer25ChromaEffect = .spectrum
    public var primaryColor: MakoRGB = .razerGreen

    public init() {}

    public var brightnessPercent: Int {
        Int(round(Double(brightnessUnderglow) / 255.0 * 100.0))
    }
}

/// Pluggable driver for Razer Basilisk V3 Pro 35K (Wired 0x00CC & Wireless HyperSpeed Dongle 0x00CD).
public final class BasiliskV3ProDriver: RazerDeviceDriver, @unchecked Sendable {
    public static let descriptor = RazerDriverRegistry.basiliskV3Pro35K
    public static let wiredPID = 0x00CC
    public static let donglePID = 0x00CD
    public static let controlInterface: UInt16 = 0

    private let usb: RazerUSB90Client

    public init(usb: RazerUSB90Client) {
        self.usb = usb
    }

    public func activePID() -> Int? {
        if usb.isDevicePresent(productID: Self.wiredPID) { return Self.wiredPID }
        if usb.isDevicePresent(productID: Self.donglePID) { return Self.donglePID }
        return nil
    }

    // MARK: - Protocol 2.5 Command Builders (Verified live on Basilisk V3 Pro 35K v1.0.4.0)

    public static func getPollingRate() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Polling Rate", dataSize: 1, commandClass: 0x00, commandID: 0x85)
    }

    public static func setPollingRate(hz: Int) -> MakoProtocol.Command {
        let code: UInt8
        switch hz {
        case 1000: code = 0x01
        case 500:  code = 0x02
        case 250:  code = 0x04
        case 125:  code = 0x08
        default:   code = 0x01
        }
        return MakoProtocol.Command(name: "Set Polling Rate (\(hz)Hz)", dataSize: 1, commandClass: 0x00, commandID: 0x05, args: [code])
    }

    public static func parsePollingRate(_ data: [UInt8]) -> Int {
        guard let b = data.first else { return 1000 }
        switch b {
        case 0x01: return 1000
        case 0x02: return 500
        case 0x04: return 250
        case 0x08: return 125
        default:   return 1000
        }
    }

    public static func getBatteryLevel() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Battery Level", dataSize: 2, commandClass: 0x07, commandID: 0x80)
    }

    public static func getChargingStatus() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Charging Status", dataSize: 2, commandClass: 0x07, commandID: 0x84)
    }

    public static func getIdleTime() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Idle Sleep Time", dataSize: 2, commandClass: 0x07, commandID: 0x83)
    }

    public static func setIdleTime(seconds: Int) -> MakoProtocol.Command {
        let clamped = max(60, min(900, seconds))
        return MakoProtocol.Command(name: "Set Idle Sleep Time", dataSize: 2, commandClass: 0x07, commandID: 0x03, args: [UInt8((clamped >> 8) & 0xFF), UInt8(clamped & 0xFF)])
    }

    public static func getLowBatteryThreshold() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Low Battery Threshold", dataSize: 1, commandClass: 0x07, commandID: 0x81)
    }

    public static func setLowBatteryThreshold(percent: Int) -> MakoProtocol.Command {
        let clamped = max(5, min(100, percent))
        let byte = UInt8(min(255, Int(round(Double(clamped) / 100.0 * 255.0))))
        return MakoProtocol.Command(name: "Set Low Battery Threshold", dataSize: 1, commandClass: 0x07, commandID: 0x01, args: [byte])
    }

    public static func getDPI() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get DPI", dataSize: 7, commandClass: 0x04, commandID: 0x85, args: [0x01])
    }

    public static func setDPI(x: Int, y: Int) -> MakoProtocol.Command {
        let cx = max(100, min(35_000, x))
        let cy = max(100, min(35_000, y))
        return MakoProtocol.Command(
            name: "Set DPI (\(cx)x\(cy))",
            dataSize: 7,
            commandClass: 0x04,
            commandID: 0x05,
            args: [0x01, UInt8((cx >> 8) & 0xFF), UInt8(cx & 0xFF), UInt8((cy >> 8) & 0xFF), UInt8(cy & 0xFF), 0x00, 0x00]
        )
    }

    public static func getDPIStages() -> MakoProtocol.Command {
        // 3 header bytes + 5 stages * 7 bytes = 38 bytes (0x26)
        MakoProtocol.Command(name: "Get DPI Stages", dataSize: 0x26, commandClass: 0x04, commandID: 0x86, args: [0x01])
    }

    public static func setDPIStages(activeStage: Int, stages: [Int]) -> MakoProtocol.Command {
        let count = max(1, min(5, stages.count))
        let active = max(1, min(count, activeStage))
        var args: [UInt8] = [0x01, UInt8(active), UInt8(count)]
        for i in 0..<count {
            let v = max(100, min(35_000, stages[i]))
            args.append(UInt8(i + 1))
            args.append(UInt8((v >> 8) & 0xFF))
            args.append(UInt8(v & 0xFF))
            args.append(UInt8((v >> 8) & 0xFF))
            args.append(UInt8(v & 0xFF))
            args.append(0x00)
            args.append(0x00)
        }
        return MakoProtocol.Command(name: "Set DPI Stages", dataSize: UInt8(args.count), commandClass: 0x04, commandID: 0x06, args: args)
    }

    public static func parseDPIStages(_ data: [UInt8]) -> (activeStage: Int, stages: [Int]) {
        guard data.count >= 10 else { return (1, [400, 800, 1600, 3200, 6400]) }
        let active = max(1, Int(data[1]))
        let count = max(1, min(5, Int(data[2])))
        var stages: [Int] = []
        for i in 0..<count {
            let off = 3 + i * 7
            guard off + 4 < data.count else { break }
            let x = (Int(data[off + 1]) << 8) | Int(data[off + 2])
            if x >= 100 && x <= 35_000 {
                stages.append(x)
            }
        }
        return (min(active, max(1, stages.count)), stages.isEmpty ? [400, 800, 1600, 3200, 6400] : stages)
    }

    public static func getScrollMode() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Scroll Mode", dataSize: 2, commandClass: 0x02, commandID: 0x94, args: [0x01])
    }

    public static func setScrollMode(_ mode: BasiliskScrollMode) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Scroll Mode", dataSize: 2, commandClass: 0x02, commandID: 0x14, args: [0x01, mode.rawValue])
    }

    public static func getScrollAcceleration() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Scroll Acceleration", dataSize: 2, commandClass: 0x02, commandID: 0x96, args: [0x01])
    }

    public static func setScrollAcceleration(_ enabled: Bool) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Scroll Acceleration", dataSize: 2, commandClass: 0x02, commandID: 0x16, args: [0x01, enabled ? 1 : 0])
    }

    public static func getSmartReel() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Smart-Reel", dataSize: 2, commandClass: 0x02, commandID: 0x97, args: [0x01])
    }

    public static func setSmartReel(_ enabled: Bool) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Smart-Reel", dataSize: 2, commandClass: 0x02, commandID: 0x17, args: [0x01, enabled ? 1 : 0])
    }

    // MARK: - Live Hardware Operations

    private func send(_ cmd: MakoProtocol.Command, logPacket: Bool = true) async throws -> MakoProtocol.Response {
        guard let pid = activePID() else { throw MakoHIDError.deviceNotConnected }
        let label = pid == Self.donglePID ? "Basilisk V3 Pro (2.4G)" : "Basilisk V3 Pro"
        let delay: UInt32 = pid == Self.donglePID ? 45_000 : 32_000
        return try await usb.send(
            deviceLabel: label,
            productID: pid,
            interfaceIndex: Self.controlInterface,
            command: cmd,
            delayUsec: delay,
            logPacket: logPacket
        )
    }

    public func readBatteryAndChargingOnly() async -> (percent: Int, isCharging: Bool, isWirelessAsleep: Bool)? {
        guard let pid = activePID() else { return nil }
        guard let battResp = try? await send(Self.getBatteryLevel(), logPacket: false),
              battResp.isSuccess, battResp.data.count >= 2 else {
            return nil
        }
        let rawLevel = battResp.data[1]
        var charging = false
        if let chgResp = try? await send(Self.getChargingStatus(), logPacket: false),
           chgResp.isSuccess, chgResp.data.count >= 2 {
            charging = chgResp.data[1] != 0
        }
        // Over 2.4GHz HyperSpeed dongle (0x00CD), a sleeping wireless mouse reports raw battery byte 0x00 & charging 0.
        let asleep = (pid == Self.donglePID) && (rawLevel == 0) && !charging
        let pct = Int(round(Double(rawLevel) / 255.0 * 100.0))
        return (pct, charging, asleep)
    }

    public func readSnapshot() async -> BasiliskV3ProSnapshot {
        var snap = BasiliskV3ProSnapshot()
        guard let pid = activePID() else { return snap }
        snap.isConnected = true
        snap.activeProductID = pid
        snap.isWirelessDongle = (pid == Self.donglePID)

        if let r = try? await send(MakoProtocol.getExtendedFirmwareVersion()), r.isSuccess {
            snap.firmwareVersion = MakoProtocol.parseFirmwareVersion(r.data)
        }
        if let r = try? await send(MakoProtocol.getSerialNumber()), r.isSuccess {
            snap.serialNumber = MakoProtocol.parseSerialNumber(r.data)
        }
        if let r = try? await send(Self.getPollingRate()), r.isSuccess {
            snap.pollingRateHz = Self.parsePollingRate(r.data)
        }
        if let r = try? await send(Self.getBatteryLevel()), r.isSuccess, r.data.count >= 2 {
            snap.batteryPercent = Int(round(Double(r.data[1]) / 255.0 * 100.0))
        }
        if let r = try? await send(Self.getChargingStatus()), r.isSuccess, r.data.count >= 2 {
            snap.isCharging = r.data[1] != 0
        }
        if let r = try? await send(Self.getIdleTime()), r.isSuccess, r.data.count >= 2 {
            snap.idleSleepSeconds = (Int(r.data[0]) << 8) | Int(r.data[1])
        }
        if let r = try? await send(Self.getLowBatteryThreshold()), r.isSuccess, let b = r.data.first {
            snap.lowBatteryThresholdPercent = Int(round(Double(b) / 255.0 * 100.0))
        }
        if let r = try? await send(Self.getDPI()), r.isSuccess, r.data.count >= 5 {
            snap.dpiX = (Int(r.data[1]) << 8) | Int(r.data[2])
            snap.dpiY = (Int(r.data[3]) << 8) | Int(r.data[4])
        }
        if let r = try? await send(Self.getDPIStages()), r.isSuccess {
            let parsed = Self.parseDPIStages(r.data)
            snap.activeDPIStage = parsed.activeStage
            snap.dpiStages = parsed.stages
        }
        if let r = try? await send(Self.getScrollMode()), r.isSuccess, r.data.count >= 2 {
            snap.scrollMode = BasiliskScrollMode(rawValue: r.data[1]) ?? .tactile
        }
        if let r = try? await send(Self.getScrollAcceleration()), r.isSuccess, r.data.count >= 2 {
            snap.scrollAccelEnabled = r.data[1] != 0
        }
        if let r = try? await send(Self.getSmartReel()), r.isSuccess, r.data.count >= 2 {
            snap.smartReelEnabled = r.data[1] != 0
        }
        if let r = try? await send(RazerProtocol25.getChromaBrightness(region: 0x01)), r.isSuccess, r.data.count >= 3 {
            snap.brightnessScroll = r.data[2]
        }
        if let r = try? await send(RazerProtocol25.getChromaBrightness(region: 0x04)), r.isSuccess, r.data.count >= 3 {
            snap.brightnessLogo = r.data[2]
        }
        if let r = try? await send(RazerProtocol25.getChromaBrightness(region: 0x0A)), r.isSuccess, r.data.count >= 3 {
            snap.brightnessUnderglow = r.data[2]
        }
        if let r = try? await send(RazerProtocol25.getChromaEffect(region: 0x00)), r.isSuccess, r.data.count >= 3 {
            snap.chromaEffect = Razer25ChromaEffect(rawValue: r.data[2]) ?? .spectrum
            if r.data.count >= 9 && r.data[5] >= 1 {
                snap.primaryColor = MakoRGB(r: r.data[6], g: r.data[7], b: r.data[8])
            }
        }
        return snap
    }

    public func setAllRegionsBrightness(_ brightness: UInt8) async throws {
        for region: UInt8 in [0x01, 0x04, 0x0A] {
            _ = try await send(RazerProtocol25.setChromaBrightness(region: region, brightness: brightness))
        }
    }

    public func setRegionBrightness(region: UInt8, brightness: UInt8) async throws {
        _ = try await send(RazerProtocol25.setChromaBrightness(region: region, brightness: brightness))
    }

    public func applyChromaEffect(_ effect: Razer25ChromaEffect, primary: MakoRGB, secondary: MakoRGB? = nil, random: Bool = false) async throws {
        let cmd: MakoProtocol.Command
        switch effect {
        case .off:       cmd = RazerProtocol25.setChromaOff(region: 0x00)
        case .static:    cmd = RazerProtocol25.setChromaStatic(region: 0x00, color: primary)
        case .breathing: cmd = RazerProtocol25.setChromaBreathing(region: 0x00, primary: primary, secondary: secondary, random: random)
        case .spectrum:  cmd = RazerProtocol25.setChromaSpectrum(region: 0x00)
        case .wave:      cmd = RazerProtocol25.setChromaWave(region: 0x00, direction: 1, speed: 0x28)
        case .reactive:  cmd = RazerProtocol25.setChromaReactive(region: 0x00, color: primary)
        case .starlight: cmd = RazerProtocol25.setChromaStarlight(region: 0x00, primary: primary, secondary: secondary, random: random)
        }
        _ = try await send(cmd)
    }

    public func execute(_ cmd: MakoProtocol.Command) async throws -> MakoProtocol.Response {
        try await send(cmd)
    }
}
