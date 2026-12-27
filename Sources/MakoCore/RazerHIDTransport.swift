import Foundation
import IOKit.hid

/// Generic multi-device USB HID manager watching ALL Razer (`VID 0x1532`) peripherals on macOS.
/// Automatically handles hot-plug attachment/removal and routes Protocol 4.0 / 2.5 HID reports per PID.
public final class RazerHIDBus: @unchecked Sendable {
    public static let razerVendorID = 0x1532

    private let ioQueue = DispatchQueue(label: "com.mereith.makodeck.razerbus", qos: .userInitiated)
    private var manager: IOHIDManager?

    private struct AttachedEntry {
        let device: IOHIDDevice
        let info: DiscoveredRazerDevice
        var txnCounter: UInt8 = 0
    }

    // Keyed by productID (keeping best control interface per physical PID)
    private var attachedByPID: [Int: AttachedEntry] = [:]

    public var onDevicesChanged: (@Sendable ([DiscoveredRazerDevice]) -> Void)?
    public var onPacketLogged: (@Sendable (MakoPacketLogEntry) -> Void)?

    public init() {}

    deinit {
        stopMonitoring()
    }

    public func startMonitoring() {
        ioQueue.async { [weak self] in
            guard let self, self.manager == nil else { return }
            let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
            let match: [String: Any] = [kIOHIDVendorIDKey as String: Self.razerVendorID]
            IOHIDManagerSetDeviceMatching(mgr, match as CFDictionary)

            let ctx = Unmanaged.passUnretained(self).toOpaque()
            IOHIDManagerRegisterDeviceMatchingCallback(mgr, { ctx, _, _, dev in
                guard let ctx else { return }
                Unmanaged<RazerHIDBus>.fromOpaque(ctx).takeUnretainedValue().handleMatched(dev)
            }, ctx)

            IOHIDManagerRegisterDeviceRemovalCallback(mgr, { ctx, _, _, dev in
                guard let ctx else { return }
                Unmanaged<RazerHIDBus>.fromOpaque(ctx).takeUnretainedValue().handleRemoved(dev)
            }, ctx)

            IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            let res = IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
            self.manager = mgr

            if res == kIOReturnSuccess, let devs = IOHIDManagerCopyDevices(mgr) as? Set<IOHIDDevice> {
                for d in devs {
                    self.registerLocked(d)
                }
                self.emitChangedLocked()
            }
        }
    }

