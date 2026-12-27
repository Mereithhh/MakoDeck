import Foundation

/// Delivery channel Razer publishes firmware updates on for a given USB Product ID.
public enum FirmwareUpdateTrack: String, Equatable, Sendable {
    /// Officially published in Razer's macOS FWSDK cloud bucket (`fwsdk.razersynapse.com/MacOS/<PID>/`).
    case macOSSDK
    /// Published in Windows FWSDK bucket + Windows standalone `.exe` Customer Firmware Updater (CFU).
    case windowsSDKAndCFU
    /// Published only as a Windows standalone `.exe` Customer Firmware Updater (CFU).
    case windowsCFUOnly
    /// No public firmware update published in Razer's cloud manifest.
    case nonePublished

    public var label: String {
        switch self {
        case .macOSSDK: return "macOS FWSDK"
        case .windowsSDKAndCFU: return "Windows FWSDK / EXE"
        case .windowsCFUOnly: return "Windows 独立更新器"
        case .nonePublished: return "暂无官方新固件"
        }
    }
}

public enum FirmwareCheckState: Equatable, Sendable {
    case upToDate
    case updateAvailable
    case accessoryRequired(requiredPIDs: [Int])
    case noPublicUpdate
    case failed(String)

    public var hasActionableUpdate: Bool {
        if case .updateAvailable = self { return true }
        return false
    }
}

public struct DeviceFirmwareTarget: Equatable, Sendable {
    /// Canonical product ID used in Razer's `apps.razer.com/synapse/products/<PID>/mw/manifest.json`.
    public let manifestPID: Int
    /// Actual connected USB PID (e.g. `0x00CD` dongle while `manifestPID` is `0x00CC`).
    public let activePID: Int
    public let deviceName: String
    public let currentVersion: String

    public init(manifestPID: Int, activePID: Int? = nil, deviceName: String, currentVersion: String) {
        self.manifestPID = manifestPID
        self.activePID = activePID ?? manifestPID
        self.deviceName = deviceName
        self.currentVersion = currentVersion
    }
}

public struct DeviceFirmwareStatus: Identifiable, Equatable, Sendable {
    public var id: Int { manifestPID }
    public let manifestPID: Int
    public let activePID: Int
    public let deviceName: String
    public let currentVersion: String
    public let latestVersion: String?
    public let guideURL: URL?
    public let releaseDate: Date?
    public let packageSizeBytes: Int64?
    public let requiredConnectedPIDs: [Int]
    public let track: FirmwareUpdateTrack
    public let state: FirmwareCheckState
    public let macOSFlashNote: String
    public let checkedAt: Date

    public init(
        manifestPID: Int,
        activePID: Int,
        deviceName: String,
        currentVersion: String,
        latestVersion: String?,
        guideURL: URL?,
        releaseDate: Date?,
        packageSizeBytes: Int64?,
        requiredConnectedPIDs: [Int],
        track: FirmwareUpdateTrack,
        state: FirmwareCheckState,
        macOSFlashNote: String,
        checkedAt: Date = Date()
    ) {
        self.manifestPID = manifestPID
        self.activePID = activePID
        self.deviceName = deviceName
        self.currentVersion = currentVersion
        self.latestVersion = latestVersion
        self.guideURL = guideURL
        self.releaseDate = releaseDate
        self.packageSizeBytes = packageSizeBytes
        self.requiredConnectedPIDs = requiredConnectedPIDs
        self.track = track
        self.state = state
        self.macOSFlashNote = macOSFlashNote
        self.checkedAt = checkedAt
    }

    public var formattedSize: String? {
        guard let bytes = packageSizeBytes, bytes > 0 else { return nil }
        let mb = Double(bytes) / (1024.0 * 1024.0)
        return String(format: "%.1f MB", mb)
    }

    public var formattedReleaseDate: String? {
        guard let date = releaseDate else { return nil }
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        fmt.timeZone = TimeZone(identifier: "Asia/Singapore")
        return fmt.string(from: date)
    }
}

/// Read-only cloud firmware version checker against Razer's official Synapse 4 product manifests
/// (`apps.razer.com`) and FWSDK buckets (`fwsdk.razersynapse.com`). Never triggers hardware flashing.
public final class FirmwareUpdateService: @unchecked Sendable {
    private let session: URLSession

