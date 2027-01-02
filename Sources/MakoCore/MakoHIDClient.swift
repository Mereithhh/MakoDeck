import Foundation
import IOKit.hid

public enum MakoHIDError: LocalizedError {
    case deviceNotConnected
    case openFailed(IOReturn)
    case setReportFailed(IOReturn)
    case getReportFailed(IOReturn)
    case deviceReturnedError(UInt8)

    public var errorDescription: String? {
        switch self {
        case .deviceNotConnected:
            return "未检测到通过 USB-C 连接的 Razer Mako X"
        case .openFailed(let code):
            return String(format: "无法打开 HID 接口 (0x%08X)", code)
        case .setReportFailed(let code):
            return String(format: "发送 HID 报告失败 (0x%08X)", code)
        case .getReportFailed(let code):
            return String(format: "读取 HID 响应失败 (0x%08X)", code)
        case .deviceReturnedError(let st):
            return String(format: "固件返回错误状态 (0x%02X)", st)
        }
    }
}

/// Thread-safe IOKit HID client with USB hot-plug monitoring for Razer Mako X.
public final class MakoHIDClient: @unchecked Sendable {
    private let ioQueue = DispatchQueue(label: "com.mereith.makodeck.hid", qos: .userInitiated)
    private var manager: IOHIDManager?
    private var device: IOHIDDevice?
    private var transactionCounter: UInt8 = 0
    private var lastNoResponseSendTime: CFAbsoluteTime = 0
    private var frameBackoffUntil: CFAbsoluteTime = 0

    public var onConnectionChanged: (@Sendable (Bool) -> Void)?
    public var onPacketLogged: (@Sendable (MakoPacketLogEntry) -> Void)?

    public init() {}

    deinit {
        stopMonitoring()
    }

    public var isConnected: Bool {
        ioQueue.sync { device != nil }
    }

    public func startMonitoring() {
        ioQueue.async { [weak self] in
            guard let self, self.manager == nil else { return }
            let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
            let matching: [String: Any] = [
                kIOHIDVendorIDKey as String: MakoProtocol.vendorID,
                kIOHIDProductIDKey as String: MakoProtocol.productID
            ]
            IOHIDManagerSetDeviceMatching(mgr, matching as CFDictionary)

            let context = Unmanaged.passUnretained(self).toOpaque()
            IOHIDManagerRegisterDeviceMatchingCallback(mgr, { ctx, _, _, dev in
                guard let ctx else { return }
                let client = Unmanaged<MakoHIDClient>.fromOpaque(ctx).takeUnretainedValue()
                client.handleAttached(dev)
            }, context)

            IOHIDManagerRegisterDeviceRemovalCallback(mgr, { ctx, _, _, dev in
                guard let ctx else { return }
                let client = Unmanaged<MakoHIDClient>.fromOpaque(ctx).takeUnretainedValue()
                client.handleRemoved(dev)
            }, context)

            IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            let openRes = IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
            self.manager = mgr

            if openRes == kIOReturnSuccess,
               let devs = IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice>,
               let best = self.pickBestDevice(devs) {
                self.attachLocked(best)
            }
        }
    }

    private func pickBestDevice(_ devs: Set<IOHIDDevice>) -> IOHIDDevice? {
        devs.max { a, b in
            let fa = (IOHIDDeviceGetProperty(a, kIOHIDMaxFeatureReportSizeKey as CFString) as? Int) ?? 0
            let fb = (IOHIDDeviceGetProperty(b, kIOHIDMaxFeatureReportSizeKey as CFString) as? Int) ?? 0
            return fa < fb
        }
    }

