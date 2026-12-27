import Foundation
import CRazerUSB

/// Classic 90-byte Razer Protocol 2.5 encoder/decoder & zero-permission USB Control EP0 transport
/// used by Razer Basilisk V3 Pro 35K (0x00CC / 0x00CD) and Razer Huntsman V3 Pro TKL 8KHz (0x02D0).
public enum RazerProtocol25 {
    public static let reportLength = 90
    public static let defaultTransactionID: UInt8 = 0x1F

    public static func calculateChecksum(_ report: [UInt8]) -> UInt8 {
        var crc: UInt8 = 0
        let upper = min(report.count, 88)
        if upper > 2 {
            for i in 2..<upper {
                crc ^= report[i]
            }
        }
        return crc
    }

    public static func encodeReport(command: MakoProtocol.Command, transactionID: UInt8 = defaultTransactionID) -> [UInt8] {
        var r = [UInt8](repeating: 0, count: reportLength)
        r[0] = 0x00
        r[1] = transactionID
        r[5] = command.dataSize
        r[6] = command.commandClass
        r[7] = command.commandID
        for (i, b) in command.args.enumerated() where i + 8 < 88 {
            r[i + 8] = b
        }
        r[88] = calculateChecksum(r)
        r[89] = 0x00
        return r
    }

    public static func decodeReport(_ raw: [UInt8]) -> MakoProtocol.Response {
        guard raw.count >= 9 else {
            return MakoProtocol.Response(status: 0x03, transactionID: 0, dataLength: 0, commandClass: 0, commandID: 0, data: [], raw: raw)
        }
        let status = raw[0]
        let tid = raw[1]
        let dlen = Int(raw[5])
        let cls = raw[6]
        let cmd = raw[7]
        let endIdx = min(8 + dlen, 88)
        let data = endIdx > 8 ? Array(raw[8..<endIdx]) : []
        return MakoProtocol.Response(status: status, transactionID: tid, dataLength: dlen, commandClass: cls, commandID: cmd, data: data, raw: raw)
    }

    // MARK: - Shared Chroma Extended Matrix Effects (Class 0x0F)
    // Note: Byte 0 (`storage`) is Variable Storage (0x01 = VARSTORE, 0x00 = NOSTORE) on mice/mousemats,
    // and Onboard Profile Slot ID (0x00 = active live buffer, 0x01..0x06 = onboard slots) on Huntsman V3 Pro.

    public static func getChromaBrightness(region: UInt8, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Chroma Brightness (p\(storage)/r\(region))", dataSize: 3, commandClass: 0x0F, commandID: 0x84, args: [storage, region, 0x00])
    }

    public static func setChromaBrightness(region: UInt8, brightness: UInt8, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Chroma Brightness (p\(storage)/r\(region))", dataSize: 3, commandClass: 0x0F, commandID: 0x04, args: [storage, region, brightness])
    }

    public static func getChromaEffect(region: UInt8, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Get Chroma Effect (p\(storage)/r\(region))", dataSize: 2, commandClass: 0x0F, commandID: 0x82, args: [storage, region])
    }

    public static func setChromaOff(region: UInt8, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Chroma Off", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x00, 0x00, 0x00, 0x00])
    }

    public static func setChromaStatic(region: UInt8, color: MakoRGB, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Chroma Static", dataSize: 9, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x01, 0x00, 0x00, 0x01, color.r, color.g, color.b])
    }

