import Foundation

/// Snapshot of Razer Firefly V2 Pro illuminated gaming mouse mat (VID 0x1532, PID 0x0C08).
public struct FireflyV2ProSnapshot: Equatable, Sendable {
    public static let ledCount = 17

    public var isConnected: Bool = false
    public var firmwareVersion: String = "—"
    public var serialNumber: String = "—"

    // Chroma RGB State (Region 0x05 Backlight Matrix, 17 addressable LEDs)
    public var brightness: UInt8 = 204
    public var chromaEffect: Razer25ChromaEffect = .spectrum
    public var isCustomFrameActive: Bool = false
    public var waveDirection: UInt8 = 1 // 1 = Clockwise / Left→Right, 2 = Counter-Clockwise / Right→Left
    public var primaryColor: MakoRGB = .razerGreen
    public var secondaryColor: MakoRGB = .cyberCyan
    public var breathingRandom: Bool = false
    public var ledZones: [MakoRGB] = Array(repeating: .razerGreen, count: FireflyV2ProSnapshot.ledCount)

    public init() {}

    public var brightnessPercent: Int {
        Int(round(Double(brightness) / 255.0 * 100.0))
    }
}

/// Pluggable driver for Razer Firefly V2 Pro (VID 0x1532, PID 0x0C08).
/// Verified live on hardware (firmware v1.0.3.0):
/// - USB Control EP0 Interface 0, Protocol 2.5 (90B), Transaction ID 0x1F
/// - Brightness GET/SET uses region 0x05 (BACKLIGHT_LED)
/// - Built-in effects: Off (0x00), Static (0x01), Breathing (0x02), Spectrum (0x03), Wave (0x04), Starlight (0x07)
/// - Custom per-LED matrix frame (0x0F/0x02 mode 0x08 + 0x0F/0x03 row 0, cols 0..16 = 17 LEDs)
public final class FireflyV2ProDriver: RazerDeviceDriver, @unchecked Sendable {
    public static let descriptor = RazerDriverRegistry.fireflyV2Pro
    public static let productID = 0x0C08
    public static let controlInterface: UInt16 = 0
    public static let backlightRegion: UInt8 = 0x05
    public static let ledCount = FireflyV2ProSnapshot.ledCount

    public static let supportedEffects: [Razer25ChromaEffect] = [
        .off, .static, .breathing, .spectrum, .wave, .starlight
    ]

    private let usb: RazerUSB90Client

    public init(usb: RazerUSB90Client) {
        self.usb = usb
    }

    public var isConnected: Bool {
        usb.isDevicePresent(productID: Self.productID)
    }

    // MARK: - Protocol Command Helpers

    public static func getBrightnessCommand() -> MakoProtocol.Command {
        RazerProtocol25.getChromaBrightness(region: backlightRegion)
    }

    public static func setBrightnessCommand(_ brightness: UInt8) -> MakoProtocol.Command {
        RazerProtocol25.setChromaBrightness(region: backlightRegion, brightness: brightness)
    }

    public static func getEffectCommand() -> MakoProtocol.Command {
        RazerProtocol25.getChromaEffect(region: backlightRegion)
    }

    public static func getLiveEffectCommand() -> MakoProtocol.Command {
        RazerProtocol25.getChromaEffect(region: backlightRegion, storage: 0x00)
    }

    public static func customFrameCommand(colors: [MakoRGB], expectResponse: Bool = true) -> MakoProtocol.Command {
        let normalized = normalizeLEDs(colors)
        return RazerProtocol25.setChromaCustomFrame(row: 0, colors: normalized, expectResponse: expectResponse)
    }

    public static func normalizeLEDs(_ colors: [MakoRGB]) -> [MakoRGB] {
        guard !colors.isEmpty else {
            return Array(repeating: .razerGreen, count: ledCount)
        }
        if colors.count == ledCount {
            return colors
        }
        return (0..<ledCount).map { idx in
            let t = Double(idx) / Double(max(1, ledCount - 1))
            let srcIdx = min(colors.count - 1, Int(round(t * Double(colors.count - 1))))
            return colors[srcIdx]
        }
    }