    public func stopMonitoring() {
        ioQueue.sync {
            if let dev = device {
                IOHIDDeviceClose(dev, IOOptionBits(kIOHIDOptionsTypeNone))
                device = nil
            }
            if let mgr = manager {
                IOHIDManagerUnscheduleFromRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
                IOHIDManagerClose(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
                manager = nil
            }
        }
    }

    private func handleAttached(_ dev: IOHIDDevice) {
        ioQueue.async { [weak self] in
            self?.attachLocked(dev)
        }
    }

    private func attachLocked(_ dev: IOHIDDevice) {
        if device === dev { return }
        let newFeat = (IOHIDDeviceGetProperty(dev, kIOHIDMaxFeatureReportSizeKey as CFString) as? Int) ?? 0
        if let existing = device {
            let oldFeat = (IOHIDDeviceGetProperty(existing, kIOHIDMaxFeatureReportSizeKey as CFString) as? Int) ?? 0
            if newFeat < oldFeat { return }
            IOHIDDeviceClose(existing, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        let res = IOHIDDeviceOpen(dev, IOOptionBits(kIOHIDOptionsTypeNone))
        if res == kIOReturnSuccess {
            device = dev
            onConnectionChanged?(true)
        }
    }

    private func handleRemoved(_ dev: IOHIDDevice) {
        ioQueue.async { [weak self] in
            guard let self else { return }
            if self.device === dev {
                IOHIDDeviceClose(dev, IOOptionBits(kIOHIDOptionsTypeNone))
                self.device = nil
                self.onConnectionChanged?(false)
            }
        }
    }

    public func send(_ command: MakoProtocol.Command, logPacket: Bool = true) async throws -> MakoProtocol.Response {
        try await withCheckedThrowingContinuation { continuation in
            ioQueue.async { [weak self] in
                guard let self else {
                    continuation.resume(throwing: MakoHIDError.deviceNotConnected)
                    return
                }
                do {
                    let resp = try self.sendLocked(command, logPacket: logPacket)
                    continuation.resume(returning: resp)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func sendLocked(_ command: MakoProtocol.Command, logPacket: Bool) throws -> MakoProtocol.Response {
        guard let dev = device else {
            throw MakoHIDError.deviceNotConnected
        }

        let now = CFAbsoluteTimeGetCurrent()
        // Circuit breaker: drop non-essential animation frames while Mako X Full-Speed USB EP0 is recovering
        // from a transient timeout/busy state so usbaudiod / coreaudiod control transfers are never starved.
        if !command.expectResponse && now < frameBackoffUntil {
            return MakoProtocol.Response(
                status: MakoProtocol.Status.busy.rawValue,
                transactionID: 0,
                dataLength: 0,
                commandClass: command.commandClass,
                commandID: command.commandID,
                data: [],
                raw: []
            )
        }

        // Give the MCU a brief settle window when transitioning from fire-and-forget 0x0F/0x03 custom frames
        // to an acknowledged control command (0x0F/0x02 or 0x0F/0x04), preventing dropped packets.
        if command.expectResponse && lastNoResponseSendTime > 0 {
            let elapsed = now - lastNoResponseSendTime
            if elapsed < 0.025 {
                usleep(useconds_t((0.025 - elapsed) * 1_000_000))
            }
            lastNoResponseSendTime = 0
        }

        let startTime = CFAbsoluteTimeGetCurrent()
        var finalTx: [UInt8] = []
        var finalResponse: MakoProtocol.Response?

        let maxSends = command.expectResponse ? 2 : 1
        for sendAttempt in 0..<maxSends {
            transactionCounter = (transactionCounter % 31) + 1
            var txReport = MakoProtocol.encodeReport(command: command, transactionCounter: transactionCounter)
            let expectedTID = txReport[2]
            finalTx = txReport

            let setResult = IOHIDDeviceSetReport(
                dev,
                kIOHIDReportTypeFeature,
                CFIndex(MakoProtocol.reportID),
                &txReport,
                txReport.count
            )
            guard setResult == kIOReturnSuccess else {
                frameBackoffUntil = CFAbsoluteTimeGetCurrent() + 1.5
                throw MakoHIDError.setReportFailed(setResult)
            }

            if !command.expectResponse {
                lastNoResponseSendTime = CFAbsoluteTimeGetCurrent()
                return MakoProtocol.Response(
                    status: MakoProtocol.Status.success.rawValue,
                    transactionID: expectedTID,
                    dataLength: Int(command.dataSize),
                    commandClass: command.commandClass,
                    commandID: command.commandID,
                    data: command.args,
                    raw: txReport
                )
            }

            var matchedResponse: MakoProtocol.Response?
            for attempt in 0..<5 {
                usleep(attempt == 0 ? 30_000 : 25_000)
                var rxReport = [UInt8](repeating: 0, count: MakoProtocol.reportLength)
                rxReport[0] = MakoProtocol.reportID
                var rxLen: CFIndex = rxReport.count
                let getResult = IOHIDDeviceGetReport(
                    dev,
                    kIOHIDReportTypeFeature,
                    CFIndex(MakoProtocol.reportID),
                    &rxReport,
                    &rxLen
                )
                guard getResult == kIOReturnSuccess else {
                    frameBackoffUntil = CFAbsoluteTimeGetCurrent() + 1.5
                    throw MakoHIDError.getReportFailed(getResult)
                }
                let decoded = MakoProtocol.decodeReport(rxReport)
                finalResponse = decoded
                if decoded.status == MakoProtocol.Status.busy.rawValue {
                    continue
                }
                // Guard against stale responses left over from prior fire-and-forget 0x0F/0x03 frames.
                if decoded.commandClass != command.commandClass || decoded.commandID != command.commandID {
                    continue
                }
                matchedResponse = decoded
                break
            }

            if let matched = matchedResponse, matched.isSuccess {
                finalResponse = matched
                break
            }
            if sendAttempt == 0 {
                usleep(20_000)
            }
        }

        let response = finalResponse ?? MakoProtocol.Response(
            status: MakoProtocol.Status.timeout.rawValue,
            transactionID: 0,
            dataLength: 0,
            commandClass: command.commandClass,
            commandID: command.commandID,
            data: [],
            raw: []
        )

        let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
        if logPacket {
            let entry = MakoPacketLogEntry(
                timestamp: Date(),
                label: command.name,
                commandClass: command.commandClass,
                commandID: command.commandID,
                status: response.status,
                durationMs: elapsedMs,
                txHex: MakoProtocol.hexPreview(finalTx, limit: 20),
                rxHex: MakoProtocol.hexPreview(response.raw, limit: 20)
            )
            onPacketLogged?(entry)
        }

        return response
    }

    public func readFullSnapshot() async throws -> MakoDeviceSnapshot {
        var snap = MakoDeviceSnapshot()
        snap.isConnected = isConnected
        guard snap.isConnected else { return snap }

        ioQueue.sync {
            if let dev = device {
                if let prod = IOHIDDeviceGetProperty(dev, kIOHIDProductKey as CFString) as? String {
                    snap.productName = prod.hasPrefix("Razer") ? prod : "Razer \(prod)"
                }
                if let loc = IOHIDDeviceGetProperty(dev, kIOHIDLocationIDKey as CFString) as? UInt32 {
                    snap.locationID = loc
                }
            }
        }

        let interQueryGapNs: UInt64 = 16_000_000 // Yield Full-Speed USB EP0 between control queries for usbaudiod
        if let fw = try? await send(MakoProtocol.getExtendedFirmwareVersion()), fw.isSuccess {
            snap.firmwareVersion = MakoProtocol.parseFirmwareVersion(fw.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let sn = try? await send(MakoProtocol.getSerialNumber()), sn.isSuccess {
            snap.serialNumber = MakoProtocol.parseSerialNumber(sn.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let autoSleep = try? await send(MakoProtocol.getAutoSleepMode()), autoSleep.isSuccess {
            snap.autoSleepEnabled = MakoProtocol.parseAutoSleep(autoSleep.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let tts = try? await send(MakoProtocol.getTimeToSleep()), tts.isSuccess {
            snap.sleepTimeoutSeconds = MakoProtocol.parseTimeToSleep(tts.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let pwr = try? await send(MakoProtocol.getPowerConnectionStatus()), pwr.isSuccess {
            snap.powerStatus = MakoProtocol.parsePowerStatus(pwr.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let src = try? await send(MakoProtocol.getAudioSource()), src.isSuccess {
            snap.audioSource = MakoProtocol.parseAudioSource(src.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let io = try? await send(MakoProtocol.getAudioIOStatus()), io.isSuccess {
            snap.audioIOStatus = MakoProtocol.parseAudioIOStatus(io.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let eqP = try? await send(MakoProtocol.getEQPreset()), eqP.isSuccess {
            snap.eqPreset = MakoProtocol.parseEQPreset(eqP.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let eqB = try? await send(MakoProtocol.getEQBands(preset: snap.eqPreset)), eqB.isSuccess {
            snap.eqBands = MakoProtocol.parseEQBands(eqB.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let br = try? await send(MakoProtocol.getChromaBrightness()), br.isSuccess {
            snap.chroma.brightness = MakoProtocol.parseChromaBrightness(br.data)
        }
        try? await Task.sleep(nanoseconds: interQueryGapNs)
        if let fx = try? await send(MakoProtocol.getChromaEffect()), fx.isSuccess {
            snap.chroma = MakoProtocol.parseChromaEffect(fx.data, current: snap.chroma)
        }
        return snap
    }
}
