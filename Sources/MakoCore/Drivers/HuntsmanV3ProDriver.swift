import Foundation

public enum HuntsmanProfileSlot: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case onboardCustom1 = 1
    case factoryDefault = 2
    case fpsRapidTrigger = 3
    case analogWASD = 4
    case racing = 5
    case highSensitivity = 6

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .onboardCustom1:  return "Custom Slot 1"
        case .factoryDefault:  return "Factory Default"
        case .fpsRapidTrigger: return "FPS Rapid Trigger"
        case .analogWASD:      return "Analog WASD"
        case .racing:          return "Racing"
        case .highSensitivity: return "High Sensitivity"
        }
    }

    public var subtitle: String {
        switch self {
        case .onboardCustom1:  return "当前自定义板载档"
        case .factoryDefault:  return "2.0mm 标准触发 · 灯光只读"
        case .fpsRapidTrigger: return "1.2mm + 快速触发"
        case .analogWASD:      return "模拟摇杆线性移动"
        case .racing:          return "赛车线性油门"
        case .highSensitivity: return "极速超短键程"
        }
    }

    /// On Huntsman V3 Pro TKL 8KHz (verified on v1.4.0.0), Slot 2 (`Factory Default`) rejects
    /// `0x0F/0x02` Chroma effect writes (`0x03` FAIL) and ignores volatile `profileId = 0x00`
    /// overrides in Normal mode. Slots 1 and 3–6 all accept persistent & immediate Chroma writes.
    public var supportsChromaWrite: Bool {
        self != .factoryDefault
    }
}

public struct HuntsmanV3ProSnapshot: Equatable, Sendable {
    public var isConnected: Bool = false
    public var firmwareVersion: String = "—"
    public var serialNumber: String = "—"

    // 8KHz HyperPolling, Device Mode & Gaming Controls
    public var deviceMode: HuntsmanDeviceMode = .normal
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

    // MARK: - Device Mode (Normal Onboard Hardware vs Synapse Driver Mode)

