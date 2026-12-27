import Foundation

/// Razer Protocol 4.0 wire encoder/decoder for Razer Mako X (VID 0x1532, PID 0x05AD, family JOLIE).
public enum MakoProtocol {
    public static let vendorID: Int = 0x1532
    public static let productID: Int = 0x05AD
    public static let reportID: UInt8 = 0x07
    public static let reportLength: Int = 64
    public static let payloadLength: Int = 63
    public static let deviceTypeAudio: UInt8 = 3 // AudioHeadsetSpeakerMic (3 << 5 = 0x60)

    public enum Status: UInt8 {
        case new = 0x00
        case busy = 0x01
        case success = 0x02
        case failure = 0x03
        case timeout = 0x04
        case notSupported = 0x05
    }

    public struct Command: Sendable {
        public let name: String
        public let dataSize: UInt8
        public let commandClass: UInt8
        public let commandID: UInt8
        public let args: [UInt8]
        public let expectResponse: Bool

        public init(
            name: String,
            dataSize: UInt8,
            commandClass: UInt8,
            commandID: UInt8,
            args: [UInt8] = [],
            expectResponse: Bool = true
        ) {
            self.name = name
            self.dataSize = dataSize
            self.commandClass = commandClass
            self.commandID = commandID
            self.args = args
            self.expectResponse = expectResponse
        }
    }

    public struct Response: Sendable {
        public let status: UInt8
        public let transactionID: UInt8
        public let dataLength: Int
        public let commandClass: UInt8
        public let commandID: UInt8
        public let data: [UInt8]
        public let raw: [UInt8]

        public var isSuccess: Bool { status == Status.success.rawValue }
    }

    // MARK: - Framing & Checksum

    public static func calculateChecksum(payload: [UInt8]) -> UInt8 {
        var crc: UInt8 = 0
        let upper = min(payload.count, 61)
        if upper > 2 {
            for i in 2..<upper {
                crc ^= payload[i]
            }
        }
        return crc
    }

    /// Encodes a Razer Protocol 4.0 command into a 64-byte HID Feature Report (byte 0 = Report ID 0x07).
    public static func encodeReport(command: Command, transactionCounter: UInt8) -> [UInt8] {
        let txn = ((transactionCounter - 1) % 31) + 1
        let tid: UInt8 = (deviceTypeAudio << 5) | txn

        var payload = [UInt8](repeating: 0, count: payloadLength)
        payload[0] = 0x00
        payload[1] = tid
        payload[2] = 0x00
        payload[3] = 0x00
        payload[4] = 0x00
        payload[5] = command.dataSize
        payload[6] = command.commandClass
        payload[7] = command.commandID

        for (idx, byte) in command.args.enumerated() where idx + 8 < 61 {
            payload[idx + 8] = byte
        }

        payload[61] = calculateChecksum(payload: payload)
        payload[62] = 0x00

        return [reportID] + payload
    }

    /// Decodes a 64-byte HID Feature Report returned by the device (byte 0 = Report ID 0x07).
    public static func decodeReport(_ raw: [UInt8]) -> Response {
        guard raw.count >= 10 else {
            return Response(status: Status.failure.rawValue, transactionID: 0, dataLength: 0, commandClass: 0, commandID: 0, data: [], raw: raw)
        }
        let status = raw[1]
        let tid = raw[2]
        let dataLen = Int(raw[6])
        let cls = raw[7]
        let cmd = raw[8]
        let endIdx = min(9 + dataLen, raw.count)
        let data = endIdx > 9 ? Array(raw[9..<endIdx]) : []
        return Response(status: status, transactionID: tid, dataLength: dataLen, commandClass: cls, commandID: cmd, data: data, raw: raw)
    }

    // MARK: - EQ Band Sign-Magnitude Encoding

    public static func encodeEQGain(_ db: Int) -> UInt8 {
        let clamped = max(-12, min(12, db))
        if clamped < 0 {
            return 0x80 | UInt8(-clamped)
        }
        return UInt8(clamped)
    }

    public static func decodeEQGain(_ byte: UInt8) -> Int {
        if (byte & 0x80) != 0 {
            return -Int(byte & 0x7F)
        }
        return Int(byte)
    }

    // MARK: - Device Info Commands (Class 0x00)

    public static func getExtendedFirmwareVersion() -> Command {
        Command(name: "Get Extended Firmware Version", dataSize: 4, commandClass: 0x00, commandID: 0x87)
    }

    public static func getSerialNumber() -> Command {
        Command(name: "Get Serial Number", dataSize: 22, commandClass: 0x00, commandID: 0x82)
    }

    public static func parseFirmwareVersion(_ data: [UInt8]) -> String {
        guard data.count >= 4 else { return "—" }
        return "v\(data[0]).\(data[1]).\(data[2]).\(data[3])"
    }

    public static func parseSerialNumber(_ data: [UInt8]) -> String {
        let bytes = data.prefix { $0 != 0 }
        return String(bytes: bytes, encoding: .ascii)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "—"
    }

    // MARK: - Power & Auto-Sleep Commands (Class 0x07)