    public init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 6
            config.timeoutIntervalForResource = 10
            config.httpMaximumConnectionsPerHost = 12
            config.requestCachePolicy = .reloadIgnoringLocalCacheData
            self.session = URLSession(configuration: config)
        }
    }

    // MARK: - Semantic Version Comparison

    /// Parses strings like `"v1.0.11.0"` or `"1.4.0.0"` into integer components `[1, 0, 11, 0]`.
    public static func parseVersion(_ raw: String) -> [Int]? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != "—" else { return nil }
        let stripped = trimmed.hasPrefix("v") || trimmed.hasPrefix("V")
            ? String(trimmed.dropFirst())
            : trimmed
        let parts = stripped.split(separator: ".").map { Int($0) }
        guard !parts.isEmpty, parts.allSatisfy({ $0 != nil }) else { return nil }
        return parts.compactMap { $0 }
    }

    /// Returns `true` if `candidate` is strictly newer than `current` numerically.
    public static func isNewerVersion(_ candidate: String, than current: String) -> Bool {
        guard let a = parseVersion(candidate), let b = parseVersion(current) else { return false }
        let count = max(a.count, b.count)
        for i in 0..<count {
            let av = i < a.count ? a[i] : 0
            let bv = i < b.count ? b[i] : 0
            if av != bv { return av > bv }
        }
        return false
    }

    public static func normalizedVersion(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != "—" else { return "—" }
        return (trimmed.hasPrefix("v") || trimmed.hasPrefix("V")) ? "v" + trimmed.dropFirst() : "v" + trimmed
    }

    /// Detects whether Razer Synapse for Mac's official `FirmwareUpdaterSDK_*.dylib` is installed locally.
    public static func detectLocalMacOSFWSDKPath() -> String? {
        let base = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Razer/RazerAppEngine/User Data/Apps/Common/FWUpdate")
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: base.path) else { return nil }
        guard let dylib = files.first(where: { $0.hasPrefix("FirmwareUpdaterSDK_") && $0.hasSuffix(".dylib") }) else {
            return nil
        }
        return base.appendingPathComponent(dylib).path
    }

    /// Maps known accessory PIDs in `requiredConnectedDevices` to readable names.
    public static func accessoryName(for pid: Int) -> String {
        switch pid {
        case 207: return "Razer HyperPolling 8K 接收器 / Mouse Dock Pro (0x00CF)"
        default: return String(format: "配件 PID 0x%04X", pid)
        }
    }

    /// Concise, first-hand-verified technical explanation of why macOS in-app flashing is unavailable.
    public static func macOSFlashNote(for manifestPID: Int, track: FirmwareUpdateTrack) -> String {
        if track == .macOSSDK {
            return "雷蛇已开放 macOS FWSDK 通道，可通过官方 Synapse macOS 升级"
        }
        switch manifestPID {
        case HuntsmanV3ProDriver.productID:
            return "双芯片（RY7203 加密固件 + NXP LPC5528），纯用户态 HID 刷写，已实测支持在 Mac 的 VMware Fusion + Win11 ARM64 下直通升级"
        case SeirenV3MiniDriver.productID:
            return "依赖 C-Media 闭源 x86/x64 内核驱动（CMVC64.sys / FPGATEST.sys），仅支持 x86/x64 Windows（Win11 ARM64 无法加载）"
        case BasiliskV3ProDriver.wiredPID:
            return "鼠标与无线接收器需同步进入 Bootloader 刷写，仅提供 Windows 独立更新器"
        case MakoProtocol.productID:
            return "Actions 音频 DSP，雷蛇官方暂未发布固件更新包"
        case FireflyV2ProDriver.productID:
            return "雷蛇官方暂未发布固件更新包"
        default:
            return "雷蛇官方未开放此设备的 macOS 固件刷写通道"
        }
    }

    // MARK: - Live Cloud Check

    private struct ManifestPayload: Decodable {
        let latestFirmwareInfo: LatestFirmwareInfo?
    }

    private struct LatestFirmwareInfo: Decodable {
        let version: String?
        let url: String?
        let guide: String?
        let releaseDate: Double?
        let size: Int64?
        let requiredConnectedDevices: [Int]?
    }

    public func checkAll(
        targets: [DeviceFirmwareTarget],
        connectedPIDs: Set<Int>
    ) async -> [Int: DeviceFirmwareStatus] {
        await withTaskGroup(of: (Int, DeviceFirmwareStatus).self) { group in
            for target in targets {
                group.addTask {
                    let status = await self.checkDevice(target, connectedPIDs: connectedPIDs)
                    return (target.manifestPID, status)
                }
            }
            var results: [Int: DeviceFirmwareStatus] = [:]
            for await (pid, status) in group {
                results[pid] = status
            }
            return results
        }
    }

    public func checkDevice(
        _ target: DeviceFirmwareTarget,
        connectedPIDs: Set<Int>
    ) async -> DeviceFirmwareStatus {
        let manifestURL = URL(string: "https://apps.razer.com/synapse/products/\(target.manifestPID)/mw/manifest.json")!
        let macSDKURL = URL(string: "https://fwsdk.razersynapse.com/MacOS/\(target.manifestPID)/deviceConfig.json")!
        let winSDKURL = URL(string: "https://fwsdk.razersynapse.com/Windows/\(target.manifestPID)/deviceConfig.json")!

        async let manifestResult = fetchManifest(from: manifestURL)
        async let macSDKAvailable = checkHeadOK(macSDKURL)
        async let winSDKAvailable = checkHeadOK(winSDKURL)

        let (manifestRes, hasMacSDK, hasWinSDK) = await (manifestResult, macSDKAvailable, winSDKAvailable)

        switch manifestRes {
        case .failure(let error):
            return DeviceFirmwareStatus(
                manifestPID: target.manifestPID,
                activePID: target.activePID,
                deviceName: target.deviceName,
                currentVersion: target.currentVersion,
                latestVersion: nil,
                guideURL: nil,
                releaseDate: nil,
                packageSizeBytes: nil,
                requiredConnectedPIDs: [],
                track: .nonePublished,
                state: .failed(error.localizedDescription),
                macOSFlashNote: Self.macOSFlashNote(for: target.manifestPID, track: .nonePublished)
            )
        case .success(let info):
            return Self.evaluateStatus(
                target: target,
                latestVersion: info?.version,
                guideURLString: info?.guide ?? info?.url,
                releaseDateMs: info?.releaseDate,
                sizeBytes: info?.size,
                requiredConnectedPIDs: info?.requiredConnectedDevices ?? [],
                hasMacSDK: hasMacSDK,
                hasWinSDK: hasWinSDK,
                connectedPIDs: connectedPIDs
            )
        }
    }

    /// Pure deterministic evaluator (covered by unit tests).
    public static func evaluateStatus(
        target: DeviceFirmwareTarget,
        latestVersion: String?,
        guideURLString: String?,
        releaseDateMs: Double?,
        sizeBytes: Int64?,
        requiredConnectedPIDs: [Int],
        hasMacSDK: Bool,
        hasWinSDK: Bool,
        connectedPIDs: Set<Int>
    ) -> DeviceFirmwareStatus {
        let track: FirmwareUpdateTrack
        if hasMacSDK {
            track = .macOSSDK
        } else if hasWinSDK {
            track = .windowsSDKAndCFU
        } else if latestVersion != nil {
            track = .windowsCFUOnly
        } else {
            track = .nonePublished
        }

        let normalizedLatest = latestVersion.map { normalizedVersion($0) }
        let guideURL = guideURLString.flatMap { URL(string: $0) }
        let releaseDate = releaseDateMs.map { Date(timeIntervalSince1970: $0 / 1000.0) }
        let note = macOSFlashNote(for: target.manifestPID, track: track)

        guard let latest = normalizedLatest else {
            return DeviceFirmwareStatus(
                manifestPID: target.manifestPID,
                activePID: target.activePID,
                deviceName: target.deviceName,
                currentVersion: target.currentVersion,
                latestVersion: nil,
                guideURL: guideURL,
                releaseDate: releaseDate,
                packageSizeBytes: sizeBytes,
                requiredConnectedPIDs: requiredConnectedPIDs,
                track: track,
                state: .noPublicUpdate,
                macOSFlashNote: note
            )
        }

        let state: FirmwareCheckState
        if !requiredConnectedPIDs.isEmpty && !requiredConnectedPIDs.allSatisfy({ connectedPIDs.contains($0) }) {
            state = .accessoryRequired(requiredPIDs: requiredConnectedPIDs)
        } else if isNewerVersion(latest, than: target.currentVersion) {
            state = .updateAvailable
        } else {
            state = .upToDate
        }

        return DeviceFirmwareStatus(
            manifestPID: target.manifestPID,
            activePID: target.activePID,
            deviceName: target.deviceName,
            currentVersion: target.currentVersion,
            latestVersion: latest,
            guideURL: guideURL,
            releaseDate: releaseDate,
            packageSizeBytes: sizeBytes,
            requiredConnectedPIDs: requiredConnectedPIDs,
            track: track,
            state: state,
            macOSFlashNote: note
        )
    }

    private func fetchManifest(from url: URL) async -> Result<LatestFirmwareInfo?, Error> {
        do {
            var req = URLRequest(url: url)
            req.httpMethod = "GET"
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                return .failure(NSError(domain: "FirmwareUpdateService", code: code, userInfo: [NSLocalizedDescriptionKey: "HTTP \(code)"]))
            }
            let decoded = try JSONDecoder().decode(ManifestPayload.self, from: data)
            return .success(decoded.latestFirmwareInfo)
        } catch {
            return .failure(error)
        }
    }

    private func checkHeadOK(_ url: URL) async -> Bool {
        var req = URLRequest(url: url)
        req.httpMethod = "HEAD"
        guard let (_, response) = try? await session.data(for: req),
              let http = response as? HTTPURLResponse else {
            return false
        }
        return http.statusCode == 200
    }
}