    public static func getDeviceMode() -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Device Mode", dataSize: 2, commandClass: 0x00, commandID: 0x84, args: [0x00, 0x00])
    }

    public static func setDeviceMode(_ mode: HuntsmanDeviceMode) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Device Mode (\(mode.displayName))", dataSize: 2, commandClass: 0x00, commandID: 0x04, args: [mode.rawValue, 0x00])
    }

    // MARK: - Onboard Key & Dial Remapping (Class 0x02, Verified Live)

    public static func getSingleAnalogKeyAssignment(profileId: UInt8, keyId: UInt8, layer: HuntsmanKeyLayer = .normal) -> MakoProtocol.Command {
        MakoProtocol.Command(
            name: "Get Key #\(keyId) (P\(profileId)/\(layer == .normal ? "N" : "Fn"))",
            dataSize: 10,
            commandClass: 0x02,
            commandID: 0x92,
            args: [profileId, keyId, layer.rawValue]
        )
    }

    public static func setSingleAnalogKeyAssignment(_ assignment: HuntsmanKeyAssignment) -> MakoProtocol.Command {
        let encoded = assignment.action.encode()
        var args: [UInt8] = [
            assignment.profileId,
            assignment.keyId,
            assignment.layer.rawValue,
            assignment.thresholdL,
            assignment.thresholdH,
            encoded.fnId,
            encoded.dataSize
        ]
        args.append(contentsOf: encoded.data)
        let dataSize = UInt8(max(10, args.count))
        return MakoProtocol.Command(
            name: "Set Key #\(assignment.keyId) -> \(assignment.action.shortBadge)",
            dataSize: dataSize,
            commandClass: 0x02,
            commandID: 0x12,
            args: args
        )
    }

    public static func parseSingleAnalogKeyAssignment(_ data: [UInt8]) -> HuntsmanKeyAssignment? {
        guard data.count >= 7 else { return nil }
        let profileId = data[0]
        let keyId = data[1]
        let layer = HuntsmanKeyLayer(rawValue: data[2]) ?? .normal
        let thrL = data[3]
        let thrH = data[4]
        let fnId = data[5]
        let sz = data[6]
        let payload = data.count > 7 ? Array(data[7..<min(data.count, 7 + Int(sz))]) : []
        let action = HuntsmanKeyAction.decode(fnId: fnId, dataSize: sz, data: payload)
        return HuntsmanKeyAssignment(
            profileId: profileId,
            keyId: keyId,
            layer: layer,
            thresholdL: thrL,
            thresholdH: thrH,
            action: action
        )
    }

    public static func getKeyAssignmentList(profileId: UInt8, layer: HuntsmanKeyLayer = .normal, offset: UInt8) -> MakoProtocol.Command {
        MakoProtocol.Command(
            name: "Get Key List (P\(profileId) @\(offset))",
            dataSize: 80,
            commandClass: 0x02,
            commandID: 0x8F,
            args: [profileId, layer.rawValue, offset, 0x00]
        )
    }

    public static func parseKeyAssignmentList(_ data: [UInt8]) -> [UInt8: HuntsmanKeyAction] {
        guard data.count >= 10 else { return [:] }
        var map: [UInt8: HuntsmanKeyAction] = [:]
        var idx = 2
        while idx + 7 < data.count {
            let keyId = data[idx]
            if keyId != 0 {
                let fnId = data[idx + 1]
                let sz = min(data[idx + 2], 5)
                let payload = Array(data[(idx + 3)..<min(data.count, idx + 3 + Int(sz))])
                map[keyId] = HuntsmanKeyAction.decode(fnId: fnId, dataSize: sz, data: payload)
            }
            idx += 8
        }
        return map
    }

    // MARK: - Per-Key Analog Optical Actuation Point & Rapid Trigger (Class 0x02, 0x99/0x19 & 0x9A/0x1A)

    public static func getAnalogActuationPoint(profileId: UInt8, keyId: UInt8) -> MakoProtocol.Command {
        MakoProtocol.Command(
            name: "Get Actuation #\(keyId)",
            dataSize: 7,
            commandClass: 0x02,
            commandID: 0x99,
            args: [0x00, profileId, keyId, 0x00, 0x00, 0x00, 0x00]
        )
    }

    public static func setAnalogActuationPoint(profileId: UInt8, keyId: UInt8, actuationMm: Double) -> MakoProtocol.Command {
        let clampedL = max(0.1, min(4.0, actuationMm))
        let clampedH = max(0.1, clampedL - 0.1)
        let rawH = HuntsmanAnalogKeyTuning.mmToFirmware(clampedH)
        let rawL = HuntsmanAnalogKeyTuning.mmToFirmware(clampedL)
        return MakoProtocol.Command(
            name: String(format: "Set Actuation #%d (%.1fmm)", keyId, clampedL),
            dataSize: 7,
            commandClass: 0x02,
            commandID: 0x19,
            args: [
                0x00, profileId, keyId,
                UInt8((rawH >> 8) & 0xFF), UInt8(rawH & 0xFF),
                UInt8((rawL >> 8) & 0xFF), UInt8(rawL & 0xFF)
            ]
        )
    }

    public static func getAnalogRapidTrigger(profileId: UInt8, keyId: UInt8) -> MakoProtocol.Command {
        MakoProtocol.Command(
            name: "Get Rapid Trigger #\(keyId)",
            dataSize: 8,
            commandClass: 0x02,
            commandID: 0x9A,
            args: [0x00, profileId, keyId, 0x00, 0x00, 0x00, 0x00, 0x00]
        )
    }

    public static func setAnalogRapidTrigger(profileId: UInt8, keyId: UInt8, enabled: Bool, upMm: Double, downMm: Double) -> MakoProtocol.Command {
        let rawUp = HuntsmanAnalogKeyTuning.mmToFirmware(max(0.1, min(1.0, upMm)))
        let rawDn = HuntsmanAnalogKeyTuning.mmToFirmware(max(0.1, min(1.0, downMm)))
        return MakoProtocol.Command(
            name: String(format: "Set Rapid Trigger #%d (%@ %.1fmm)", keyId, enabled ? "ON" : "OFF", upMm),
            dataSize: 8,
            commandClass: 0x02,
            commandID: 0x1A,
            args: [
                0x00, profileId, keyId,
                enabled ? 1 : 0,
                UInt8((rawUp >> 8) & 0xFF), UInt8(rawUp & 0xFF),
                UInt8((rawDn >> 8) & 0xFF), UInt8(rawDn & 0xFF)
            ]
        )
    }

    // MARK: - Live Hardware Operations

    private func send(_ cmd: MakoProtocol.Command, delayUsec: UInt32 = 32_000, logPacket: Bool = true) async throws -> MakoProtocol.Response {
        try await usb.send(deviceLabel: "Huntsman V3 Pro", productID: Self.productID, interfaceIndex: Self.controlInterface, command: cmd, delayUsec: delayUsec, logPacket: logPacket)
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
        if let r = try? await send(Self.getDeviceMode()), r.isSuccess, let modeByte = r.data.first {
            snap.deviceMode = HuntsmanDeviceMode(rawValue: modeByte) ?? .normal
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
        if let r = try? await send(RazerProtocol25.getChromaBrightness(region: Self.backlightRegion, storage: 0x00)), r.isSuccess, r.data.count >= 3 {
            snap.brightness = r.data[2]
        }
        if let r = try? await send(RazerProtocol25.getChromaEffect(region: Self.backlightRegion, storage: 0x00)), r.isSuccess, r.data.count >= 3 {
            snap.chromaEffect = Razer25ChromaEffect(rawValue: r.data[2]) ?? .spectrum
            if snap.chromaEffect == .wave, r.data.count >= 4, (r.data[3] == 1 || r.data[3] == 2) {
                snap.waveDirection = r.data[3]
            }
            if r.data.count >= 9 && r.data[5] >= 1 {
                snap.primaryColor = MakoRGB(r: r.data[6], g: r.data[7], b: r.data[8])
            }
        }
        return snap
    }

    public func setDeviceMode(_ mode: HuntsmanDeviceMode) async throws {
        let resp = try await send(Self.setDeviceMode(mode))
        guard resp.isSuccess else {
            throw MakoHIDError.deviceReturnedError(resp.status)
        }
    }

    /// Reads the entire profile keymap (all TKL keys + top-right dial & dedicated buttons) in ~0.4s.
    public func readAllKeyAssignments(profileId: UInt8, layer: HuntsmanKeyLayer) async -> [UInt8: HuntsmanKeyAction] {
        var result: [UInt8: HuntsmanKeyAction] = [:]
        guard isConnected else { return result }

        for page in 0..<18 {
            let offset = UInt8(page * 9)
            guard let resp = try? await send(Self.getKeyAssignmentList(profileId: profileId, layer: layer, offset: offset), delayUsec: 18_000, logPacket: false),
                  resp.isSuccess else { break }
            let chunk = Self.parseKeyAssignmentList(resp.data)
            if chunk.isEmpty { break }
            for (k, v) in chunk { result[k] = v }
        }

        // Always read top-right dial & dedicated buttons explicitly (some sit past page 17)
        let extraKeys: [UInt8] = [200, 201, 202, 204, 205, 206, 214, 215, 216]
        for keyId in extraKeys {
            if let resp = try? await send(Self.getSingleAnalogKeyAssignment(profileId: profileId, keyId: keyId, layer: layer), delayUsec: 16_000, logPacket: false),
               resp.isSuccess,
               let parsed = Self.parseSingleAnalogKeyAssignment(resp.data) {
                result[keyId] = parsed.action
            }
        }
        return result
    }

    public func readSingleKeyAssignment(profileId: UInt8, keyId: UInt8, layer: HuntsmanKeyLayer) async throws -> HuntsmanKeyAssignment {
        let resp = try await send(Self.getSingleAnalogKeyAssignment(profileId: profileId, keyId: keyId, layer: layer), delayUsec: 22_000)
        guard resp.isSuccess, let parsed = Self.parseSingleAnalogKeyAssignment(resp.data) else {
            throw MakoHIDError.deviceReturnedError(resp.status)
        }
        return parsed
    }

    /// Writes a single key or dial/button assignment into onboard keyboard memory, preserving its existing analog thresholds.
    public func writeKeyAction(profileId: UInt8, keyId: UInt8, layer: HuntsmanKeyLayer, action: HuntsmanKeyAction) async throws -> HuntsmanKeyAssignment {
        var thrL: UInt8 = 0x7F
        var thrH: UInt8 = 0x79
        if let existing = try? await readSingleKeyAssignment(profileId: profileId, keyId: keyId, layer: layer) {
            thrL = existing.thresholdL
            thrH = existing.thresholdH
        }
        let target = HuntsmanKeyAssignment(
            profileId: profileId,
            keyId: keyId,
            layer: layer,
            thresholdL: thrL,
            thresholdH: thrH,
            action: action
        )
        let resp = try await send(Self.setSingleAnalogKeyAssignment(target), delayUsec: 28_000)
        guard resp.isSuccess else {
            throw MakoHIDError.deviceReturnedError(resp.status)
        }
        return target
    }

    public func readAnalogKeyTuning(profileId: UInt8, keyId: UInt8) async -> HuntsmanAnalogKeyTuning? {
        guard isConnected else { return nil }
        var tuning = HuntsmanAnalogKeyTuning(keyId: keyId)
        var gotAny = false
        if let r = try? await send(Self.getAnalogActuationPoint(profileId: profileId, keyId: keyId), delayUsec: 20_000, logPacket: false),
           r.isSuccess, r.data.count >= 7 {
            let rawL = (UInt16(r.data[5]) << 8) | UInt16(r.data[6])
            if rawL > 0 {
                tuning.actuationMm = HuntsmanAnalogKeyTuning.firmwareToMm(rawL)
                gotAny = true
            }
        }
        if let r = try? await send(Self.getAnalogRapidTrigger(profileId: profileId, keyId: keyId), delayUsec: 20_000, logPacket: false),
           r.isSuccess, r.data.count >= 8 {
            tuning.rapidTriggerEnabled = r.data[3] != 0
            let rawUp = (UInt16(r.data[4]) << 8) | UInt16(r.data[5])
            let rawDn = (UInt16(r.data[6]) << 8) | UInt16(r.data[7])
            if rawUp > 0 { tuning.rapidTriggerUpMm = HuntsmanAnalogKeyTuning.firmwareToMm(rawUp) }
            if rawDn > 0 { tuning.rapidTriggerDownMm = HuntsmanAnalogKeyTuning.firmwareToMm(rawDn) }
            gotAny = true
        }
        return gotAny ? tuning : nil
    }

    public func writeAnalogKeyTuning(profileId: UInt8, tuning: HuntsmanAnalogKeyTuning) async throws {
        let r1 = try await send(Self.setAnalogActuationPoint(profileId: profileId, keyId: tuning.keyId, actuationMm: tuning.actuationMm), delayUsec: 24_000)
        guard r1.isSuccess else { throw MakoHIDError.deviceReturnedError(r1.status) }
        let r2 = try await send(Self.setAnalogRapidTrigger(profileId: profileId, keyId: tuning.keyId, enabled: tuning.rapidTriggerEnabled, upMm: tuning.rapidTriggerUpMm, downMm: tuning.rapidTriggerDownMm), delayUsec: 24_000)
        guard r2.isSuccess else { throw MakoHIDError.deviceReturnedError(r2.status) }
    }

    /// Reads the keyboard's currently active onboard profile slot (`0x05/0x84`).
    public func readActiveProfileSlot() async -> HuntsmanProfileSlot {
        if let r = try? await send(Self.getActiveProfileSlot(), delayUsec: 20_000, logPacket: false),
           r.isSuccess,
           let slotByte = r.data.first,
           let slot = HuntsmanProfileSlot(rawValue: slotByte) {
            return slot
        }
        return .onboardCustom1
    }

    /// Ensures the active onboard profile slot can accept Chroma effect writes.
    /// After a firmware upgrade or reset, Huntsman defaults to Slot 2 (`Factory Default`), which
    /// locks Chroma lighting to Spectrum Cycling in Normal mode; switching to Slot 1 (`Custom Slot 1`)
    /// restores full lighting control & Chroma Sync without altering other slots.
    public func ensureWritableChromaSlot() async throws -> HuntsmanProfileSlot {
        let current = await readActiveProfileSlot()
        if current.supportsChromaWrite {
            return current
        }
        let target: HuntsmanProfileSlot = .onboardCustom1
        let resp = try await send(Self.setActiveProfileSlot(target))
        guard resp.isSuccess else {
            throw MakoHIDError.deviceReturnedError(resp.status)
        }
        return target
    }

    public func setBrightness(_ brightness: UInt8) async throws {
        let activeSlot = await readActiveProfileSlot()
        let resp = try await send(RazerProtocol25.setChromaBrightness(region: Self.backlightRegion, brightness: brightness, storage: activeSlot.rawValue))
        guard resp.isSuccess else {
            throw MakoHIDError.deviceReturnedError(resp.status)
        }
    }

    @discardableResult
    public func applyChromaEffect(
        _ effect: Razer25ChromaEffect,
        primary: MakoRGB,
        secondary: MakoRGB? = nil,
        random: Bool = false,
        waveDirection: UInt8 = 1,
        deviceMode: HuntsmanDeviceMode = .normal
    ) async throws -> HuntsmanProfileSlot {
        let targetSlot = try await ensureWritableChromaSlot()
        let storage = targetSlot.rawValue
        let cmd = Self.buildChromaEffectCommand(effect, primary: primary, secondary: secondary, random: random, waveDirection: waveDirection, storage: storage)
        let resp = try await send(cmd)
        guard resp.isSuccess else {
            throw MakoHIDError.deviceReturnedError(resp.status)
        }
        // In Synapse Driver mode (0x03), also update the volatile live buffer (profileId = 0x00).
        if deviceMode == .driver {
            let liveCmd = Self.buildChromaEffectCommand(effect, primary: primary, secondary: secondary, random: random, waveDirection: waveDirection, storage: 0x00)
            _ = try? await send(liveCmd, logPacket: false)
        }
        return targetSlot
    }

    public static func buildChromaEffectCommand(
        _ effect: Razer25ChromaEffect,
        primary: MakoRGB,
        secondary: MakoRGB? = nil,
        random: Bool = false,
        waveDirection: UInt8 = 1,
        storage: UInt8
    ) -> MakoProtocol.Command {
        switch effect {
        case .off:       return RazerProtocol25.setChromaOff(region: Self.backlightRegion, storage: storage)
        case .static:    return RazerProtocol25.setChromaStatic(region: Self.backlightRegion, color: primary, storage: storage)
        case .breathing: return RazerProtocol25.setChromaBreathing(region: Self.backlightRegion, primary: primary, secondary: secondary, random: random, storage: storage)
        case .spectrum:  return RazerProtocol25.setChromaSpectrum(region: Self.backlightRegion, storage: storage)
        case .wave:      return RazerProtocol25.setChromaWave(region: Self.backlightRegion, direction: waveDirection, speed: 0x28, storage: storage)
        case .reactive:  return RazerProtocol25.setChromaReactive(region: Self.backlightRegion, color: primary, storage: storage)
        case .starlight: return RazerProtocol25.setChromaStarlight(region: Self.backlightRegion, primary: primary, secondary: secondary, random: random, storage: storage)
        }
    }

    public func execute(_ cmd: MakoProtocol.Command) async throws -> MakoProtocol.Response {
        try await send(cmd)
    }
}