    public static func getAutoSleepMode(profileID: UInt8 = 0) -> Command {
        Command(name: "Get Auto Sleep Mode", dataSize: 1, commandClass: 0x07, commandID: 0x88, args: [profileID])
    }

    public static func setAutoSleepMode(enabled: Bool, profileID: UInt8 = 0) -> Command {
        Command(name: "Set Auto Sleep Mode", dataSize: 2, commandClass: 0x07, commandID: 0x08, args: [profileID, enabled ? 1 : 0])
    }

    public static func getTimeToSleep() -> Command {
        Command(name: "Get Time To Sleep", dataSize: 0, commandClass: 0x07, commandID: 0x83)
    }

    public static func setTimeToSleep(seconds: Int) -> Command {
        let clamped = max(60, min(65535, seconds))
        let hi = UInt8((clamped >> 8) & 0xFF)
        let lo = UInt8(clamped & 0xFF)
        return Command(name: "Set Time To Sleep", dataSize: 2, commandClass: 0x07, commandID: 0x03, args: [hi, lo])
    }

    public static func getPowerConnectionStatus() -> Command {
        Command(name: "Get Power Connection Status", dataSize: 0, commandClass: 0x07, commandID: 0x9A)
    }

    public static func parseAutoSleep(_ data: [UInt8]) -> Bool {
        guard data.count >= 2 else { return false }
        return data[1] != 0
    }

    public static func parseTimeToSleep(_ data: [UInt8]) -> Int {
        guard data.count >= 2 else { return 900 }
        return (Int(data[0]) << 8) | Int(data[1])
    }

    public static func parsePowerStatus(_ data: [UInt8]) -> MakoPowerStatus {
        guard data.count >= 2 else { return MakoPowerStatus() }
        let pc = MakoPCPowerStatus(rawValue: data[0]) ?? .notConnected
        let pd = MakoPDPowerStatus(rawValue: data[1]) ?? .none
        return MakoPowerStatus(pcStatus: pc, pdStatus: pd)
    }

    // MARK: - Audio Source, I/O & Hardware 10-Band EQ Commands (Class 0x18)

    public static func getAudioSource(profileID: UInt8 = 0) -> Command {
        Command(name: "Get Audio Source", dataSize: 2, commandClass: 0x18, commandID: 0x92, args: [profileID, 0])
    }

    public static func setAudioSource(_ source: MakoAudioSource, profileID: UInt8 = 0) -> Command {
        Command(name: "Set Audio Source", dataSize: 2, commandClass: 0x18, commandID: 0x12, args: [profileID, source.rawValue])
    }

    public static func getAudioIOStatus() -> Command {
        Command(name: "Get Audio I/O Status", dataSize: 5, commandClass: 0x18, commandID: 0x93)
    }

    public static func getEQPreset(profileID: UInt8 = 0, group: UInt8 = 0) -> Command {
        Command(name: "Get EQ Preset", dataSize: 3, commandClass: 0x18, commandID: 0x80, args: [profileID, 1, group])
    }

    public static func setEQPreset(_ preset: MakoEQPreset, profileID: UInt8 = 0, group: UInt8 = 0) -> Command {
        Command(name: "Set EQ Preset", dataSize: 4, commandClass: 0x18, commandID: 0x00, args: [profileID, 1, group, preset.rawValue])
    }

    public static func getEQBands(preset: MakoEQPreset, profileID: UInt8 = 0, group: UInt8 = 0) -> Command {
        Command(name: "Get EQ Bands", dataSize: 4, commandClass: 0x18, commandID: 0x81, args: [profileID, 1, group, preset.rawValue])
    }

    public static func setEQBands(_ bands: [Int], preset: MakoEQPreset, profileID: UInt8 = 0, group: UInt8 = 0) -> Command {
        var args: [UInt8] = [profileID, 1, group, preset.rawValue]
        for i in 0..<10 {
            let v = i < bands.count ? bands[i] : 0
            args.append(encodeEQGain(v))
        }
        return Command(name: "Set EQ Bands", dataSize: 14, commandClass: 0x18, commandID: 0x01, args: args)
    }

    public static func parseAudioSource(_ data: [UInt8]) -> MakoAudioSource {
        guard data.count >= 2 else { return .usb }
        return MakoAudioSource(rawValue: data[1]) ?? .usb
    }

    public static func parseAudioIOStatus(_ data: [UInt8]) -> MakoAudioIOStatus {
        guard data.count >= 5 else { return MakoAudioIOStatus() }
        return MakoAudioIOStatus(
            headphone: data[0] != 0,
            usb: data[1] != 0,
            auxIn: data[2] != 0,
            spdifIn: data[3] != 0,
            bluetooth: data[4] != 0
        )
    }

    public static func parseEQPreset(_ data: [UInt8]) -> MakoEQPreset {
        guard data.count >= 4 else { return .default }
        return MakoEQPreset(rawValue: data[3]) ?? .default
    }

    public static func parseEQBands(_ data: [UInt8]) -> [Int] {
        guard data.count >= 14 else { return Array(repeating: 0, count: 10) }
        return (0..<10).map { decodeEQGain(data[$0 + 4]) }
    }