    public static func parseEffectResponse(_ data: [UInt8], into snap: inout FireflyV2ProSnapshot) {
        guard data.count >= 3 else { return }
        let fxCode = data[2]
        if fxCode == 0x08 {
            snap.isCustomFrameActive = true
            return
        }
        snap.isCustomFrameActive = false
        if let parsed = Razer25ChromaEffect(rawValue: fxCode), supportedEffects.contains(parsed) {
            snap.chromaEffect = parsed
        }
        if fxCode == 0x04, data.count >= 4, (data[3] == 1 || data[3] == 2) {
            snap.waveDirection = data[3]
        }
        if data.count >= 6 {
            let colorCount = data[5]
            if fxCode == 0x02 || fxCode == 0x07 {
                snap.breathingRandom = (colorCount == 0)
            }
            if colorCount >= 1, data.count >= 9 {
                snap.primaryColor = MakoRGB(r: data[6], g: data[7], b: data[8])
            }
            if colorCount >= 2, data.count >= 12 {
                snap.secondaryColor = MakoRGB(r: data[9], g: data[10], b: data[11])
            }
        }
    }

    // MARK: - Live Hardware Operations

    private func send(_ cmd: MakoProtocol.Command, logPacket: Bool = true) async throws -> MakoProtocol.Response {
        try await usb.send(
            deviceLabel: "Firefly V2 Pro",
            productID: Self.productID,
            interfaceIndex: Self.controlInterface,
            command: cmd,
            logPacket: logPacket
        )
    }

    public func readSnapshot() async -> FireflyV2ProSnapshot {
        var snap = FireflyV2ProSnapshot()
        guard isConnected else { return snap }
        snap.isConnected = true

        if let r = try? await send(MakoProtocol.getExtendedFirmwareVersion()), r.isSuccess {
            snap.firmwareVersion = MakoProtocol.parseFirmwareVersion(r.data)
        }
        if let r = try? await send(MakoProtocol.getSerialNumber()), r.isSuccess {
            snap.serialNumber = MakoProtocol.parseSerialNumber(r.data)
        }
        if let r = try? await send(Self.getBrightnessCommand()), r.isSuccess, r.data.count >= 3 {
            snap.brightness = r.data[2]
        }
        if let r = try? await send(Self.getEffectCommand()), r.isSuccess {
            Self.parseEffectResponse(r.data, into: &snap)
        }
        // Volatile Custom Mode (0x08) is stored in storage 0x00; check live layer so Custom Frame state is accurately detected.
        if let live = try? await send(Self.getLiveEffectCommand()), live.isSuccess, live.data.count >= 3 {
            if live.data[2] == 0x08 {
                snap.isCustomFrameActive = true
            } else if !snap.isCustomFrameActive {
                Self.parseEffectResponse(live.data, into: &snap)
            }
        }
        return snap
    }

    public func setBrightness(_ brightness: UInt8) async throws {
        _ = try await send(Self.setBrightnessCommand(brightness))
    }

    public func applyChromaEffect(
        _ effect: Razer25ChromaEffect,
        primary: MakoRGB,
        secondary: MakoRGB? = nil,
        random: Bool = false,
        waveDirection: UInt8 = 1
    ) async throws {
        let cmd: MakoProtocol.Command
        switch effect {
        case .off:
            cmd = RazerProtocol25.setChromaOff(region: 0x00)
        case .static:
            cmd = RazerProtocol25.setChromaStatic(region: 0x00, color: primary)
        case .breathing:
            cmd = RazerProtocol25.setChromaBreathing(region: 0x00, primary: primary, secondary: secondary, random: random)
        case .spectrum:
            cmd = RazerProtocol25.setChromaSpectrum(region: 0x00)
        case .wave:
            cmd = RazerProtocol25.setChromaWave(region: 0x00, direction: waveDirection, speed: 0x28)
        case .starlight:
            cmd = RazerProtocol25.setChromaStarlight(region: 0x00, primary: primary, secondary: secondary, random: random)
        case .reactive:
            // Firefly V2 Pro firmware returns error 0x03 for reactive; gracefully fall back to static.
            cmd = RazerProtocol25.setChromaStatic(region: 0x00, color: primary)
        }
        _ = try await send(cmd)
    }

    public func setCustomMode(logPacket: Bool = true) async throws {
        _ = try await send(RazerProtocol25.setChromaCustomMode(region: 0x00), logPacket: logPacket)
    }

    public func applyCustomFrame(
        _ colors: [MakoRGB],
        enterCustomMode: Bool = true,
        expectResponse: Bool = true,
        logPacket: Bool = true
    ) async throws {
        if enterCustomMode {
            _ = try await send(RazerProtocol25.setChromaCustomMode(region: 0x00), logPacket: logPacket)
        }
        _ = try await send(Self.customFrameCommand(colors: colors, expectResponse: expectResponse), logPacket: logPacket)
    }

    public func execute(_ cmd: MakoProtocol.Command) async throws -> MakoProtocol.Response {
        try await send(cmd)
    }
}