    public static func setChromaBreathing(region: UInt8, primary: MakoRGB, secondary: MakoRGB? = nil, random: Bool = false, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        if random {
            return MakoProtocol.Command(name: "Set Chroma Breathing (Random)", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x02, 0x00, 0x00, 0x00])
        } else if let sec = secondary {
            return MakoProtocol.Command(name: "Set Chroma Breathing (Dual)", dataSize: 12, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x02, 0x00, 0x00, 0x02, primary.r, primary.g, primary.b, sec.r, sec.g, sec.b])
        } else {
            return MakoProtocol.Command(name: "Set Chroma Breathing (Single)", dataSize: 9, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x02, 0x00, 0x00, 0x01, primary.r, primary.g, primary.b])
        }
    }

    public static func setChromaSpectrum(region: UInt8, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Chroma Spectrum", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x03, 0x00, 0x00, 0x00])
    }

    public static func setChromaWave(region: UInt8, direction: UInt8 = 1, speed: UInt8 = 0x28, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Chroma Wave", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x04, direction, speed, 0x00])
    }

    public static func setChromaReactive(region: UInt8, color: MakoRGB, speed: UInt8 = 2, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Chroma Reactive", dataSize: 9, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x05, 0x00, speed, 0x01, color.r, color.g, color.b])
    }

    public static func setChromaStarlight(region: UInt8, primary: MakoRGB, secondary: MakoRGB? = nil, random: Bool = false, speed: UInt8 = 2, storage: UInt8 = 0x01) -> MakoProtocol.Command {
        if random {
            return MakoProtocol.Command(name: "Set Chroma Starlight (Random)", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x07, 0x00, speed, 0x00])
        } else if let sec = secondary {
            return MakoProtocol.Command(name: "Set Chroma Starlight (Dual)", dataSize: 12, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x07, 0x00, speed, 0x02, primary.r, primary.g, primary.b, sec.r, sec.g, sec.b])
        } else {
            return MakoProtocol.Command(name: "Set Chroma Starlight (Single)", dataSize: 9, commandClass: 0x0F, commandID: 0x02, args: [storage, region, 0x07, 0x00, speed, 0x01, primary.r, primary.g, primary.b])
        }
    }

    public static func setChromaCustomMode(region: UInt8 = 0x00) -> MakoProtocol.Command {
        MakoProtocol.Command(name: "Set Chroma Custom Mode", dataSize: 6, commandClass: 0x0F, commandID: 0x02, args: [0x00, region, 0x08, 0x00, 0x00, 0x00])
    }

    public static func setChromaCustomFrame(row: UInt8 = 0, colors: [MakoRGB], expectResponse: Bool = true) -> MakoProtocol.Command {
        let clamped = Array(colors.prefix(25))
        let stopCol = UInt8(max(0, clamped.count - 1))
        var args: [UInt8] = [0x00, 0x00, row, 0x00, stopCol]
        args.reserveCapacity(5 + clamped.count * 3)
        for c in clamped {
            args.append(c.r)
            args.append(c.g)
            args.append(c.b)
        }
        return MakoProtocol.Command(
            name: "Set Chroma Custom Frame (\(clamped.count) LEDs)",
            dataSize: UInt8(args.count),
            commandClass: 0x0F,
            commandID: 0x03,
            args: args,
            expectResponse: expectResponse
        )
    }
}

/// Thread-safe USB Control EP0 transport for 90-byte Protocol 2.5 Razer devices.
public final class RazerUSB90Client: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.mereith.makodeck.usb90", qos: .userInitiated)
    public var onPacketLogged: (@Sendable (MakoPacketLogEntry) -> Void)?

    public init() {}

    public func isDevicePresent(productID: Int) -> Bool {
        razer_usb_device_present(UInt16(MakoProtocol.vendorID), UInt16(productID))
    }

    public func send(
        deviceLabel: String,
        productID: Int,
        interfaceIndex: UInt16,
        command: MakoProtocol.Command,
        transactionID: UInt8 = RazerProtocol25.defaultTransactionID,
        delayUsec: UInt32 = 32_000,
        logPacket: Bool = true
    ) async throws -> MakoProtocol.Response {
        try await withCheckedThrowingContinuation { continuation in
            queue.async { [weak self] in
                guard let self else {
                    continuation.resume(throwing: MakoHIDError.deviceNotConnected)
                    return
                }
                let startTime = CFAbsoluteTimeGetCurrent()
                let tx = RazerProtocol25.encodeReport(command: command, transactionID: transactionID)
                var rx = [UInt8](repeating: 0, count: 90)
                let ret = tx.withUnsafeBufferPointer { txPtr in
                    rx.withUnsafeMutableBufferPointer { rxPtr in
                        razer_usb_transfer90(
                            UInt16(MakoProtocol.vendorID),
                            UInt16(productID),
                            interfaceIndex,
                            txPtr.baseAddress!,
                            rxPtr.baseAddress!,
                            delayUsec,
                            command.expectResponse
                        )
                    }
                }
                guard ret == 0 else {
                    continuation.resume(throwing: ret == -1 ? MakoHIDError.deviceNotConnected : MakoHIDError.setReportFailed(ret))
                    return
                }

                let response = command.expectResponse
                    ? RazerProtocol25.decodeReport(rx)
                    : MakoProtocol.Response(status: 0x02, transactionID: transactionID, dataLength: Int(command.dataSize), commandClass: command.commandClass, commandID: command.commandID, data: command.args, raw: tx)

                if logPacket {
                    let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
                    let entry = MakoPacketLogEntry(
                        timestamp: Date(),
                        label: "[\(deviceLabel)] \(command.name)",
                        commandClass: command.commandClass,
                        commandID: command.commandID,
                        status: response.status,
                        durationMs: elapsedMs,
                        txHex: MakoProtocol.hexPreview(tx, limit: 20),
                        rxHex: MakoProtocol.hexPreview(response.raw, limit: 20)
                    )
                    self.onPacketLogged?(entry)
                }

                continuation.resume(returning: response)
            }
        }
    }
}