    // MARK: - Chroma RGB Commands (Class 0x0F)

    public static func getChromaBrightness(profileID: UInt8 = 0, regionID: UInt8 = 0) -> Command {
        Command(name: "Get Chroma Brightness", dataSize: 3, commandClass: 0x0F, commandID: 0x84, args: [profileID, regionID, 0])
    }

    public static func setChromaBrightness(_ brightness: UInt8, profileID: UInt8 = 0, regionID: UInt8 = 0) -> Command {
        Command(name: "Set Chroma Brightness", dataSize: 3, commandClass: 0x0F, commandID: 0x04, args: [profileID, regionID, brightness])
    }

    public static func getChromaEffect(profileID: UInt8 = 0, regionID: UInt8 = 0) -> Command {
        Command(name: "Get Chroma Effect", dataSize: 2, commandClass: 0x0F, commandID: 0x82, args: [profileID, regionID])
    }

    public static func setChromaOff(profileID: UInt8 = 0, regionID: UInt8 = 0) -> Command {
        Command(name: "Set Chroma Off", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [profileID, regionID, 0x00, 0x00, 0x00, 0x00])
    }

    public static func setChromaStatic(color: MakoRGB, profileID: UInt8 = 0, regionID: UInt8 = 0) -> Command {
        Command(
            name: "Set Chroma Static",
            dataSize: 9,
            commandClass: 0x0F,
            commandID: 0x02,
            args: [profileID, regionID, 0x01, 0x00, 0x00, 0x01, color.r, color.g, color.b]
        )
    }

    public static func setChromaBreathing(
        primary: MakoRGB,
        secondary: MakoRGB? = nil,
        random: Bool = false,
        profileID: UInt8 = 0,
        regionID: UInt8 = 0
    ) -> Command {
        if random {
            return Command(
                name: "Set Chroma Breathing (Random)",
                dataSize: 6,
                commandClass: 0x0F,
                commandID: 0x02,
                args: [profileID, regionID, 0x02, 0x00, 0x00, 0x00]
            )
        } else if let sec = secondary {
            return Command(
                name: "Set Chroma Breathing (Dual)",
                dataSize: 12,
                commandClass: 0x0F,
                commandID: 0x02,
                args: [profileID, regionID, 0x02, 0x00, 0x00, 0x02, primary.r, primary.g, primary.b, sec.r, sec.g, sec.b]
            )
        } else {
            return Command(
                name: "Set Chroma Breathing (Single)",
                dataSize: 9,
                commandClass: 0x0F,
                commandID: 0x02,
                args: [profileID, regionID, 0x02, 0x00, 0x00, 0x01, primary.r, primary.g, primary.b]
            )
        }
    }

    public static func setChromaSpectrum(profileID: UInt8 = 0, regionID: UInt8 = 0) -> Command {
        Command(name: "Set Chroma Spectrum", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [profileID, regionID, 0x03, 0x00, 0x00, 0x00])
    }

    public static func setChromaCustomMode(profileID: UInt8 = 0, regionID: UInt8 = 0) -> Command {
        Command(name: "Set Chroma Custom Mode", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [profileID, regionID, 0x08, 0x00, 0x00, 0x00])
    }

    /// Sends a 10-zone underglow RGB frame (zones 0..9 = 30 RGB bytes).
    public static func setChromaCustomFrame(
        zones: [MakoRGB],
        profileID: UInt8 = 0,
        regionID: UInt8 = 0,
        expectResponse: Bool = false
    ) -> Command {
        var args: [UInt8] = [profileID, regionID, 0x00, 0x00, 0x09]
        for i in 0..<10 {
            let c = i < zones.count ? zones[i] : .off
            args.append(c.r)
            args.append(c.g)
            args.append(c.b)
        }
        return Command(
            name: "Set Chroma 10-Zone Frame",
            dataSize: UInt8(args.count),
            commandClass: 0x0F,
            commandID: 0x03,
            args: args,
            expectResponse: expectResponse
        )
    }

    public static func parseChromaBrightness(_ data: [UInt8]) -> UInt8 {
        guard data.count >= 3 else { return 178 }
        return data[2]
    }

    public static func parseChromaEffect(_ data: [UInt8], current: MakoChromaState) -> MakoChromaState {
        guard data.count >= 6 else { return current }
        var state = current
        state.mode = MakoHardwareChromaMode(rawValue: data[2]) ?? .spectrum
        let numColors = Int(data[5])
        if numColors == 0 && state.mode == .breathing {
            state.breathingRandom = true
        } else if numColors >= 1 && data.count >= 9 {
            state.breathingRandom = false
            state.primaryColor = MakoRGB(r: data[6], g: data[7], b: data[8])
            if numColors >= 2 && data.count >= 12 {
                state.secondaryColor = MakoRGB(r: data[9], g: data[10], b: data[11])
            }
        }
        return state
    }

    public static func hexPreview(_ bytes: [UInt8], limit: Int = 24) -> String {
        bytes.prefix(limit).map { String(format: "%02X", $0) }.joined(separator: " ")
    }
}