    public func stopMonitoring() {
        ioQueue.sync {
            for (_, entry) in attachedByPID {
                IOHIDDeviceClose(entry.device, IOOptionBits(kIOHIDOptionsTypeNone))
            }
            attachedByPID.removeAll()
            if let mgr = manager {
                IOHIDManagerUnscheduleFromRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
                IOHIDManagerClose(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
                manager = nil
            }
        }
    }

    public func currentDevices() -> [DiscoveredRazerDevice] {
        ioQueue.sync { sortedDevicesLocked() }
    }

    public func isConnected(productID: Int) -> Bool {
        ioQueue.sync { attachedByPID[productID] != nil }
    }

    private func handleMatched(_ dev: IOHIDDevice) {
        ioQueue.async { [weak self] in
            guard let self else { return }
            if self.registerLocked(dev) {
                self.emitChangedLocked()
            }
        }
    }

    private func handleRemoved(_ dev: IOHIDDevice) {
        ioQueue.async { [weak self] in
            guard let self else { return }
            var changed = false
            for (pid, entry) in self.attachedByPID where entry.device === dev {
                IOHIDDeviceClose(dev, IOOptionBits(kIOHIDOptionsTypeNone))
                self.attachedByPID.removeValue(forKey: pid)
                changed = true
            }
            if changed {
                self.emitChangedLocked()
            }
        }
    }

    @discardableResult
    private func registerLocked(_ dev: IOHIDDevice) -> Bool {
        let vid = (IOHIDDeviceGetProperty(dev, kIOHIDVendorIDKey as CFString) as? Int) ?? 0
        let pid = (IOHIDDeviceGetProperty(dev, kIOHIDProductIDKey as CFString) as? Int) ?? 0
        guard vid == Self.razerVendorID, pid != 0 else { return false }

        let usagePage = (IOHIDDeviceGetProperty(dev, kIOHIDPrimaryUsagePageKey as CFString) as? Int) ?? 0
        let usage = (IOHIDDeviceGetProperty(dev, kIOHIDPrimaryUsageKey as CFString) as? Int) ?? 0
        let maxFeat = (IOHIDDeviceGetProperty(dev, kIOHIDMaxFeatureReportSizeKey as CFString) as? Int) ?? 0
        let loc = (IOHIDDeviceGetProperty(dev, kIOHIDLocationIDKey as CFString) as? UInt32) ?? 0
        let rawName = (IOHIDDeviceGetProperty(dev, kIOHIDProductKey as CFString) as? String) ?? String(format: "Razer 0x%04X", pid)
        let productName = rawName.localizedCaseInsensitiveContains("Razer") ? rawName : "Razer \(rawName)"
        let desc = RazerDriverRegistry.descriptor(forVendorID: vid, productID: pid)

        // Score interfaces so we bind to the true vendor/control HID interface (not keyboard/mouse boot interface).
        let newScore = interfaceScore(maxFeat: maxFeat, usagePage: usagePage, descriptor: desc)
        if let existing = attachedByPID[pid] {
            let oldScore = interfaceScore(maxFeat: existing.info.maxFeatureReportSize, usagePage: existing.info.usagePage, descriptor: existing.info.descriptor)
            if newScore <= oldScore {
                return false
            }
            IOHIDDeviceClose(existing.device, IOOptionBits(kIOHIDOptionsTypeNone))
        }

        // Open only Protocol 4.0 devices managed directly by RazerHIDBus (exclude Mako X owned by MakoHIDClient
        // and Protocol 2.5 devices owned by RazerUSB90Client to avoid redundant IOHIDDevice handles).
        let managedByBus = (pid != MakoProtocol.productID) && ((desc?.framing == .audioReport7_64) || (desc == nil && maxFeat >= 64))
        if managedByBus {
            _ = IOHIDDeviceOpen(dev, IOOptionBits(kIOHIDOptionsTypeNone))
        }

        let info = DiscoveredRazerDevice(
            id: "\(pid)-\(loc)",
            vendorID: vid,
            productID: pid,
            productName: productName,
            locationID: loc,
            usagePage: usagePage,
            usage: usage,
            maxFeatureReportSize: maxFeat,
            descriptor: desc
        )
        attachedByPID[pid] = AttachedEntry(device: dev, info: info)
        return true
    }

    private func interfaceScore(maxFeat: Int, usagePage: Int, descriptor: RazerDeviceDescriptor?) -> Int {
        var score = 0
        if maxFeat >= 64 { score += 100 }
        if maxFeat == 90 || maxFeat == 91 { score += 20 }
        if usagePage == 0x000C { score += 50 }
        if usagePage == 0xFF00 { score += 40 }
        if let d = descriptor, maxFeat == d.reportLength { score += 60 }
        return score
    }

    private func sortedDevicesLocked() -> [DiscoveredRazerDevice] {
        attachedByPID.values.map(\.info).sorted { a, b in
            if a.isSupported != b.isSupported { return a.isSupported }
            return a.productID < b.productID
        }
    }

    private func emitChangedLocked() {
        let list = sortedDevicesLocked()
        onDevicesChanged?(list)
    }

    /// Sends a 64-byte Report ID 0x07 Razer Audio/Protocol 4.0 HID command to a specific Razer product ID.
    public func sendAudioReport7(
        productID: Int,
        command: MakoProtocol.Command,
        logPacket: Bool = true
    ) async throws -> MakoProtocol.Response {
        try await withCheckedThrowingContinuation { continuation in
            ioQueue.async { [weak self] in
                guard let self else {
                    continuation.resume(throwing: MakoHIDError.deviceNotConnected)
                    return
                }
                do {
                    let resp = try self.sendAudioReport7Locked(productID: productID, command: command, logPacket: logPacket)
                    continuation.resume(returning: resp)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func sendAudioReport7Locked(
        productID: Int,
        command: MakoProtocol.Command,
        logPacket: Bool
    ) throws -> MakoProtocol.Response {
        guard var entry = attachedByPID[productID] else {
            throw MakoHIDError.deviceNotConnected
        }

        let startTime = CFAbsoluteTimeGetCurrent()
        entry.txnCounter = (entry.txnCounter % 31) + 1
        attachedByPID[productID] = entry

        var txReport = MakoProtocol.encodeReport(command: command, transactionCounter: entry.txnCounter)
        let setResult = IOHIDDeviceSetReport(
            entry.device,
            kIOHIDReportTypeFeature,
            CFIndex(MakoProtocol.reportID),
            &txReport,
            txReport.count
        )
        guard setResult == kIOReturnSuccess else {
            throw MakoHIDError.setReportFailed(setResult)
        }

        if !command.expectResponse {
            return MakoProtocol.Response(
                status: MakoProtocol.Status.success.rawValue,
                transactionID: txReport[2],
                dataLength: Int(command.dataSize),
                commandClass: command.commandClass,
                commandID: command.commandID,
                data: command.args,
                raw: txReport
            )
        }

        var lastResp: MakoProtocol.Response?
        for attempt in 0..<4 {
            usleep(attempt == 0 ? 30_000 : 25_000)
            var rx = [UInt8](repeating: 0, count: MakoProtocol.reportLength)
            rx[0] = MakoProtocol.reportID
            var rxLen: CFIndex = rx.count
            let getRes = IOHIDDeviceGetReport(
                entry.device,
                kIOHIDReportTypeFeature,
                CFIndex(MakoProtocol.reportID),
                &rx,
                &rxLen
            )
            guard getRes == kIOReturnSuccess else {
                throw MakoHIDError.getReportFailed(getRes)
            }
            let decoded = MakoProtocol.decodeReport(rx)
            lastResp = decoded
            if decoded.status == MakoProtocol.Status.busy.rawValue {
                continue
            }
            break
        }

        let response = lastResp ?? MakoProtocol.Response(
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
            let prefix = entry.info.displayName.replacingOccurrences(of: "Razer ", with: "")
            let logEntry = MakoPacketLogEntry(
                timestamp: Date(),
                label: "[\(prefix)] \(command.name)",
                commandClass: command.commandClass,
                commandID: command.commandID,
                status: response.status,
                durationMs: elapsedMs,
                txHex: MakoProtocol.hexPreview(txReport, limit: 20),
                rxHex: MakoProtocol.hexPreview(response.raw, limit: 20)
            )
            onPacketLogged?(logEntry)
        }
        return response
    }
}
