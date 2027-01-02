import Foundation
import AppKit
import SwiftUI
import Observation
import ServiceManagement
import MakoCore

enum MakoNavTab: String, CaseIterable, Identifiable {
    case chromaSync = "Chroma 同步"
    case makoSpeaker = "Mako X"
    case huntsmanKeyboard = "Huntsman V3 Pro"
    case basiliskMouse = "Basilisk V3 Pro"
    case fireflyMouseMat = "Firefly V2 Pro"
    case seirenMic = "Seiren V3 Mini"
    case deviceHub = "设备与插件"
    case inspector = "HID 调试台"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .chromaSync: return "sparkles.rectangle.stack.fill"
        case .makoSpeaker: return "hifispeaker.2.fill"
        case .huntsmanKeyboard: return "keyboard.fill"
        case .basiliskMouse: return "computermouse.fill"
        case .fireflyMouseMat: return "rectangle.inset.filled"
        case .seirenMic: return "mic.fill"
        case .deviceHub: return "puzzlepiece.extension.fill"
        case .inspector: return "terminal"
        }
    }
}

enum MakoSpeakerSubTab: String, CaseIterable, Identifiable {
    case overview = "总控与场景"
    case chroma = "10 区灯效"
    case equalizer = "10 段均衡器"
    case power = "电源与防休眠"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.67percent"
        case .chroma: return "light.strip.2.fill"
        case .equalizer: return "slider.vertical.3"
        case .power: return "bolt.shield.fill"
        }
    }
}

enum UnifiedChromaEffect: String, CaseIterable, Identifiable {
    case off = "off"
    case `static` = "static"
    case breathing = "breathing"
    case spectrum = "spectrum"
    case wave = "wave"
    case razerPulse = "razer_pulse"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .off: return "全桌面熄灯"
        case .static: return "统一静态纯色"
        case .breathing: return "全设备呼吸"
        case .spectrum: return "全桌面光谱循环"
        case .wave: return "赛博波浪流光"
        case .razerPulse: return "雷蛇酸绿脉冲"
        }
    }

    var icon: String {
        switch self {
        case .off: return "lightbulb.slash.fill"
        case .static: return "circle.fill"
        case .breathing: return "aqi.medium"
        case .spectrum: return "rainbow"
        case .wave: return "water.waves"
        case .razerPulse: return "bolt.heart.fill"
        }
    }
}

struct FullDeskTheme: Identifiable {
    let id: String
    let name: String
    let subtitle: String
    let primary: MakoRGB
    let secondary: MakoRGB
    let makoZones: [MakoRGB]
    let hardwareEffect: UnifiedChromaEffect
    let brightness: UInt8

    static let presets: [FullDeskTheme] = [
        FullDeskTheme(
            id: "razer_acid",
            name: "Razer Acid 毒液绿",
            subtitle: "标志性雷蛇酸绿呼吸脉冲",
            primary: .razerGreen,
            secondary: MakoRGB(hex: 0x00FF88),
            makoZones: [0x14D623, 0x1AD228, 0x20CE2D, 0x26CA32, 0x2CC637, 0x32C23C, 0x38BE41, 0x3EBA46, 0x44D62C, 0x44D62C].map(MakoRGB.init(hex:)),
            hardwareEffect: .razerPulse,
            brightness: 220
        ),
        FullDeskTheme(
            id: "cyberpunk",
            name: "Cyberpunk 2077",
            subtitle: "赛博霓虹粉青渐变波浪",
            primary: .magenta,
            secondary: .cyberCyan,
            makoZones: [0xFF007F, 0xFF00AA, 0xC800FF, 0x7A00FF, 0x2B59FF, 0x00A2FF, 0x00E5FF, 0x00FFC8, 0x20FF88, 0x44D62C].map(MakoRGB.init(hex:)),
            hardwareEffect: .wave,
            brightness: 230
        ),
        FullDeskTheme(
            id: "arctic_ice",
            name: "Arctic Ice 极地冰蓝",
            subtitle: "冷静高对比电光蓝",
            primary: .cyberCyan,
            secondary: .electricBlue,
            makoZones: [0x0033FF, 0x0066FF, 0x0099FF, 0x00CCFF, 0x00FFEE, 0x00FFEE, 0x00CCFF, 0x0099FF, 0x0066FF, 0x0033FF].map(MakoRGB.init(hex:)),
            hardwareEffect: .breathing,
            brightness: 190
        ),
        FullDeskTheme(
            id: "solar_flare",
            name: "Solar Flare 熔岩烈焰",
            subtitle: "炙热橙红电竞氛围",
            primary: .fireOrange,
            secondary: MakoRGB(hex: 0xFFB300),
            makoZones: [0xFF1E00, 0xFF3C00, 0xFF5E00, 0xFF8800, 0xFFB300, 0xFFB300, 0xFF8800, 0xFF5E00, 0xFF3C00, 0xFF1E00].map(MakoRGB.init(hex:)),
            hardwareEffect: .breathing,
            brightness: 215
        ),
        FullDeskTheme(
            id: "spectrum_full",
            name: "Chroma 全光谱",
            subtitle: "全桌面同步彩虹循环",
            primary: .razerGreen,
            secondary: .cyberCyan,
            makoZones: Array(repeating: .razerGreen, count: 10),
            hardwareEffect: .spectrum,
            brightness: 204
        ),
        FullDeskTheme(
            id: "stealth_off",
            name: "Stealth 暗夜熄灯",
            subtitle: "全桌面一键零光害专注",
            primary: .off,
            secondary: .off,
            makoZones: Array(repeating: .off, count: 10),
            hardwareEffect: .off,
            brightness: 0
        )
    ]
}

struct MakoSmartScene: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let accent: Color
    let autoSleep: Bool
    let eqPreset: MakoEQPreset
    let customBands: [Int]?
    let chromaMode: MakoHardwareChromaMode
    let softwareEffect: MakoSoftwareChromaEffect
    let primaryColor: MakoRGB
    let brightness: UInt8
}

@Observable
@MainActor
final class MakoViewModel {
    var selectedTab: MakoNavTab = .chromaSync {
        didSet { updatePreviewTickerState() }
    }
    var makoSpeakerSubTab: MakoSpeakerSubTab = .overview
    var isMainWindowVisible: Bool = false {
        didSet { updatePreviewTickerState() }
    }
    var isMenuBarPopoverOpen: Bool = false
    var autoSyncOnLaunchAndWake: Bool = true {
        didSet {
            if !isRestoringPersistedState {
                persistLightingState()
            }
        }
    }
    var isBusy: Bool = false
    var statusBanner: String?
    var lastError: String?

    // Pluggable Multi-Device Discovery
    var discoveredDevices: [DiscoveredRazerDevice] = []
    var inspectorTargetPID: Int = MakoProtocol.productID

    // Unified Chroma Sync & Spatial Desk Topology State
    var syncIncludeMako: Bool = true
    var syncIncludeHuntsman: Bool = true
    var syncIncludeBasilisk: Bool = true
    var syncIncludeFirefly: Bool = true
    var syncMasterBrightness: UInt8 = 204
    var syncEffect: UnifiedChromaEffect = .spectrum
    var syncPrimaryColor: MakoRGB = .razerGreen
    var syncSecondaryColor: MakoRGB = .cyberCyan
    var syncBreathingRandom: Bool = false
    var deskLayout: DeskSpatialLayout = DeskSpatialLayout()
    @ObservationIgnored private var activeSpatialThemeID: String?
    @ObservationIgnored private var activeFullDeskThemeID: String?
    @ObservationIgnored private var activeSmartSceneID: String?
    @ObservationIgnored private var lightingAuthority: PersistedLightingAuthority = .unifiedEffect
    @ObservationIgnored private var hasLoadedPersistedLighting: Bool = false
    @ObservationIgnored private var isRestoringPersistedState: Bool = false
    @ObservationIgnored private var lastNonZeroMasterBrightness: UInt8 = 204
    @ObservationIgnored private static let deskLayoutStorageKey = "makodeck.deskSpatialLayout.v1"

    // Device 1: Razer Mako X (Speaker)
    var snapshot: MakoDeviceSnapshot = .init()
    var macOutputs: [MacAudioOutputDevice] = []
    var macVolume: Double = 0.5
    var macMuted: Bool = false
    var softwareEffect: MakoSoftwareChromaEffect = .none
    var previewZones: [MakoRGB] = Array(repeating: .razerGreen, count: 10)
    var selectedZoneIndex: Int = 0
    var lastNonZeroBrightness: UInt8 = 178
    var keepAliveEnabled: Bool = false

    // Device 2: Razer Seiren V3 Mini (Microphone)
    var seiren: SeirenV3MiniSnapshot = .init()
    var macInputs: [MacAudioInputDevice] = []
    var isMicMonitoring: Bool = false
    var micLevelNormalized: Double = 0
    var micPeakDB: Double = -60

    // Device 3: Razer Basilisk V3 Pro 35K (Mouse)
    var basilisk: BasiliskV3ProSnapshot = .init()

    // Device 4: Razer Huntsman V3 Pro Tenkeyless 8KHz (Keyboard)
    var huntsman: HuntsmanV3ProSnapshot = .init()
    var huntsmanKeyLayer: HuntsmanKeyLayer = .normal
    var huntsmanKeyMap: [UInt8: HuntsmanKeyAction] = [:]
    var huntsmanSelectedKeyId: UInt8 = 204 // Digital Dial Up by default
    var huntsmanSelectedAnalogTuning: HuntsmanAnalogKeyTuning?
    var huntsmanKeymapLoading: Bool = false

    // Device 5: Razer Firefly V2 Pro (Illuminated Mouse Mat)
    var firefly: FireflyV2ProSnapshot = .init()
    var fireflySelectedLEDIndex: Int = 0
    var fireflySoftwareEffect: MakoSoftwareChromaEffect = .none
    var fireflyPreviewLEDs: [MakoRGB] = Array(repeating: .razerGreen, count: FireflyV2ProDriver.ledCount)
    @ObservationIgnored private var fireflyLastNonZeroBrightness: UInt8 = 204

    // System & Inspector
    var launchAtLogin: Bool = false
    var packetLogs: [MakoPacketLogEntry] = []

    // Cloud Firmware Update Center (Read-Only Official Manifest Check)
    var firmwareStatuses: [Int: DeviceFirmwareStatus] = [:]
    var isCheckingFirmware: Bool = false
    var lastFirmwareCheckAt: Date?
    var localMacOSFWSDKPath: String? = FirmwareUpdateService.detectLocalMacOSFWSDKPath()

    var availableFirmwareUpdateCount: Int {
        firmwareStatuses.values.filter { $0.state.hasActionableUpdate }.count
    }

    var orderedFirmwareStatuses: [DeviceFirmwareStatus] {
        let order = [
            HuntsmanV3ProDriver.productID,
            SeirenV3MiniDriver.productID,
            BasiliskV3ProDriver.wiredPID,
            MakoProtocol.productID,
            FireflyV2ProDriver.productID
        ]
        return order.compactMap { firmwareStatuses[$0] }
    }

    func firmwareStatus(for manifestPID: Int) -> DeviceFirmwareStatus? {
        firmwareStatuses[manifestPID]
    }

    @ObservationIgnored let client = MakoHIDClient()
    @ObservationIgnored let razerBus = RazerHIDBus()
    @ObservationIgnored let usb90 = RazerUSB90Client()
    @ObservationIgnored private let firmwareService = FirmwareUpdateService()
    @ObservationIgnored private lazy var seirenDriver = SeirenV3MiniDriver(bus: razerBus)
    @ObservationIgnored private lazy var basiliskDriver = BasiliskV3ProDriver(usb: usb90)
    @ObservationIgnored private lazy var huntsmanDriver = HuntsmanV3ProDriver(usb: usb90)
    @ObservationIgnored private lazy var fireflyDriver = FireflyV2ProDriver(usb: usb90)
    @ObservationIgnored private let keepAliveEngine = KeepAliveEngine()
    @ObservationIgnored private let micMonitor = MicLevelMonitor()
    @ObservationIgnored private var animationTask: Task<Void, Never>?
    @ObservationIgnored private var fireflyAnimationTask: Task<Void, Never>?
    @ObservationIgnored private var spatialFlowTask: Task<Void, Never>?
    @ObservationIgnored private var unifiedSyncTask: Task<Void, Never>?
    @ObservationIgnored private var seirenPollTask: Task<Void, Never>?
    @ObservationIgnored private var basiliskBatteryPollTask: Task<Void, Never>?
    @ObservationIgnored private var makoAttachTask: Task<Void, Never>?
    @ObservationIgnored private var autoResyncTask: Task<Void, Never>?
    @ObservationIgnored private var workspaceObservers: [NSObjectProtocol] = []
    @ObservationIgnored private var previousConnectedPIDs: Set<Int> = []
    @ObservationIgnored private var hasCompletedInitialAttach: Bool = false
    @ObservationIgnored private var hasCompletedInitialRefresh: Bool = false
    @ObservationIgnored private var isSystemSleepingOrScreenOff: Bool = false
    @ObservationIgnored private var wasBasiliskWirelessAsleep: Bool = false
    @ObservationIgnored private var throttledTasks: [String: Task<Void, Never>] = [:]

    static let smartScenes: [MakoSmartScene] = [
        MakoSmartScene(
            id: "gaming",
            title: "电竞满血",
            subtitle: "Game EQ · 8KHz 键盘 · 酸绿全桌面",
            icon: "gamecontroller.fill",
            accent: UI.ColorToken.primary,
            autoSleep: false,
            eqPreset: .game,
            customBands: nil,
            chromaMode: .customFrame,
            softwareEffect: .razerPulse,
            primaryColor: .razerGreen,
            brightness: 230
        ),
        MakoSmartScene(
            id: "hifi",
            title: "Hi-Fi 音乐",
            subtitle: "Music EQ · 极光流彩 · 80% 亮度",
            icon: "music.note",
            accent: UI.ColorToken.info,
            autoSleep: false,
            eqPreset: .music,
            customBands: nil,
            chromaMode: .customFrame,
            softwareEffect: .auroraFlow,
            primaryColor: .cyanNeon,
            brightness: 204
        ),
        MakoSmartScene(
            id: "cinema",
            title: "影院沉浸",
            subtitle: "Movie EQ · 低亮氛围蓝 · 防休眠",
            icon: "film.fill",
            accent: Color(red: 0.45, green: 0.55, blue: 1.0),
            autoSleep: false,
            eqPreset: .movie,
            customBands: nil,
            chromaMode: .static,
            softwareEffect: .none,
            primaryColor: MakoRGB(r: 0x1E, g: 0x48, b: 0xFF),
            brightness: 90
        ),
        MakoSmartScene(
            id: "night",
            title: "深夜专注",
            subtitle: "人声防扰民 EQ · 全桌面熄灯",
            icon: "moon.stars.fill",
            accent: Color(red: 0.78, green: 0.58, blue: 1.0),
            autoSleep: false,
            eqPreset: .custom,
            customBands: [-5, -4, -2, 0, 3, 4, 3, 2, 0, -2],
            chromaMode: .off,
            softwareEffect: .none,
            primaryColor: .off,
            brightness: 0
        )
    ]

    var connectedRGBCount: Int {
        (snapshot.isConnected ? 1 : 0)
            + (huntsman.isConnected ? 1 : 0)
            + (basilisk.isConnected ? 1 : 0)
            + (firefly.isConnected ? 1 : 0)
    }

    init() {
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
        if let saved = UserDefaults.standard.data(forKey: Self.deskLayoutStorageKey),
           let decoded = try? JSONDecoder().decode(DeskSpatialLayout.self, from: saved) {
            deskLayout = decoded
        }
        loadPersistedLightingState()
        if let rawTab = ProcessInfo.processInfo.environment["MAKODECK_TAB"] {
            switch rawTab {
            case "chromaSync": selectedTab = .chromaSync
            case "makoSpeaker": selectedTab = .makoSpeaker
            case "huntsmanKeyboard": selectedTab = .huntsmanKeyboard
            case "basiliskMouse": selectedTab = .basiliskMouse
            case "fireflyMouseMat": selectedTab = .fireflyMouseMat
            case "seirenMic": selectedTab = .seirenMic
            case "deviceHub": selectedTab = .deviceHub
            case "inspector": selectedTab = .inspector
            default: break
            }
        }
        if let rawSub = ProcessInfo.processInfo.environment["MAKODECK_MAKO_SUBTAB"] {
            switch rawSub {
            case "overview": makoSpeakerSubTab = .overview
            case "chroma": makoSpeakerSubTab = .chroma
            case "equalizer": makoSpeakerSubTab = .equalizer
            case "power": makoSpeakerSubTab = .power
            default: break
            }
        }
        setupCallbacks()
        setupWorkspaceLifecycleObservers()
        client.startMonitoring()
        razerBus.startMonitoring()
        refreshMacAudio()
        updatePreviewTickerState()
        startSeirenHardwareSync()
        startBasiliskWirelessBatterySync()
        Task { await bootRefreshAndAutoSync() }
    }

    deinit {
        unifiedSyncTask?.cancel()
        spatialFlowTask?.cancel()
        animationTask?.cancel()
        fireflyAnimationTask?.cancel()
        seirenPollTask?.cancel()
        basiliskBatteryPollTask?.cancel()
        makoAttachTask?.cancel()
        autoResyncTask?.cancel()
        for obs in workspaceObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
        }
        keepAliveEngine.stop()
        micMonitor.stop()
        client.stopMonitoring()
        razerBus.stopMonitoring()
    }

    private func setupCallbacks() {
        client.onConnectionChanged = { [weak self] connected in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let wasInitial = !self.hasCompletedInitialAttach
                self.hasCompletedInitialAttach = true
                self.snapshot.isConnected = connected
                self.refreshMacAudio()

                self.makoAttachTask?.cancel()
                if connected {
                    // During initial app boot, bootRefreshAndAutoSync() performs one serialized read cleanly.
                    guard !wasInitial else { return }
                    self.makoAttachTask = Task { @MainActor [weak self] in
                        // Yield Full-Speed USB EP0 for 1.2s on hot-plug so macOS coreaudiod/usbaudiod finishes UAC setup first.
                        try? await Task.sleep(nanoseconds: 1_200_000_000)
                        guard !Task.isCancelled, let self, self.client.isConnected else { return }
                        await self.refreshMako()
                        self.flashStatus("已连接 Razer Mako X")
                        if self.autoSyncOnLaunchAndWake {
                            self.scheduleAutoResync(reason: "Mako X 重连同步", delayMs: 250)
                        }
                    }
                } else {
                    self.pauseActiveMakoStreamOnDisconnect()
                    if !wasInitial {
                        self.flashStatus("Razer Mako X USB 已断开")
                    }
                }
            }
        }

        let logHandler: @Sendable (MakoPacketLogEntry) -> Void = { [weak self] entry in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.packetLogs.insert(entry, at: 0)
                if self.packetLogs.count > 60 {
                    self.packetLogs.removeLast(self.packetLogs.count - 60)
                }
            }
        }
        client.onPacketLogged = logHandler
        razerBus.onPacketLogged = logHandler
        usb90.onPacketLogged = logHandler

        razerBus.onDevicesChanged = { [weak self] devices in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let currentPIDs = Set(devices.map(\.productID))
                let newlyAdded = currentPIDs.subtracting(self.previousConnectedPIDs)
                let removed = self.previousConnectedPIDs.subtracting(currentPIDs)
                self.previousConnectedPIDs = currentPIDs
                self.discoveredDevices = devices

                // Initial discovery is hydrated once by bootRefreshAndAutoSync().
                guard self.hasCompletedInitialRefresh else { return }

                if newlyAdded.contains(SeirenV3MiniDriver.productID) || removed.contains(SeirenV3MiniDriver.productID) {
                    await self.refreshSeiren()
                }
                if !newlyAdded.isDisjoint(with: [BasiliskV3ProDriver.wiredPID, BasiliskV3ProDriver.donglePID])
                    || !removed.isDisjoint(with: [BasiliskV3ProDriver.wiredPID, BasiliskV3ProDriver.donglePID]) {
                    await self.refreshBasilisk()
                }
                if newlyAdded.contains(HuntsmanV3ProDriver.productID) || removed.contains(HuntsmanV3ProDriver.productID) {
                    await self.refreshHuntsman()
                }
                if newlyAdded.contains(FireflyV2ProDriver.productID) || removed.contains(FireflyV2ProDriver.productID) {
                    await self.refreshFirefly()
                }

                let rgbPIDs: Set<Int> = [
                    HuntsmanV3ProDriver.productID,
                    BasiliskV3ProDriver.wiredPID,
                    BasiliskV3ProDriver.donglePID,
                    FireflyV2ProDriver.productID
                ]
                if self.autoSyncOnLaunchAndWake && !newlyAdded.isDisjoint(with: rgbPIDs) {
                    self.scheduleAutoResync(reason: "外设重连自动同步", delayMs: 650)
                }
            }
        }

        micMonitor.onLevelUpdate = { [weak self] rms, peakDB in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.micLevelNormalized = Double(rms)
                self.micPeakDB = Double(peakDB)
            }
        }
    }

    // MARK: - Persistence, System Sleep/Wake & Auto-Sync Lifecycle

    private func setupWorkspaceLifecycleObservers() {
        let nc = NSWorkspace.shared.notificationCenter
        let sleepNames: [Notification.Name] = [
            NSWorkspace.willSleepNotification,
            NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification
        ]
        let wakeNames: [Notification.Name] = [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification
        ]

        for name in sleepNames {
            let token = nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleSystemSleepOrScreenOff()
                }
            }
            workspaceObservers.append(token)
        }
        for name in wakeNames {
            let token = nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.handleSystemWakeOrScreenOn()
                }
            }
            workspaceObservers.append(token)
        }
    }

    private func handleSystemSleepOrScreenOff() {
        guard !isSystemSleepingOrScreenOff else { return }
        isSystemSleepingOrScreenOff = true
        autoResyncTask?.cancel()
        autoResyncTask = nil
        pauseActiveSoftwareStreamsForSleep()
    }

    private func handleSystemWakeOrScreenOn() {
        let wasAsleep = isSystemSleepingOrScreenOff
        isSystemSleepingOrScreenOff = false
        guard wasAsleep, hasCompletedInitialRefresh else { return }
        scheduleAutoResync(reason: "唤醒自动同步", delayMs: 1600, refreshHardwareFirst: true)
    }

    private func pauseActiveSoftwareStreamsForSleep() {
        spatialFlowTask?.cancel()
        spatialFlowTask = nil
        animationTask?.cancel()
        animationTask = nil
        fireflyAnimationTask?.cancel()
        fireflyAnimationTask = nil
    }

    private func pauseActiveMakoStreamOnDisconnect() {
        animationTask?.cancel()
        animationTask = nil
        if spatialFlowTask != nil {
            spatialFlowTask?.cancel()
            spatialFlowTask = nil
            if syncIncludeFirefly && fireflyOnlineForSync() && (syncEffect == .wave || syncEffect == .razerPulse) {
                startSpatialFlow(
                    isPulse: syncEffect == .razerPulse,
                    primary: syncEffect == .razerPulse ? .razerGreen : syncPrimaryColor,
                    driveMako: false,
                    driveFirefly: true
                )
            }
        }
    }

    private func bootRefreshAndAutoSync() async {
        // Yield briefly on cold launch so macOS LoginItem / USB Audio initialization settles first.
        try? await Task.sleep(nanoseconds: 450_000_000)
        await refreshAll()
        previousConnectedPIDs = Set(discoveredDevices.map(\.productID))
        hasCompletedInitialRefresh = true

        if !hasLoadedPersistedLighting {
            seedPersistedStateFromHardware()
        }

        if autoSyncOnLaunchAndWake && !isSystemSleepingOrScreenOff {
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !isSystemSleepingOrScreenOff else { return }
            reapplyPersistedLighting(silent: true, reason: "启动自动同步")
        }
    }

    private func loadPersistedLightingState() {
        guard let data = UserDefaults.standard.data(forKey: PersistedLightingState.storageKey),
              let state = PersistedLightingState.decodeJSON(data) else {
            hasLoadedPersistedLighting = false
            return
        }
        isRestoringPersistedState = true
        defer { isRestoringPersistedState = false }

        hasLoadedPersistedLighting = true
        autoSyncOnLaunchAndWake = state.autoSyncOnLaunchAndWake
        lightingAuthority = state.authority
        activeFullDeskThemeID = state.activeThemeID
        activeSmartSceneID = state.activeSceneID

        if state.authority == .fullDeskTheme,
           let tid = state.activeThemeID,
           (tid == "arctic_ice" || tid == "solar_flare") {
            activeSpatialThemeID = tid
        } else {
            activeSpatialThemeID = nil
        }

        syncIncludeMako = state.syncIncludeMako
        syncIncludeHuntsman = state.syncIncludeHuntsman
        syncIncludeBasilisk = state.syncIncludeBasilisk
        syncIncludeFirefly = state.syncIncludeFirefly
        syncMasterBrightness = state.syncMasterBrightness
        lastNonZeroMasterBrightness = state.lastNonZeroMasterBrightness > 0 ? state.lastNonZeroMasterBrightness : 204
        syncEffect = UnifiedChromaEffect(rawValue: state.syncEffectRaw) ?? .spectrum
        syncPrimaryColor = state.syncPrimaryColor
        syncSecondaryColor = state.syncSecondaryColor
        syncBreathingRandom = state.syncBreathingRandom

        snapshot.chroma = state.makoChroma
        softwareEffect = state.makoSoftwareEffect
        lastNonZeroBrightness = state.makoLastNonZeroBrightness > 0 ? state.makoLastNonZeroBrightness : 178
        previewZones = state.makoChroma.zones

        firefly.brightness = state.fireflyBrightness
        fireflyLastNonZeroBrightness = state.fireflyLastNonZeroBrightness > 0 ? state.fireflyLastNonZeroBrightness : 204
        firefly.chromaEffect = state.fireflyChromaEffect
        firefly.isCustomFrameActive = state.fireflyIsCustomFrameActive
        fireflySoftwareEffect = state.fireflySoftwareEffect
        firefly.waveDirection = state.fireflyWaveDirection
        firefly.primaryColor = state.fireflyPrimaryColor
        firefly.secondaryColor = state.fireflySecondaryColor
        firefly.breathingRandom = state.fireflyBreathingRandom
        firefly.ledZones = state.fireflyLEDZones
        syncFireflyPreviewFromHardware()
    }

    func persistLightingState() {
        guard !isRestoringPersistedState else { return }
        var state = PersistedLightingState()
        state.autoSyncOnLaunchAndWake = autoSyncOnLaunchAndWake
        state.authority = lightingAuthority
        state.activeThemeID = activeFullDeskThemeID
        state.activeSceneID = activeSmartSceneID

        state.syncIncludeMako = syncIncludeMako
        state.syncIncludeHuntsman = syncIncludeHuntsman
        state.syncIncludeBasilisk = syncIncludeBasilisk
        state.syncIncludeFirefly = syncIncludeFirefly
        state.syncMasterBrightness = syncMasterBrightness
        state.lastNonZeroMasterBrightness = lastNonZeroMasterBrightness
        state.syncEffectRaw = syncEffect.rawValue
        state.syncPrimaryColor = syncPrimaryColor
        state.syncSecondaryColor = syncSecondaryColor
        state.syncBreathingRandom = syncBreathingRandom

        state.makoChroma = snapshot.chroma
        state.makoSoftwareEffect = softwareEffect
        state.makoLastNonZeroBrightness = lastNonZeroBrightness

        state.fireflyBrightness = firefly.brightness
        state.fireflyLastNonZeroBrightness = fireflyLastNonZeroBrightness
        state.fireflyChromaEffect = firefly.chromaEffect
        state.fireflyIsCustomFrameActive = firefly.isCustomFrameActive
        state.fireflySoftwareEffect = fireflySoftwareEffect
        state.fireflyWaveDirection = firefly.waveDirection
        state.fireflyPrimaryColor = firefly.primaryColor
        state.fireflySecondaryColor = firefly.secondaryColor
        state.fireflyBreathingRandom = firefly.breathingRandom
        state.fireflyLEDZones = FireflyV2ProDriver.normalizeLEDs(firefly.ledZones)

        if let data = state.encodeJSON() {
            UserDefaults.standard.set(data, forKey: PersistedLightingState.storageKey)
            hasLoadedPersistedLighting = true
        }
    }

    /// First-run migration seed: when upgrading from an older version without a saved lighting profile,
    /// adopt the currently active onboard keyboard/mouse Chroma mode & brightness so all 4 devices align immediately.
    private func seedPersistedStateFromHardware() {
        if huntsman.isConnected {
            syncMasterBrightness = huntsman.brightness
            if huntsman.brightness > 0 { lastNonZeroMasterBrightness = huntsman.brightness }
            syncPrimaryColor = huntsman.primaryColor
            switch huntsman.chromaEffect {
            case .off: syncEffect = .off
            case .static, .reactive: syncEffect = .static
            case .breathing, .starlight: syncEffect = .breathing
            case .spectrum: syncEffect = .spectrum
            case .wave: syncEffect = .wave
            }
            if let dir = DeskWaveDirection(rawValue: huntsman.waveDirection), deskLayout.waveDirection != dir {
                deskLayout.waveDirection = dir
                persistDeskLayout()
            }
        } else if basilisk.isConnected {
            syncMasterBrightness = basilisk.brightnessUnderglow
            if basilisk.brightnessUnderglow > 0 { lastNonZeroMasterBrightness = basilisk.brightnessUnderglow }
            syncPrimaryColor = basilisk.primaryColor
            switch basilisk.chromaEffect {
            case .off: syncEffect = .off
            case .static, .reactive: syncEffect = .static
            case .breathing, .starlight: syncEffect = .breathing
            case .spectrum: syncEffect = .spectrum
            case .wave: syncEffect = .wave
            }
        }
        lightingAuthority = .unifiedEffect
        persistLightingState()
    }

    func scheduleAutoResync(reason: String, delayMs: UInt64 = 1000, refreshHardwareFirst: Bool = false) {
        guard autoSyncOnLaunchAndWake, !isSystemSleepingOrScreenOff else { return }
        autoResyncTask?.cancel()
        autoResyncTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delayMs * 1_000_000)
            guard !Task.isCancelled, let self, self.autoSyncOnLaunchAndWake, !self.isSystemSleepingOrScreenOff else { return }
            if refreshHardwareFirst {
                self.refreshMacAudio()
                self.discoveredDevices = self.razerBus.currentDevices()
                self.previousConnectedPIDs = Set(self.discoveredDevices.map(\.productID))
                if self.client.isConnected { await self.refreshMako() }
                if self.fireflyDriver.isConnected { await self.refreshFirefly() }
                if self.basiliskDriver.activePID() != nil { await self.refreshBasilisk() }
                if self.huntsmanDriver.isConnected {
                    self.huntsman = await self.huntsmanDriver.readSnapshot()
                }
                guard !Task.isCancelled, !self.isSystemSleepingOrScreenOff else { return }
            }
            self.reapplyPersistedLighting(silent: true, reason: reason)
        }
    }

    func reapplyPersistedLighting(silent: Bool, reason: String) {
        guard !isSystemSleepingOrScreenOff else { return }

        switch lightingAuthority {
        case .fullDeskTheme:
            if let tid = activeFullDeskThemeID,
               let theme = FullDeskTheme.presets.first(where: { $0.id == tid }) {
                let isMultiZoneGradient = (theme.id == "arctic_ice" || theme.id == "solar_flare")
                activeSpatialThemeID = isMultiZoneGradient ? theme.id : nil
                let reversed = (deskLayout.waveDirection == .rightToLeft)
                let makoZones: [MakoRGB]? = isMultiZoneGradient
                    ? deskLayout.makoZoneCoordinates().map { DeskSpatialLayout.sampleGradient(theme.makoZones, at: $0, reversed: reversed) }
                    : nil
                let fireflyZones: [MakoRGB]? = isMultiZoneGradient
                    ? deskLayout.fireflyLEDCoordinates().map { DeskSpatialLayout.sampleGradient(theme.makoZones, at: $0, reversed: reversed) }
                    : nil
                let kbColor: MakoRGB? = isMultiZoneGradient
                    ? DeskSpatialLayout.sampleGradient(theme.makoZones, at: deskLayout.xCenter(for: .huntsman), reversed: reversed)
                    : nil
                let mouseColor: MakoRGB? = isMultiZoneGradient
                    ? DeskSpatialLayout.sampleGradient(theme.makoZones, at: deskLayout.xCenter(for: .fireflyAndMouse), reversed: reversed)
                    : nil
                executeUnifiedSync(
                    effect: theme.hardwareEffect,
                    targetBrightness: syncMasterBrightness,
                    makoCustomZones: makoZones,
                    fireflyCustomZones: fireflyZones,
                    huntsmanColorOverride: kbColor,
                    basiliskColorOverride: mouseColor,
                    statusLabel: silent ? nil : "主题 \(theme.name)"
                )
            } else {
                executeUnifiedSync(
                    effect: syncEffect,
                    targetBrightness: syncEffect == .off ? 0 : syncMasterBrightness,
                    makoCustomZones: nil,
                    fireflyCustomZones: nil,
                    statusLabel: silent ? nil : reason
                )
            }

        case .smartScene:
            executeUnifiedSync(
                effect: syncEffect,
                targetBrightness: syncEffect == .off ? 0 : syncMasterBrightness,
                makoCustomZones: nil,
                fireflyCustomZones: nil,
                statusLabel: silent ? nil : reason
            )

        case .unifiedEffect:
            executeUnifiedSync(
                effect: syncEffect,
                targetBrightness: syncEffect == .off ? 0 : syncMasterBrightness,
                makoCustomZones: nil,
                fireflyCustomZones: nil,
                statusLabel: silent ? nil : reason
            )
        }

        // Also restore standalone per-device custom frames / software effects for devices excluded from unified sync.
        if !syncIncludeMako && makoOnlineForSync() {
            let savedChroma = snapshot.chroma
            let savedSW = softwareEffect
            if savedSW != .none {
                startSoftwareAnimation(savedSW)
            } else if savedChroma.mode == .customFrame {
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    _ = try? await self.client.send(MakoProtocol.setChromaBrightness(savedChroma.brightness))
                    _ = try? await self.client.send(MakoProtocol.setChromaCustomMode())
                    _ = try? await self.client.send(MakoProtocol.setChromaCustomFrame(zones: savedChroma.zones, expectResponse: false), logPacket: false)
                }
            }
        }

        if !syncIncludeFirefly && fireflyOnlineForSync() {
            let savedSW = fireflySoftwareEffect
            let savedZones = firefly.ledZones
            let savedBr = firefly.brightness
            let isCustom = firefly.isCustomFrameActive
            if savedSW != .none {
                startFireflySoftwareAnimation(savedSW)
            } else if isCustom {
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    try? await self.fireflyDriver.setBrightness(savedBr)
                    try? await self.fireflyDriver.applyCustomFrame(savedZones, enterCustomMode: true, expectResponse: false, logPacket: false)
                }
            }
        }
    }

    // MARK: - Refresh All Devices

    func refreshAll() async {
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        refreshMacAudio()
        discoveredDevices = razerBus.currentDevices()

        // Immediately reflect USB presence so all 5 devices show online on frame 1 instead of waiting for sequential reads.
        if client.isConnected { snapshot.isConnected = true }
        if seirenDriver.descriptorPresent(in: discoveredDevices) { seiren.isConnected = true }
        if let pid = basiliskDriver.activePID() {
            basilisk.isConnected = true
            basilisk.activeProductID = pid
            basilisk.isWirelessDongle = (pid == BasiliskV3ProDriver.donglePID)
        }
        if huntsmanDriver.isConnected { huntsman.isConnected = true }
        if fireflyDriver.isConnected { firefly.isConnected = true }

        async let makoTask: Void = refreshMako()
        async let seirenTask: Void = refreshSeiren()
        // USB90 shares one serial queue; prioritize active tab's device first so it hydrates immediately.
        switch selectedTab {
        case .huntsmanKeyboard:
            huntsman = await huntsmanDriver.readSnapshot()
            await refreshFirefly()
            await refreshBasilisk()
        case .basiliskMouse:
            await refreshBasilisk()
            await refreshFirefly()
            huntsman = await huntsmanDriver.readSnapshot()
        default:
            await refreshFirefly()
            await refreshBasilisk()
            huntsman = await huntsmanDriver.readSnapshot()
        }
        _ = await (makoTask, seirenTask)

        // Start cloud firmware check immediately once firmware versions are read (before slower Huntsman keymap read).
        if lastFirmwareCheckAt == nil {
            Task { [weak self] in
                await self?.checkFirmwareUpdates(silent: true)
            }
        }

        if huntsman.isConnected {
            await refreshHuntsmanKeymap()
        }
    }

    func checkFirmwareUpdates(silent: Bool = false) async {
        guard !isCheckingFirmware else { return }
        isCheckingFirmware = true
        defer { isCheckingFirmware = false }

        localMacOSFWSDKPath = FirmwareUpdateService.detectLocalMacOSFWSDKPath()

        var targets: [DeviceFirmwareTarget] = []
        if huntsman.isConnected {
            targets.append(DeviceFirmwareTarget(
                manifestPID: HuntsmanV3ProDriver.productID,
                deviceName: "Razer Huntsman V3 Pro TKL 8KHz",
                currentVersion: huntsman.firmwareVersion
            ))
        }
        if seiren.isConnected {
            targets.append(DeviceFirmwareTarget(
                manifestPID: SeirenV3MiniDriver.productID,
                deviceName: "Razer Seiren V3 Mini",
                currentVersion: seiren.firmwareVersion
            ))
        }
        if basilisk.isConnected {
            targets.append(DeviceFirmwareTarget(
                manifestPID: BasiliskV3ProDriver.wiredPID,
                activePID: basilisk.activeProductID,
                deviceName: basilisk.isWirelessDongle ? "Razer Basilisk V3 Pro 35K (2.4G)" : "Razer Basilisk V3 Pro 35K",
                currentVersion: basilisk.firmwareVersion
            ))
        }
        if snapshot.isConnected {
            targets.append(DeviceFirmwareTarget(
                manifestPID: MakoProtocol.productID,
                deviceName: "Razer Mako X",
                currentVersion: snapshot.firmwareVersion
            ))
        }
        if firefly.isConnected {
            targets.append(DeviceFirmwareTarget(
                manifestPID: FireflyV2ProDriver.productID,
                deviceName: "Razer Firefly V2 Pro",
                currentVersion: firefly.firmwareVersion
            ))
        }

        guard !targets.isEmpty else { return }

        var connectedPIDs = Set(discoveredDevices.map(\.productID))
        if snapshot.isConnected { connectedPIDs.insert(MakoProtocol.productID) }
        if basilisk.isConnected { connectedPIDs.insert(basilisk.activeProductID) }

        let results = await firmwareService.checkAll(targets: targets, connectedPIDs: connectedPIDs)
        firmwareStatuses = results
        lastFirmwareCheckAt = Date()

        if !silent {
            let count = availableFirmwareUpdateCount
            if count > 0 {
                flashStatus("固件检测完成：发现 \(count) 台设备有较新官方固件")
            } else {
                flashStatus("固件检测完成：已连接的设备均无需更新")
            }
        }
    }

    func openFirmwareGuide(for status: DeviceFirmwareStatus) {
        guard let url = status.guideURL else { return }
        NSWorkspace.shared.open(url)
    }

    func refreshMako() async {
        do {
            let preserveSavedCustom = hasLoadedPersistedLighting && (snapshot.chroma.mode == .customFrame || softwareEffect != .none)
            let savedChroma = snapshot.chroma
            var snap = try await client.readFullSnapshot()
            if !snap.isConnected && client.isConnected {
                snap.isConnected = true
            }
            if snap.isConnected {
                snap.chroma.zones = savedChroma.zones
                if preserveSavedCustom {
                    snap.chroma.mode = .customFrame
                }
                snapshot = snap
                if snap.chroma.brightness > 0 { lastNonZeroBrightness = snap.chroma.brightness }
                updatePreviewTickerState()
            } else if !client.isConnected {
                snapshot.isConnected = false
            }
        } catch {
            if client.isConnected {
                snapshot.isConnected = true
            }
        }
    }

    func refreshSeiren() async {
        refreshMacAudio()
        seiren = await seirenDriver.readSnapshot()
    }

    func refreshBasilisk() async {
        basilisk = await basiliskDriver.readSnapshot()
    }

    func refreshHuntsman() async {
        huntsman = await huntsmanDriver.readSnapshot()
        if huntsman.isConnected {
            await refreshHuntsmanKeymap()
        }
    }

    func refreshFirefly() async {
        let existingZones = firefly.ledZones
        let preserveCustom = hasLoadedPersistedLighting && (firefly.isCustomFrameActive || fireflySoftwareEffect != .none)
        var snap = await fireflyDriver.readSnapshot()
        snap.ledZones = existingZones
        if preserveCustom && snap.isConnected {
            snap.isCustomFrameActive = true
        }
        firefly = snap
        if snap.brightness > 0 { fireflyLastNonZeroBrightness = snap.brightness }
        if !snap.isConnected {
            fireflyAnimationTask?.cancel()
            fireflyAnimationTask = nil
        }
        syncFireflyPreviewFromHardware()
    }

    func refreshMacAudio() {
        macOutputs = CoreAudioBridge.listOutputDevices()
        let defOut = CoreAudioBridge.defaultOutputDeviceID()
        if defOut != 0 {
            macVolume = Double(CoreAudioBridge.getVolume(for: defOut))
            macMuted = CoreAudioBridge.isMuted(for: defOut)
        }
        macInputs = CoreAudioBridge.listInputDevices()
    }

    // MARK: - UNIFIED CHROMA SYNC & SPATIAL DESK TOPOLOGY ENGINE

    private func persistDeskLayout() {
        if let data = try? JSONEncoder().encode(deskLayout) {
            UserDefaults.standard.set(data, forKey: Self.deskLayoutStorageKey)
        }
    }

    func applyDeskLayoutPreset(_ preset: DeskLayoutPreset) {
        deskLayout.applyPreset(preset)
        persistDeskLayout()
        resyncAfterLayoutChange(reason: "桌面布局已设为「\(preset.displayName)」")
    }

    func moveDeskSlot(_ slot: DeskSpatialSlot, offset: Int) {
        deskLayout.moveSlot(slot, offset: offset)
        persistDeskLayout()
        resyncAfterLayoutChange(reason: "已更新「\(slot.title)」摆放位置")
    }

    func setDeskWaveDirection(_ direction: DeskWaveDirection) {
        deskLayout.waveDirection = direction
        huntsman.waveDirection = direction.rawValue
        firefly.waveDirection = direction.rawValue
        persistDeskLayout()
        resyncAfterLayoutChange(reason: "全桌面流向：\(direction.displayName)")
    }

    private func resyncAfterLayoutChange(reason: String) {
        persistLightingState()
        reapplyPersistedLighting(silent: false, reason: reason)
        flashStatus(reason)
    }

    func setSyncParticipation(
        mako: Bool? = nil,
        huntsman: Bool? = nil,
        basilisk: Bool? = nil,
        firefly: Bool? = nil
    ) {
        if let mako { syncIncludeMako = mako }
        if let huntsman { syncIncludeHuntsman = huntsman }
        if let basilisk { syncIncludeBasilisk = basilisk }
        if let firefly { syncIncludeFirefly = firefly }
        persistLightingState()
        reapplyPersistedLighting(silent: false, reason: "已更新联动设备")
    }

    func previewColor(for slot: DeskSpatialSlot) -> Color {
        if syncEffect == .off || syncMasterBrightness == 0 {
            return Color.white.opacity(0.14)
        }
        if let themeID = activeSpatialThemeID,
           let theme = FullDeskTheme.presets.first(where: { $0.id == themeID }) {
            let x = deskLayout.xCenter(for: slot)
            return DeskSpatialLayout.sampleGradient(
                theme.makoZones,
                at: x,
                reversed: deskLayout.waveDirection == .rightToLeft
            ).swiftUIColor
        }
        switch syncEffect {
        case .off:
            return Color.white.opacity(0.14)
        case .static:
            return syncPrimaryColor.swiftUIColor
        case .breathing:
            let x = deskLayout.xCenter(for: slot)
            let sec = syncBreathingRandom ? MakoRGB.cyberCyan : syncSecondaryColor
            return DeskSpatialLayout.sampleGradient([syncPrimaryColor, sec], at: x).swiftUIColor
        case .spectrum, .wave:
            let x = deskLayout.xCenter(for: slot)
            return DeskSpatialLayout.sampleSpatialWave(
                isPulse: false,
                primary: syncPrimaryColor,
                x: x,
                time: 0,
                direction: deskLayout.waveDirection
            ).swiftUIColor
        case .razerPulse:
            return UI.ColorToken.primary
        }
    }

    private func makoOnlineForSync() -> Bool {
        if client.isConnected {
            if !snapshot.isConnected { snapshot.isConnected = true }
            return true
        }
        return snapshot.isConnected
    }

    private func huntsmanOnlineForSync() -> Bool {
        if huntsmanDriver.isConnected {
            if !huntsman.isConnected { huntsman.isConnected = true }
            return true
        }
        return huntsman.isConnected
    }

    private func basiliskOnlineForSync() -> Bool {
        if let pid = basiliskDriver.activePID() {
            if !basilisk.isConnected {
                basilisk.isConnected = true
                basilisk.activeProductID = pid
            }
            return true
        }
        return basilisk.isConnected
    }

    private func fireflyOnlineForSync() -> Bool {
        if fireflyDriver.isConnected {
            if !firefly.isConnected { firefly.isConnected = true }
            return true
        }
        return firefly.isConnected
    }

    func setUnifiedBrightness(_ value: UInt8) {
        syncMasterBrightness = value
        if value > 0 { lastNonZeroMasterBrightness = value }
        let makoReady = syncIncludeMako && makoOnlineForSync()
        let huntsmanReady = syncIncludeHuntsman && huntsmanOnlineForSync()
        let basiliskReady = syncIncludeBasilisk && basiliskOnlineForSync()
        let fireflyReady = syncIncludeFirefly && fireflyOnlineForSync()

        if makoReady {
            snapshot.chroma.brightness = value
            if value > 0 { lastNonZeroBrightness = value }
        }
        if huntsmanReady { huntsman.brightness = value }
        if basiliskReady {
            basilisk.brightnessScroll = value
            basilisk.brightnessLogo = value
            basilisk.brightnessUnderglow = value
        }
        if fireflyReady {
            firefly.brightness = value
            if value > 0 { fireflyLastNonZeroBrightness = value }
            syncFireflyPreviewFromHardware()
        }
        updatePreviewTickerState()
        persistLightingState()

        scheduleThrottled(key: "syncBrightness", delayMs: 55) {
            if self.syncIncludeMako && self.makoOnlineForSync() {
                _ = try? await self.client.send(MakoProtocol.setChromaBrightness(value))
            }
            if self.syncIncludeHuntsman && self.huntsmanOnlineForSync() {
                try? await self.huntsmanDriver.setBrightness(value)
            }
            if self.syncIncludeBasilisk && self.basiliskOnlineForSync() {
                try? await self.basiliskDriver.setAllRegionsBrightness(value)
            }
            if self.syncIncludeFirefly && self.fireflyOnlineForSync() {
                try? await self.fireflyDriver.setBrightness(value)
            }
        }
    }

    func toggleAllDeskLights() {
        if syncMasterBrightness > 0 && syncEffect != .off {
            lastNonZeroMasterBrightness = syncMasterBrightness
            syncMasterBrightness = 0
            persistLightingState()
            executeUnifiedSync(
                effect: .off,
                targetBrightness: 0,
                makoCustomZones: nil,
                fireflyCustomZones: nil,
                statusLabel: "全桌面雷蛇灯光已熄灭"
            )
        } else {
            let target = lastNonZeroMasterBrightness > 15 ? lastNonZeroMasterBrightness : 204
            syncMasterBrightness = target
            if syncEffect == .off {
                syncEffect = .spectrum
                lightingAuthority = .unifiedEffect
                activeFullDeskThemeID = nil
                activeSpatialThemeID = nil
            }
            persistLightingState()
            reapplyPersistedLighting(
                silent: false,
                reason: "全桌面灯光已点亮 (\(Int(round(Double(target) / 255.0 * 100)))%)"
            )
        }
    }

    func syncAllNow() {
        reapplyPersistedLighting(silent: false, reason: "全桌面灯光已重新同步")
    }

    func applyUnifiedColorUpdateThrottled() {
        persistLightingState()
        throttledTasks["syncColor"]?.cancel()
        throttledTasks["syncColor"] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 55_000_000)
            guard !Task.isCancelled, let self else { return }
            self.applyUnifiedEffect(self.syncEffect)
        }
    }

    func applyUnifiedEffect(_ effect: UnifiedChromaEffect) {
        lightingAuthority = .unifiedEffect
        activeFullDeskThemeID = nil
        activeSmartSceneID = nil
        activeSpatialThemeID = nil
        syncEffect = effect
        let effectiveBrightness: UInt8
        if effect == .off {
            effectiveBrightness = syncMasterBrightness
        } else if syncMasterBrightness == 0 {
            let restored = lastNonZeroMasterBrightness > 15 ? lastNonZeroMasterBrightness : 204
            syncMasterBrightness = restored
            effectiveBrightness = restored
        } else {
            effectiveBrightness = syncMasterBrightness
        }
        persistLightingState()

        executeUnifiedSync(
            effect: effect,
            targetBrightness: effect == .off ? nil : effectiveBrightness,
            makoCustomZones: nil,
            fireflyCustomZones: nil,
            huntsmanColorOverride: nil,
            basiliskColorOverride: nil,
            statusLabel: effect.displayName
        )
    }

    func applyFullDeskTheme(_ theme: FullDeskTheme) {
        lightingAuthority = .fullDeskTheme
        activeFullDeskThemeID = theme.id
        activeSmartSceneID = nil
        syncPrimaryColor = theme.primary
        syncSecondaryColor = theme.secondary
        syncBreathingRandom = false
        syncMasterBrightness = theme.brightness
        if theme.brightness > 0 { lastNonZeroMasterBrightness = theme.brightness }
        syncEffect = theme.hardwareEffect

        let isMultiZoneGradient = (theme.id == "arctic_ice" || theme.id == "solar_flare")
        activeSpatialThemeID = isMultiZoneGradient ? theme.id : nil
        persistLightingState()

        let reversed = (deskLayout.waveDirection == .rightToLeft)
        let makoZones: [MakoRGB]? = isMultiZoneGradient
            ? deskLayout.makoZoneCoordinates().map { DeskSpatialLayout.sampleGradient(theme.makoZones, at: $0, reversed: reversed) }
            : nil
        let fireflyZones: [MakoRGB]? = isMultiZoneGradient
            ? deskLayout.fireflyLEDCoordinates().map { DeskSpatialLayout.sampleGradient(theme.makoZones, at: $0, reversed: reversed) }
            : nil
        let kbColor: MakoRGB? = isMultiZoneGradient
            ? DeskSpatialLayout.sampleGradient(theme.makoZones, at: deskLayout.xCenter(for: .huntsman), reversed: reversed)
            : nil
        let mouseColor: MakoRGB? = isMultiZoneGradient
            ? DeskSpatialLayout.sampleGradient(theme.makoZones, at: deskLayout.xCenter(for: .fireflyAndMouse), reversed: reversed)
            : nil

        executeUnifiedSync(
            effect: theme.hardwareEffect,
            targetBrightness: theme.brightness,
            makoCustomZones: makoZones,
            fireflyCustomZones: fireflyZones,
            huntsmanColorOverride: kbColor,
            basiliskColorOverride: mouseColor,
            statusLabel: "主题 \(theme.name)"
        )
    }

    private func executeUnifiedSync(
        effect: UnifiedChromaEffect,
        targetBrightness: UInt8?,
        makoCustomZones: [MakoRGB]?,
        fireflyCustomZones: [MakoRGB]?,
        huntsmanColorOverride: MakoRGB? = nil,
        basiliskColorOverride: MakoRGB? = nil,
        statusLabel: String?
    ) {
        unifiedSyncTask?.cancel()
        throttledTasks["syncBrightness"]?.cancel()

        let primary = syncPrimaryColor
        let secondary = syncBreathingRandom ? nil : syncSecondaryColor
        let random = syncBreathingRandom
        let includeMako = syncIncludeMako
        let includeHuntsman = syncIncludeHuntsman
        let includeBasilisk = syncIncludeBasilisk
        let includeFirefly = syncIncludeFirefly
        let layoutSnapshot = deskLayout

        unifiedSyncTask = Task { @MainActor [weak self] in
            guard let self else { return }
            self.lastError = nil

            // 1. Stop any running software/spatial frame loops AND await termination so no stray 0x0F/0x03 collides.
            await self.stopSpatialFlowAndWait()
            if includeMako {
                await self.stopSoftwareAnimationAndWait()
            }
            if includeFirefly {
                await self.stopFireflySoftwareAnimationAndWait()
            }
            guard !Task.isCancelled else { return }

            var syncedNames: [String] = []
            var failedNames: [String] = []

            let makoReady = includeMako && self.makoOnlineForSync()
            let huntsmanReady = includeHuntsman && self.huntsmanOnlineForSync()
            let basiliskReady = includeBasilisk && self.basiliskOnlineForSync()
            let fireflyReady = includeFirefly && self.fireflyOnlineForSync()

            // 2. Update UI state cleanly on @MainActor before dispatching hardware I/O in parallel.
            let p25Fx: Razer25ChromaEffect = {
                switch effect {
                case .off: return .off
                case .static: return .static
                case .breathing: return .breathing
                case .spectrum: return .spectrum
                case .wave: return .wave
                case .razerPulse: return .breathing
                }
            }()
            let p25Primary = (effect == .razerPulse) ? MakoRGB.razerGreen : primary
            let p25Secondary = (effect == .razerPulse) ? nil : secondary
            let p25Random = (effect == .razerPulse) ? false : random
            let kbPrimary = huntsmanColorOverride ?? p25Primary
            let msPrimary = basiliskColorOverride ?? p25Primary
            let waveDirRaw = layoutSnapshot.waveDirection.rawValue

            // Use unified spatial lockstep flow when syncing wave/pulse across addressable devices (Mako X + Firefly V2 Pro).
            let useSpatialFlow = (makoCustomZones == nil && fireflyCustomZones == nil)
                && (effect == .wave || effect == .razerPulse)
                && (makoReady || fireflyReady)

            if makoReady {
                self.snapshot.chroma.primaryColor = primary
                self.snapshot.chroma.secondaryColor = self.syncSecondaryColor
                self.snapshot.chroma.breathingRandom = random
                if let br = targetBrightness {
                    self.snapshot.chroma.brightness = br
                    if br > 0 { self.lastNonZeroBrightness = br }
                }
                if let zones = makoCustomZones {
                    self.snapshot.chroma.zones = zones
                    self.snapshot.chroma.mode = .customFrame
                    self.previewZones = zones
                } else {
                    switch effect {
                    case .off: self.snapshot.chroma.mode = .off
                    case .static: self.snapshot.chroma.mode = .static
                    case .breathing: self.snapshot.chroma.mode = .breathing
                    case .spectrum: self.snapshot.chroma.mode = .spectrum
                    case .wave:
                        self.softwareEffect = .neonWave
                        self.snapshot.chroma.mode = .customFrame
                    case .razerPulse:
                        self.softwareEffect = .razerPulse
                        self.snapshot.chroma.mode = .customFrame
                    }
                }
                self.updatePreviewTickerState()
            }

            if huntsmanReady {
                self.huntsman.primaryColor = kbPrimary
                self.huntsman.chromaEffect = p25Fx
                self.huntsman.waveDirection = waveDirRaw
                if let br = targetBrightness { self.huntsman.brightness = br }
            }
            if basiliskReady {
                self.basilisk.primaryColor = msPrimary
                self.basilisk.chromaEffect = p25Fx
                if let br = targetBrightness {
                    self.basilisk.brightnessScroll = br
                    self.basilisk.brightnessLogo = br
                    self.basilisk.brightnessUnderglow = br
                }
            }
            if fireflyReady {
                self.firefly.primaryColor = p25Primary
                self.firefly.secondaryColor = self.syncSecondaryColor
                self.firefly.breathingRandom = p25Random
                self.firefly.waveDirection = waveDirRaw
                if let br = targetBrightness {
                    self.firefly.brightness = br
                    if br > 0 { self.fireflyLastNonZeroBrightness = br }
                }
                if let zones = fireflyCustomZones {
                    self.firefly.ledZones = zones
                    self.firefly.isCustomFrameActive = true
                    self.fireflyPreviewLEDs = zones
                } else if useSpatialFlow {
                    self.fireflySoftwareEffect = (effect == .wave ? .neonWave : .razerPulse)
                    self.firefly.isCustomFrameActive = true
                } else {
                    self.firefly.isCustomFrameActive = false
                    self.firefly.chromaEffect = p25Fx
                    self.syncFireflyPreviewFromHardware()
                }
            }

            // 3. Dispatch Mako X (IOHIDManager) and Protocol 2.5 (USB EP0) I/O concurrently!
            let makoClient = self.client
            let kbDriver = self.huntsmanDriver
            let msDriver = self.basiliskDriver
            let matDriver = self.fireflyDriver

            async let makoResult: (ok: Bool, error: String?) = {
                guard makoReady else { return (false, nil) }
                do {
                    if let br = targetBrightness {
                        let brResp = try await makoClient.send(MakoProtocol.setChromaBrightness(br))
                        if !brResp.isSuccess {
                            _ = try await makoClient.send(MakoProtocol.setChromaBrightness(br))
                        }
                    }
                    if let zones = makoCustomZones {
                        _ = try await makoClient.send(MakoProtocol.setChromaCustomMode())
                        let resp = try await makoClient.send(MakoProtocol.setChromaCustomFrame(zones: zones, expectResponse: true))
                        guard resp.isSuccess else { return (false, "Mako X (0x\(String(format: "%02X", resp.status)))") }
                    } else if useSpatialFlow {
                        let resp = try await makoClient.send(MakoProtocol.setChromaCustomMode())
                        guard resp.isSuccess else { return (false, "Mako X (0x\(String(format: "%02X", resp.status)))") }
                    } else {
                        let cmd: MakoProtocol.Command
                        switch effect {
                        case .off: cmd = MakoProtocol.setChromaOff()
                        case .static: cmd = MakoProtocol.setChromaStatic(color: primary)
                        case .breathing: cmd = MakoProtocol.setChromaBreathing(primary: primary, secondary: secondary, random: random)
                        case .spectrum: cmd = MakoProtocol.setChromaSpectrum()
                        case .wave, .razerPulse: cmd = MakoProtocol.setChromaCustomMode()
                        }
                        let resp = try await makoClient.send(cmd)
                        guard resp.isSuccess else { return (false, "Mako X (0x\(String(format: "%02X", resp.status)))") }
                    }
                    return (true, nil)
                } catch {
                    return (false, "Mako X (\(error.localizedDescription))")
                }
            }()

            let kbMode = self.huntsman.deviceMode
            async let p25Result: (synced: [String], failed: [String], kbSlot: HuntsmanProfileSlot?) = {
                var ok: [String] = []
                var bad: [String] = []
                var resolvedKBSlot: HuntsmanProfileSlot?

                if huntsmanReady {
                    do {
                        let activeSlot = try await kbDriver.applyChromaEffect(
                            p25Fx,
                            primary: kbPrimary,
                            secondary: p25Secondary,
                            random: p25Random,
                            waveDirection: waveDirRaw,
                            deviceMode: kbMode
                        )
                        resolvedKBSlot = activeSlot
                        if let br = targetBrightness {
                            try await kbDriver.setBrightness(br)
                        }
                        ok.append("键盘")
                    } catch {
                        bad.append("键盘")
                    }
                }

                if basiliskReady {
                    do {
                        if let br = targetBrightness {
                            try await msDriver.setAllRegionsBrightness(br)
                        }
                        try await msDriver.applyChromaEffect(p25Fx, primary: msPrimary, secondary: p25Secondary, random: p25Random)
                        ok.append("鼠标")
                    } catch {
                        bad.append("鼠标")
                    }
                }

                if fireflyReady {
                    do {
                        if let br = targetBrightness {
                            try await matDriver.setBrightness(br)
                        }
                        if let zones = fireflyCustomZones {
                            try await matDriver.applyCustomFrame(zones, enterCustomMode: true, expectResponse: true)
                        } else if useSpatialFlow {
                            try await matDriver.setCustomMode(logPacket: true)
                        } else {
                            try await matDriver.applyChromaEffect(p25Fx, primary: p25Primary, secondary: p25Secondary, random: p25Random, waveDirection: waveDirRaw)
                        }
                        ok.append("鼠标垫")
                    } catch {
                        bad.append("鼠标垫")
                    }
                }
                return (ok, bad, resolvedKBSlot)
            }()

            let (makoOutcome, p25Outcome) = await (makoResult, p25Result)
            guard !Task.isCancelled else { return }

            if let resolvedKBSlot = p25Outcome.kbSlot, self.huntsman.activeProfileSlot != resolvedKBSlot {
                self.huntsman.activeProfileSlot = resolvedKBSlot
            }

            if useSpatialFlow {
                self.startSpatialFlow(
                    isPulse: effect == .razerPulse,
                    primary: p25Primary,
                    driveMako: makoReady && makoOutcome.ok,
                    driveFirefly: fireflyReady && p25Outcome.synced.contains("鼠标垫")
                )
            }

            if makoOutcome.ok { syncedNames.append("音箱") }
            if let err = makoOutcome.error { failedNames.append(err) }
            syncedNames.append(contentsOf: p25Outcome.synced)
            failedNames.append(contentsOf: p25Outcome.failed)

            if !failedNames.isEmpty {
                if statusLabel != nil {
                    self.lastError = "部分设备同步失败：\(failedNames.joined(separator: "、"))"
                }
            } else if syncedNames.isEmpty {
                if statusLabel != nil {
                    self.flashStatus("未勾选在线 RGB 设备")
                }
            } else if let statusLabel {
                self.flashStatus("已同步 \(syncedNames.count) 台设备（\(syncedNames.joined(separator: "/"))）：\(statusLabel)")
            }
        }
    }

    private func startSpatialFlow(isPulse: Bool, primary: MakoRGB, driveMako: Bool, driveFirefly: Bool) {
        spatialFlowTask?.cancel()
        guard driveMako || driveFirefly else { return }
        spatialFlowTask = Task { [weak self] in
            guard let self else { return }
            var t: Double = 0
            var lastMakoSendAt: CFAbsoluteTime = 0
            var lastSentMakoFrame: [MakoRGB] = []
            var lastSentFireflyFrame: [MakoRGB] = []

            while !Task.isCancelled {
                if self.isSystemSleepingOrScreenOff {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    continue
                }

                let layout = self.deskLayout
                let makoCoords = layout.makoZoneCoordinates()
                let fireflyCoords = layout.fireflyLEDCoordinates()
                let makoFrame = makoCoords.map {
                    DeskSpatialLayout.sampleSpatialWave(isPulse: isPulse, primary: primary, x: $0, time: t, direction: layout.waveDirection)
                }
                let fireflyFrame = fireflyCoords.map {
                    DeskSpatialLayout.sampleSpatialWave(isPulse: isPulse, primary: primary, x: $0, time: t, direction: layout.waveDirection)
                }

                if self.isMainWindowVisible {
                    if self.selectedTab == .chromaSync || self.selectedTab == .makoSpeaker {
                        self.previewZones = makoFrame
                    }
                    if self.selectedTab == .fireflyMouseMat {
                        self.fireflyPreviewLEDs = fireflyFrame
                    }
                }

                let now = CFAbsoluteTimeGetCurrent()
                // Throttle Mako X Full-Speed (12 Mbps) USB EP0 updates to <= ~5.5 FPS & skip identical frames
                // so macOS coreaudiod / usbaudiod UAC control transfers never experience EP0 contention.
                let shouldSendMako = driveMako
                    && self.client.isConnected
                    && (now - lastMakoSendAt >= 0.180)
                    && !PersistedLightingState.framesVisuallyEqual(makoFrame, lastSentMakoFrame, tolerance: 2)
                let shouldSendFirefly = driveFirefly
                    && self.fireflyDriver.isConnected
                    && !PersistedLightingState.framesVisuallyEqual(fireflyFrame, lastSentFireflyFrame, tolerance: 1)

                if shouldSendMako {
                    lastMakoSendAt = now
                    lastSentMakoFrame = makoFrame
                }
                if shouldSendFirefly {
                    lastSentFireflyFrame = fireflyFrame
                }

                let mClient = self.client
                let fDriver = self.fireflyDriver
                async let sendMako: Void = {
                    if shouldSendMako {
                        _ = try? await mClient.send(MakoProtocol.setChromaCustomFrame(zones: makoFrame, expectResponse: false), logPacket: false)
                    }
                }()
                async let sendFirefly: Void = {
                    if shouldSendFirefly {
                        try? await fDriver.applyCustomFrame(fireflyFrame, enterCustomMode: false, expectResponse: false, logPacket: false)
                    }
                }()
                _ = await (sendMako, sendFirefly)

                t += 0.095
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
        }
    }

    private func stopSpatialFlowAndWait() async {
        let task = spatialFlowTask
        spatialFlowTask = nil
        task?.cancel()
        if let task {
            _ = await task.value
        }
    }

    // MARK: - Basilisk V3 Pro 35K Mouse Controls

    func setBasiliskDPI(_ dpi: Int) {
        let clamped = max(100, min(35_000, (dpi / 50) * 50))
        basilisk.dpiX = clamped
        basilisk.dpiY = clamped
        let idx = basilisk.activeDPIStage - 1
        if idx >= 0 && idx < basilisk.dpiStages.count {
            basilisk.dpiStages[idx] = clamped
        }
        let stagesCopy = basilisk.dpiStages
        let activeStageCopy = basilisk.activeDPIStage
        scheduleThrottled(key: "basiliskDPI", delayMs: 55, statusOK: "Basilisk DPI 已设为 \(clamped)") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setDPI(x: clamped, y: clamped))
            _ = try? await self.basiliskDriver.execute(BasiliskV3ProDriver.setDPIStages(activeStage: activeStageCopy, stages: stagesCopy))
        }
    }

    func selectBasiliskDPIStage(_ stage: Int) {
        guard stage >= 1 && stage <= basilisk.dpiStages.count else { return }
        basilisk.activeDPIStage = stage
        let dpi = basilisk.dpiStages[stage - 1]
        basilisk.dpiX = dpi
        basilisk.dpiY = dpi
        runHardwareTask(statusOK: "已切换至 DPI 档位 #\(stage) (\(dpi) DPI)") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setDPIStages(activeStage: stage, stages: self.basilisk.dpiStages))
            _ = try? await self.basiliskDriver.execute(BasiliskV3ProDriver.setDPI(x: dpi, y: dpi))
        }
    }

    func setBasiliskPollingRate(_ hz: Int) {
        basilisk.pollingRateHz = hz
        runHardwareTask(statusOK: "鼠标轮询率已设为 \(hz) Hz") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setPollingRate(hz: hz))
        }
    }

    func setBasiliskScrollMode(_ mode: BasiliskScrollMode) {
        basilisk.scrollMode = mode
        runHardwareTask(statusOK: "滚轮模式已切换：\(mode.displayName)") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setScrollMode(mode))
        }
    }

    func setBasiliskSmartReel(_ enabled: Bool) {
        basilisk.smartReelEnabled = enabled
        runHardwareTask(statusOK: enabled ? "Smart-Reel 智能滚轮已开启" : "Smart-Reel 智能滚轮已关闭") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setSmartReel(enabled))
        }
    }

    func setBasiliskScrollAccel(_ enabled: Bool) {
        basilisk.scrollAccelEnabled = enabled
        runHardwareTask(statusOK: enabled ? "滚轮加速已开启" : "滚轮加速已关闭") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setScrollAcceleration(enabled))
        }
    }

    func setBasiliskIdleSleep(minutes: Int) {
        let sec = max(1, min(15, minutes)) * 60
        basilisk.idleSleepSeconds = sec
        runHardwareTask(statusOK: "鼠标无线休眠已设为 \(minutes) 分钟") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setIdleTime(seconds: sec))
        }
    }

    func setBasiliskLowBatteryWarning(percent: Int) {
        basilisk.lowBatteryThresholdPercent = percent
        runHardwareTask(statusOK: "低电量省电阈值已设为 \(percent)%") {
            _ = try await self.basiliskDriver.execute(BasiliskV3ProDriver.setLowBatteryThreshold(percent: percent))
        }
    }

    func setBasiliskRegionBrightness(region: UInt8, value: UInt8) {
        switch region {
        case 0x01: basilisk.brightnessScroll = value
        case 0x04: basilisk.brightnessLogo = value
        case 0x0A: basilisk.brightnessUnderglow = value
        default: break
        }
        scheduleThrottled(key: "basiliskBr_\(region)", delayMs: 55) {
            try await self.basiliskDriver.setRegionBrightness(region: region, brightness: value)
        }
    }

    func setBasiliskChromaEffect(_ effect: Razer25ChromaEffect, color: MakoRGB? = nil) {
        basilisk.chromaEffect = effect
        if let color { basilisk.primaryColor = color }
        runHardwareTask(statusOK: "鼠标灯效已切换：\(effect.displayName)") {
            try await self.basiliskDriver.applyChromaEffect(effect, primary: self.basilisk.primaryColor)
        }
    }

    private func startBasiliskWirelessBatterySync() {
        basiliskBatteryPollTask?.cancel()
        basiliskBatteryPollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 90_000_000_000)
                guard let self, !self.isSystemSleepingOrScreenOff, self.basilisk.isConnected, self.basilisk.isWirelessDongle else { continue }
                if let state = await self.basiliskDriver.readBatteryAndChargingOnly() {
                    if state.isWirelessAsleep {
                        self.wasBasiliskWirelessAsleep = true
                        continue
                    }
                    if state.percent > 0 && state.percent != self.basilisk.batteryPercent {
                        self.basilisk.batteryPercent = state.percent
                    }
                    if state.isCharging != self.basilisk.isCharging {
                        self.basilisk.isCharging = state.isCharging
                    }
                    if self.wasBasiliskWirelessAsleep {
                        self.wasBasiliskWirelessAsleep = false
                        if self.autoSyncOnLaunchAndWake && self.syncIncludeBasilisk {
                            await self.resyncBasiliskAfterWirelessWake()
                        }
                    }
                }
            }
        }
    }

    private func resyncBasiliskAfterWirelessWake() async {
        guard basiliskOnlineForSync() else { return }
        let fx: Razer25ChromaEffect = {
            switch syncEffect {
            case .off: return .off
            case .static: return .static
            case .breathing, .razerPulse: return .breathing
            case .spectrum: return .spectrum
            case .wave: return .wave
            }
        }()
        let br: UInt8 = (syncEffect == .off) ? 0 : syncMasterBrightness
        let primary: MakoRGB = {
            if let tid = activeSpatialThemeID,
               let theme = FullDeskTheme.presets.first(where: { $0.id == tid }) {
                return DeskSpatialLayout.sampleGradient(
                    theme.makoZones,
                    at: deskLayout.xCenter(for: .fireflyAndMouse),
                    reversed: deskLayout.waveDirection == .rightToLeft
                )
            }
            return (syncEffect == .razerPulse) ? .razerGreen : syncPrimaryColor
        }()
        let secondary: MakoRGB? = (syncEffect == .razerPulse || syncBreathingRandom) ? nil : syncSecondaryColor
        let random: Bool = (syncEffect == .razerPulse) ? false : syncBreathingRandom

        try? await basiliskDriver.setAllRegionsBrightness(br)
        try? await basiliskDriver.applyChromaEffect(fx, primary: primary, secondary: secondary, random: random)
    }

    // MARK: - Huntsman V3 Pro TKL 8KHz Keyboard Controls

    func setHuntsmanPollingRate(_ hz: Int) {
        huntsman.pollingRateHz = hz
        runHardwareTask(statusOK: "键盘轮询率已设为 \(hz) Hz") {
            _ = try await self.huntsmanDriver.execute(HuntsmanV3ProDriver.setHighSpeedPollingRate(hz: hz))
        }
    }

    func setHuntsmanGameMode(_ enabled: Bool) {
        huntsman.gameModeEnabled = enabled
        runHardwareTask(statusOK: enabled ? "键盘游戏模式已开启" : "键盘游戏模式已关闭") {
            _ = try await self.huntsmanDriver.execute(HuntsmanV3ProDriver.setGameMode(enabled))
        }
    }

    func setHuntsmanProfileSlot(_ slot: HuntsmanProfileSlot) {
        huntsman.activeProfileSlot = slot
        runHardwareTask(statusOK: "已切换键盘板载光轴配置：\(slot.displayName)") {
            _ = try await self.huntsmanDriver.execute(HuntsmanV3ProDriver.setActiveProfileSlot(slot))
            let refreshed = await self.huntsmanDriver.readSnapshot()
            self.huntsman.activeProfileSlot = refreshed.activeProfileSlot
            self.huntsman.brightness = refreshed.brightness
            self.huntsman.chromaEffect = refreshed.chromaEffect
            self.huntsman.waveDirection = refreshed.waveDirection
            self.huntsman.primaryColor = refreshed.primaryColor
            await self.refreshHuntsmanKeymap()
        }
    }

    func setHuntsmanDeviceMode(_ mode: HuntsmanDeviceMode) {
        huntsman.deviceMode = mode
        runHardwareTask(statusOK: mode == .normal ? "已切换为板载硬件模式，滚轮与自定义按键原生生效" : "已切换键盘模式：\(mode.displayName)") {
            try await self.huntsmanDriver.setDeviceMode(mode)
            if let r = try? await self.huntsmanDriver.execute(HuntsmanV3ProDriver.getDeviceMode()),
               r.isSuccess, let b = r.data.first, let confirmed = HuntsmanDeviceMode(rawValue: b) {
                self.huntsman.deviceMode = confirmed
            }
        }
    }

    func setHuntsmanKeyLayer(_ layer: HuntsmanKeyLayer) {
        huntsmanKeyLayer = layer
        Task { await refreshHuntsmanKeymap() }
    }

    func refreshHuntsmanKeymap() async {
        guard huntsman.isConnected else { return }
        huntsmanKeymapLoading = true
        defer { huntsmanKeymapLoading = false }
        let prof = huntsman.activeProfileSlot.rawValue
        let map = await huntsmanDriver.readAllKeyAssignments(profileId: prof, layer: huntsmanKeyLayer)
        if !map.isEmpty {
            huntsmanKeyMap = map
        }
        await refreshSelectedKeyAnalogTuning()
    }

    func selectHuntsmanKey(_ keyId: UInt8) {
        huntsmanSelectedKeyId = keyId
        Task { @MainActor in
            guard huntsman.isConnected else { return }
            let prof = huntsman.activeProfileSlot.rawValue
            if let live = try? await huntsmanDriver.readSingleKeyAssignment(profileId: prof, keyId: keyId, layer: huntsmanKeyLayer) {
                huntsmanKeyMap[keyId] = live.action
            }
            await refreshSelectedKeyAnalogTuning()
        }
    }

    private func refreshSelectedKeyAnalogTuning() async {
        guard huntsman.isConnected else {
            huntsmanSelectedAnalogTuning = nil
            return
        }
        if let meta = HuntsmanTKLKeyCatalog.key(for: huntsmanSelectedKeyId), meta.isAnalogOptical {
            huntsmanSelectedAnalogTuning = await huntsmanDriver.readAnalogKeyTuning(
                profileId: huntsman.activeProfileSlot.rawValue,
                keyId: huntsmanSelectedKeyId
            )
        } else {
            huntsmanSelectedAnalogTuning = nil
        }
    }

    func assignHuntsmanKey(keyId: UInt8, action: HuntsmanKeyAction) {
        let prof = huntsman.activeProfileSlot.rawValue
        let layer = huntsmanKeyLayer
        let keyLabel = HuntsmanTKLKeyCatalog.key(for: keyId)?.detailName ?? "按键 #\(keyId)"
        huntsmanKeyMap[keyId] = action
        runHardwareTask(statusOK: "已写入硬件：\(keyLabel) → \(action.displayName)") {
            if self.huntsman.deviceMode != .normal {
                try await self.huntsmanDriver.setDeviceMode(.normal)
                self.huntsman.deviceMode = .normal
            }
            let written = try await self.huntsmanDriver.writeKeyAction(profileId: prof, keyId: keyId, layer: layer, action: action)
            self.huntsmanKeyMap[keyId] = written.action
        }
    }

    func resetHuntsmanKeyToDefault(_ keyId: UInt8) {
        guard let meta = HuntsmanTKLKeyCatalog.key(for: keyId) else { return }
        assignHuntsmanKey(keyId: keyId, action: meta.defaultAction)
    }

    func applyHuntsmanDialPreset(up: HuntsmanKeyAction, down: HuntsmanKeyAction, click: HuntsmanKeyAction, name: String) {
        let prof = huntsman.activeProfileSlot.rawValue
        let layer = huntsmanKeyLayer
        huntsmanKeyMap[204] = up
        huntsmanKeyMap[206] = down
        huntsmanKeyMap[200] = click
        runHardwareTask(statusOK: "滚轮已设为「\(name)」并切换至板载硬件模式") {
            if self.huntsman.deviceMode != .normal {
                try await self.huntsmanDriver.setDeviceMode(.normal)
                self.huntsman.deviceMode = .normal
            }
            _ = try await self.huntsmanDriver.writeKeyAction(profileId: prof, keyId: 204, layer: layer, action: up)
            _ = try await self.huntsmanDriver.writeKeyAction(profileId: prof, keyId: 206, layer: layer, action: down)
            _ = try await self.huntsmanDriver.writeKeyAction(profileId: prof, keyId: 200, layer: layer, action: click)
        }
    }

    func saveHuntsmanAnalogTuning(_ tuning: HuntsmanAnalogKeyTuning, applyToAll: Bool = false) {
        huntsmanSelectedAnalogTuning = tuning
        let prof = huntsman.activeProfileSlot.rawValue
        var payload = tuning
        if applyToAll { payload.keyId = 255 }
        let targetLabel = applyToAll ? "全键盘所有光轴" : (HuntsmanTKLKeyCatalog.key(for: tuning.keyId)?.detailName ?? "按键 #\(tuning.keyId)")
        runHardwareTask(statusOK: String(format: "已写入光轴：%@ 触发 %.1fmm%@", targetLabel, tuning.actuationMm, tuning.rapidTriggerEnabled ? " · RT 开" : "")) {
            try await self.huntsmanDriver.writeAnalogKeyTuning(profileId: prof, tuning: payload)
        }
    }

    func setHuntsmanBrightness(_ value: UInt8) {
        huntsman.brightness = value
        scheduleThrottled(key: "huntsmanBr", delayMs: 55) {
            try await self.huntsmanDriver.setBrightness(value)
        }
    }

    func setHuntsmanChromaEffect(_ effect: Razer25ChromaEffect, color: MakoRGB? = nil, waveDirection: UInt8? = nil) {
        huntsman.chromaEffect = effect
        if let color { huntsman.primaryColor = color }
        if let waveDirection { huntsman.waveDirection = waveDirection }
        let mode = huntsman.deviceMode
        runHardwareTask(statusOK: "键盘灯效已切换：\(effect.displayName)") {
            let activeSlot = try await self.huntsmanDriver.applyChromaEffect(
                effect,
                primary: self.huntsman.primaryColor,
                waveDirection: self.huntsman.waveDirection,
                deviceMode: mode
            )
            if self.huntsman.activeProfileSlot != activeSlot {
                self.huntsman.activeProfileSlot = activeSlot
            }
        }
    }

    // MARK: - Firefly V2 Pro Illuminated Mouse Mat Controls

    func setFireflyBrightness(_ value: UInt8) {
        firefly.brightness = value
        if value > 0 { fireflyLastNonZeroBrightness = value }
        syncFireflyPreviewFromHardware()
        persistLightingState()
        scheduleThrottled(key: "fireflyBr", delayMs: 55) {
            try await self.fireflyDriver.setBrightness(value)
        }
    }

    func toggleFireflyLightingQuick() {
        if firefly.brightness > 0 && (firefly.isCustomFrameActive || firefly.chromaEffect != .off) {
            fireflyLastNonZeroBrightness = firefly.brightness
            setFireflyBrightness(0)
            flashStatus("鼠标垫灯光已熄灭")
        } else {
            let target = fireflyLastNonZeroBrightness > 10 ? fireflyLastNonZeroBrightness : 204
            if !firefly.isCustomFrameActive && firefly.chromaEffect == .off {
                setFireflyChromaEffect(.spectrum)
            }
            setFireflyBrightness(target)
            flashStatus("鼠标垫灯光已点亮 (\(Int(round(Double(target) / 255.0 * 100)))%)")
        }
    }

    func setFireflyChromaEffect(
        _ effect: Razer25ChromaEffect,
        primary: MakoRGB? = nil,
        secondary: MakoRGB? = nil,
        random: Bool? = nil,
        waveDirection: UInt8? = nil
    ) {
        stopFireflySoftwareAnimation()
        firefly.isCustomFrameActive = false
        firefly.chromaEffect = effect
        if let primary { firefly.primaryColor = primary }
        if let secondary { firefly.secondaryColor = secondary }
        if let random { firefly.breathingRandom = random }
        if let waveDirection { firefly.waveDirection = waveDirection }
        syncFireflyPreviewFromHardware()
        persistLightingState()

        let p = firefly.primaryColor
        let s = firefly.breathingRandom ? nil : firefly.secondaryColor
        let rand = firefly.breathingRandom
        let dir = firefly.waveDirection
        runHardwareTask(statusOK: "鼠标垫灯效已切换：\(effect.displayName)") {
            try await self.fireflyDriver.applyChromaEffect(effect, primary: p, secondary: s, random: rand, waveDirection: dir)
        }
    }

    func setFireflyLEDColor(index: Int, color: MakoRGB) {
        guard index >= 0 && index < FireflyV2ProDriver.ledCount else { return }
        stopFireflySoftwareAnimation()
        if firefly.ledZones.count != FireflyV2ProDriver.ledCount {
            firefly.ledZones = Array(repeating: .razerGreen, count: FireflyV2ProDriver.ledCount)
        }
        firefly.ledZones[index] = color
        firefly.isCustomFrameActive = true
        fireflyPreviewLEDs = firefly.ledZones
        persistLightingState()
        let zones = firefly.ledZones
        runHardwareTask(statusOK: nil) {
            try await self.fireflyDriver.applyCustomFrame(zones, enterCustomMode: true, expectResponse: false, logPacket: false)
        }
    }

    func applyFireflyPalette(_ colors: [MakoRGB], name: String) {
        stopFireflySoftwareAnimation()
        let normalized = FireflyV2ProDriver.normalizeLEDs(colors)
        firefly.ledZones = normalized
        firefly.isCustomFrameActive = true
        fireflyPreviewLEDs = normalized
        persistLightingState()
        runHardwareTask(statusOK: "鼠标垫已应用 17 区渐变：\(name)") {
            try await self.fireflyDriver.applyCustomFrame(normalized, enterCustomMode: true, expectResponse: true)
        }
    }

    func setFireflySoftwareEffect(_ effect: MakoSoftwareChromaEffect) {
        fireflySoftwareEffect = effect
        if effect == .none {
            stopFireflySoftwareAnimation()
            syncFireflyPreviewFromHardware()
            persistLightingState()
            return
        }
        firefly.isCustomFrameActive = true
        persistLightingState()
        startFireflySoftwareAnimation(effect)
        flashStatus("鼠标垫 17 区流光引擎已启动：\(effect.displayName)")
    }

    private func startFireflySoftwareAnimation(_ effect: MakoSoftwareChromaEffect) {
        fireflyAnimationTask?.cancel()
        fireflyAnimationTask = Task { [weak self] in
            guard let self else { return }
            if self.firefly.isConnected && !self.isSystemSleepingOrScreenOff {
                try? await self.fireflyDriver.setCustomMode(logPacket: false)
            }
            var t: Double = 0
            var lastSent: [MakoRGB] = []
            while !Task.isCancelled {
                if self.isSystemSleepingOrScreenOff {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    continue
                }
                let frame = Self.renderSoftwareFrame(effect: effect, time: t, count: FireflyV2ProDriver.ledCount)
                if self.isMainWindowVisible && self.selectedTab == .fireflyMouseMat {
                    self.fireflyPreviewLEDs = frame
                }
                if self.firefly.isConnected && !PersistedLightingState.framesVisuallyEqual(frame, lastSent, tolerance: 1) {
                    lastSent = frame
                    try? await self.fireflyDriver.applyCustomFrame(frame, enterCustomMode: false, expectResponse: false, logPacket: false)
                }
                t += 0.095
                try? await Task.sleep(nanoseconds: 80_000_000)
            }
        }
    }

    private func stopFireflySoftwareAnimation() {
        spatialFlowTask?.cancel()
        spatialFlowTask = nil
        fireflyAnimationTask?.cancel()
        fireflyAnimationTask = nil
        fireflySoftwareEffect = .none
    }

    private func stopFireflySoftwareAnimationAndWait() async {
        let task = fireflyAnimationTask
        fireflyAnimationTask = nil
        task?.cancel()
        fireflySoftwareEffect = .none
        if let task {
            _ = await task.value
        }
    }

    private func syncFireflyPreviewFromHardware() {
        guard fireflySoftwareEffect == .none else { return }
        let count = FireflyV2ProDriver.ledCount
        let next: [MakoRGB]
        if firefly.brightness == 0 {
            next = Array(repeating: .off, count: count)
        } else if firefly.isCustomFrameActive {
            next = FireflyV2ProDriver.normalizeLEDs(firefly.ledZones)
        } else {
            switch firefly.chromaEffect {
            case .off:
                next = Array(repeating: .off, count: count)
            case .static, .reactive:
                next = Array(repeating: firefly.primaryColor, count: count)
            case .breathing, .starlight:
                let sec = firefly.breathingRandom ? MakoRGB.cyberCyan : firefly.secondaryColor
                next = (0..<count).map { i in i < count / 2 ? firefly.primaryColor : sec }
            case .spectrum, .wave:
                next = (0..<count).map { i in Self.hsvColor(h: Double(i) / Double(count), s: 0.95, v: 1.0) }
            }
        }
        if fireflyPreviewLEDs != next {
            fireflyPreviewLEDs = next
        }
    }

    // MARK: - Seiren V3 Mini Controls

    private func startSeirenHardwareSync() {
        seirenPollTask?.cancel()
        seirenPollTask = Task { [weak self] in
            while !Task.isCancelled {
                let intervalNs: UInt64
                if let self {
                    let isActivelyViewing = (self.isMainWindowVisible && self.selectedTab == .seirenMic) || self.isMenuBarPopoverOpen
                    intervalNs = isActivelyViewing ? 2_500_000_000 : 30_000_000_000
                } else {
                    return
                }
                try? await Task.sleep(nanoseconds: intervalNs)
                guard let self, !self.isSystemSleepingOrScreenOff, self.seiren.isConnected else { continue }
                if let hwMuted = await self.seirenDriver.readHardwareMuteOnly(),
                   hwMuted != self.seiren.isHardwareMuted {
                    self.seiren.isHardwareMuted = hwMuted
                }
            }
        }
    }

    func setSeirenHardwareMute(_ muted: Bool) {
        seiren.isHardwareMuted = muted
        runHardwareTask(statusOK: muted ? "Seiren V3 Mini 硬件已静音" : "Seiren V3 Mini 已恢复收音") {
            let actual = try await self.seirenDriver.setHardwareMute(muted)
            self.seiren.isHardwareMuted = actual
        }
    }

    func toggleSeirenHardwareMute() {
        setSeirenHardwareMute(!seiren.isHardwareMuted)
    }

    func setSeirenInputGain(_ value: Double) {
        let clamped = max(0, min(1, value))
        seiren.inputGain = clamped
        if seiren.coreAudioDeviceID != 0 {
            CoreAudioBridge.setInputVolume(Float(clamped), for: seiren.coreAudioDeviceID)
        }
    }

    func setSeirenSampleRate(_ hz: Int) {
        guard seiren.coreAudioDeviceID != 0 else {
            lastError = "未找到 Seiren V3 Mini 音频输入设备"
            return
        }
        if CoreAudioBridge.setSampleRate(hz, for: seiren.coreAudioDeviceID) {
            seiren.sampleRateHz = CoreAudioBridge.getSampleRate(for: seiren.coreAudioDeviceID)
            flashStatus("Seiren V3 Mini 采样率已切换至 \(seiren.sampleRateLabel)")
        } else {
            lastError = "切换采样率失败，请确认麦克风未被其他应用独占"
        }
    }

    func selectMacInput(_ device: MacAudioInputDevice) {
        if CoreAudioBridge.setDefaultInputDevice(device.id) {
            refreshMacAudio()
            seiren.isDefaultMacInput = (device.id == seiren.coreAudioDeviceID)
            flashStatus("Mac 默认麦克风已切换至 \(device.name)")
        }
    }

    func switchMacInputToSeiren() {
        refreshMacAudio()
        if let dev = macInputs.first(where: { $0.isSeiren }) {
            selectMacInput(dev)
        } else {
            lastError = "未在系统输入设备中找到 Razer Seiren V3 Mini"
        }
    }

    func toggleMicLevelMonitor(_ enabled: Bool) {
        if enabled {
            do {
                try micMonitor.start()
                isMicMonitoring = true
                flashStatus("实时电平表已启动")
            } catch {
                isMicMonitoring = false
                lastError = "启动实时电平监测失败：\(error.localizedDescription)"
            }
        } else {
            micMonitor.stop()
            isMicMonitoring = false
            micLevelNormalized = 0
            micPeakDB = -60
        }
    }

    // MARK: - Mac CoreAudio Output

    func selectMacOutput(_ device: MacAudioOutputDevice) {
        if CoreAudioBridge.setDefaultOutputDevice(device.id) {
            refreshMacAudio()
            flashStatus("Mac 音频输出已切换至 \(device.name)")
        }
    }

    func switchMacOutputToMako() {
        refreshMacAudio()
        if let mako = macOutputs.first(where: { $0.isMako }) {
            selectMacOutput(mako)
        } else {
            lastError = "未在系统音频设备列表中找到 Mako X"
        }
    }

    func updateMacVolume(_ value: Double) {
        macVolume = value
        let defID = CoreAudioBridge.defaultOutputDeviceID()
        if defID != 0 {
            CoreAudioBridge.setVolume(Float(value), for: defID)
        }
    }

    func toggleMacMute() {
        let defID = CoreAudioBridge.defaultOutputDeviceID()
        guard defID != 0 else { return }
        macMuted.toggle()
        CoreAudioBridge.setMuted(macMuted, for: defID)
    }

    // MARK: - Mako X Power, Source, EQ & Chroma

    func setAutoSleep(enabled: Bool) {
        snapshot.autoSleepEnabled = enabled
        runHardwareTask(statusOK: enabled ? "已开启硬件自动休眠" : "已永久关闭硬件自动休眠（断电持久保存）") {
            let resp = try await self.client.send(MakoProtocol.setAutoSleepMode(enabled: enabled))
            if resp.isSuccess {
                let verify = try await self.client.send(MakoProtocol.getAutoSleepMode())
                if verify.isSuccess {
                    self.snapshot.autoSleepEnabled = MakoProtocol.parseAutoSleep(verify.data)
                }
            }
        }
    }

    func setSleepTimeout(minutes: Int) {
        let sec = max(1, min(180, minutes)) * 60
        snapshot.sleepTimeoutSeconds = sec
        runHardwareTask(statusOK: "休眠超时已设为 \(minutes) 分钟") {
            _ = try await self.client.send(MakoProtocol.setTimeToSleep(seconds: sec))
            let verify = try await self.client.send(MakoProtocol.getTimeToSleep())
            if verify.isSuccess {
                self.snapshot.sleepTimeoutSeconds = MakoProtocol.parseTimeToSleep(verify.data)
            }
        }
    }

    func toggleKeepAlive(_ enabled: Bool) {
        keepAliveEnabled = enabled
        if enabled {
            keepAliveEngine.start()
            flashStatus("已启动静默音频防休眠保活 (-88 dBFS)")
        } else {
            keepAliveEngine.stop()
            flashStatus("已关闭静默音频保活")
        }
    }

    func toggleLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
            flashStatus(launchAtLogin ? "已开启开机自启" : "已关闭开机自启")
        } catch {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
            lastError = "设置开机自启失败：请先安装到 /Applications 后重试"
        }
    }

    func setAudioSource(_ source: MakoAudioSource) {
        snapshot.audioSource = source
        runHardwareTask(statusOK: "音源已切换至 \(source.displayName)") {
            _ = try await self.client.send(MakoProtocol.setAudioSource(source))
        }
    }

    func setEQPreset(_ preset: MakoEQPreset) {
        snapshot.eqPreset = preset
        runHardwareTask(statusOK: "EQ 已切换至 \(preset.displayName)") {
            _ = try await self.client.send(MakoProtocol.setEQPreset(preset))
            let bandsResp = try await self.client.send(MakoProtocol.getEQBands(preset: preset))
            if bandsResp.isSuccess {
                self.snapshot.eqBands = MakoProtocol.parseEQBands(bandsResp.data)
            }
        }
    }

    func updateEQBand(index: Int, value: Int) {
        guard index >= 0 && index < 10 else { return }
        var bands = snapshot.eqBands
        if bands.count != 10 { bands = Array(repeating: 0, count: 10) }
        bands[index] = max(-12, min(12, value))
        snapshot.eqBands = bands
        snapshot.eqPreset = .custom
        scheduleThrottled(key: "makoEQ", delayMs: 60) {
            _ = try await self.client.send(MakoProtocol.setEQPreset(.custom))
            _ = try await self.client.send(MakoProtocol.setEQBands(bands, preset: .custom))
        }
    }

    func applyEQTemplate(_ template: MakoEQCurveTemplate) {
        snapshot.eqPreset = .custom
        snapshot.eqBands = template.bands
        applyCustomEQBands(template.bands, label: "已写入硬件 EQ：\(template.name)")
    }

    func resetEQFlat() {
        let flat = Array(repeating: 0, count: 10)
        snapshot.eqBands = flat
        applyCustomEQBands(flat, label: "EQ 已归零重置")
    }

    private func applyCustomEQBands(_ bands: [Int], label: String?) {
        runHardwareTask(statusOK: label) {
            _ = try await self.client.send(MakoProtocol.setEQPreset(.custom))
            _ = try await self.client.send(MakoProtocol.setEQBands(bands, preset: .custom))
        }
    }

    func setBrightness(_ value: UInt8) {
        snapshot.chroma.brightness = value
        if value > 0 { lastNonZeroBrightness = value }
        updatePreviewTickerState()
        persistLightingState()
        scheduleThrottled(key: "makoBr", delayMs: 55) {
            _ = try await self.client.send(MakoProtocol.setChromaBrightness(value))
        }
    }

    func toggleLightingQuick() {
        if snapshot.chroma.brightness > 0 && snapshot.chroma.mode != .off {
            lastNonZeroBrightness = snapshot.chroma.brightness
            setBrightness(0)
            flashStatus("音箱灯光已关闭")
        } else {
            let target = lastNonZeroBrightness > 10 ? lastNonZeroBrightness : 178
            if snapshot.chroma.mode == .off { setHardwareChromaMode(.spectrum) }
            setBrightness(target)
            flashStatus("音箱灯光已恢复 (\(Int(round(Double(target) / 255.0 * 100)))%)")
        }
    }

    func setHardwareChromaMode(_ mode: MakoHardwareChromaMode) {
        stopSoftwareAnimation()
        snapshot.chroma.mode = mode
        updatePreviewTickerState()
        persistLightingState()
        runHardwareTask(statusOK: "音箱灯效已切换：\(mode.displayName)") {
            switch mode {
            case .off:
                _ = try await self.client.send(MakoProtocol.setChromaOff())
            case .static:
                _ = try await self.client.send(MakoProtocol.setChromaStatic(color: self.snapshot.chroma.primaryColor))
            case .breathing:
                _ = try await self.client.send(
                    MakoProtocol.setChromaBreathing(
                        primary: self.snapshot.chroma.primaryColor,
                        secondary: self.snapshot.chroma.breathingRandom ? nil : self.snapshot.chroma.secondaryColor,
                        random: self.snapshot.chroma.breathingRandom
                    )
                )
            case .spectrum:
                _ = try await self.client.send(MakoProtocol.setChromaSpectrum())
            case .customFrame:
                _ = try await self.client.send(MakoProtocol.setChromaCustomMode())
                _ = try await self.client.send(MakoProtocol.setChromaCustomFrame(zones: self.snapshot.chroma.zones, expectResponse: true))
            }
        }
    }

    func setPrimaryColor(_ color: MakoRGB) {
        snapshot.chroma.primaryColor = color
        if snapshot.chroma.mode == .static || snapshot.chroma.mode == .breathing {
            setHardwareChromaMode(snapshot.chroma.mode)
        } else {
            setHardwareChromaMode(.static)
        }
    }

    func setSecondaryColor(_ color: MakoRGB) {
        snapshot.chroma.secondaryColor = color
        if snapshot.chroma.mode == .breathing {
            setHardwareChromaMode(.breathing)
        } else {
            persistLightingState()
        }
    }

    func setZoneColor(index: Int, color: MakoRGB) {
        guard index >= 0 && index < 10 else { return }
        stopSoftwareAnimation()
        snapshot.chroma.zones[index] = color
        snapshot.chroma.mode = .customFrame
        previewZones = snapshot.chroma.zones
        persistLightingState()
        runHardwareTask(statusOK: nil) {
            _ = try await self.client.send(MakoProtocol.setChromaCustomMode())
            _ = try await self.client.send(MakoProtocol.setChromaCustomFrame(zones: self.snapshot.chroma.zones, expectResponse: false), logPacket: false)
        }
    }

    func applyZonePalette(_ zones: [MakoRGB], name: String) {
        stopSoftwareAnimation()
        snapshot.chroma.zones = zones
        snapshot.chroma.mode = .customFrame
        previewZones = zones
        persistLightingState()
        runHardwareTask(statusOK: "已应用 10 区灯效：\(name)") {
            _ = try await self.client.send(MakoProtocol.setChromaCustomMode())
            _ = try await self.client.send(MakoProtocol.setChromaCustomFrame(zones: zones, expectResponse: true))
        }
    }

    func setSoftwareEffect(_ effect: MakoSoftwareChromaEffect) {
        softwareEffect = effect
        if effect == .none {
            stopSoftwareAnimation()
            syncPreviewFromHardware()
            persistLightingState()
            return
        }
        snapshot.chroma.mode = .customFrame
        persistLightingState()
        startSoftwareAnimation(effect)
        flashStatus("10 区流光引擎已启动：\(effect.displayName)")
    }

    private func startSoftwareAnimation(_ effect: MakoSoftwareChromaEffect) {
        animationTask?.cancel()
        updatePreviewTickerState()
        animationTask = Task { [weak self] in
            guard let self else { return }
            if self.snapshot.isConnected && !self.isSystemSleepingOrScreenOff {
                _ = try? await self.client.send(MakoProtocol.setChromaCustomMode())
            }
            var t: Double = 0
            var lastSent: [MakoRGB] = []
            while !Task.isCancelled {
                if self.isSystemSleepingOrScreenOff {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    continue
                }
                let frame = Self.renderSoftwareFrame(effect: effect, time: t)
                if self.isMainWindowVisible && (self.selectedTab == .chromaSync || self.selectedTab == .makoSpeaker) {
                    self.previewZones = frame
                }
                // Rate-limit Mako X Full-Speed USB EP0 to ~6 FPS and skip visually identical frames
                if self.snapshot.isConnected && !PersistedLightingState.framesVisuallyEqual(frame, lastSent, tolerance: 2) {
                    lastSent = frame
                    _ = try? await self.client.send(
                        MakoProtocol.setChromaCustomFrame(zones: frame, expectResponse: false),
                        logPacket: false
                    )
                }
                t += 0.18
                try? await Task.sleep(nanoseconds: 165_000_000)
            }
        }
    }

    private func stopSoftwareAnimation() {
        spatialFlowTask?.cancel()
        spatialFlowTask = nil
        animationTask?.cancel()
        animationTask = nil
        softwareEffect = .none
        updatePreviewTickerState()
    }

    private func stopSoftwareAnimationAndWait() async {
        let task = animationTask
        animationTask = nil
        task?.cancel()
        softwareEffect = .none
        if let task {
            _ = await task.value
        }
        updatePreviewTickerState()
    }

    func updatePreviewTickerState() {
        // Hardware Chroma effects run directly in device MCU; keep preview purely event-driven (zero idle timer wakeups).
        if softwareEffect == .none {
            syncPreviewFromHardware()
        }
    }

    private func syncPreviewFromHardware() {
        let chroma = snapshot.chroma
        let next: [MakoRGB]
        switch chroma.mode {
        case .off:
            next = Array(repeating: .off, count: 10)
        case .static:
            next = Array(repeating: chroma.primaryColor, count: 10)
        case .breathing:
            let sec = chroma.breathingRandom ? MakoRGB.cyberCyan : chroma.secondaryColor
            next = (0..<10).map { i in i < 5 ? chroma.primaryColor : sec }
        case .spectrum:
            next = (0..<10).map { i in Self.hsvColor(h: Double(i) / 10.0, s: 0.95, v: 1.0) }
        case .customFrame:
            next = chroma.zones
        }
        if previewZones != next {
            previewZones = next
        }
    }

    static func renderSoftwareFrame(effect: MakoSoftwareChromaEffect, time: Double, count: Int = 10) -> [MakoRGB] {
        let denom = Double(max(1, count - 1))
        let halfSpan = denom * 0.5
        return (0..<count).map { idx in
            let norm = Double(idx) / denom
            switch effect {
            case .none:
                return .razerGreen
            case .razerPulse:
                let wave = (sin(time * 2.4 - norm * .pi * 1.6) + 1.0) * 0.5
                let v = 0.12 + 0.88 * wave
                return MakoRGB(r: UInt8(0x44 * v), g: UInt8(0xD6 * v), b: UInt8(0x2C * v))
            case .neonWave:
                let h = (norm * 0.65 + time * 0.22).truncatingRemainder(dividingBy: 1.0)
                return hsvColor(h: h, s: 0.95, v: 1.0)
            case .cyberScanner:
                let pos = (sin(time * 2.2) + 1.0) * halfSpan
                let dist = abs(Double(idx) - pos)
                let intensity = max(0.05, 1.0 - dist * (4.0 / max(1.0, denom)))
                return MakoRGB(r: UInt8(68 * intensity), g: UInt8(214 * intensity), b: UInt8(44 * intensity))
            case .fireEmbers:
                let flicker = (sin(time * 4.5 + Double(idx) * 1.3) + cos(time * 3.1 - Double(idx) * 0.8)) * 0.25 + 0.5
                let g = UInt8(max(10, min(140, Int(flicker * 125))))
                return MakoRGB(r: 255, g: g, b: 0)
            case .auroraFlow:
                let wave = (sin(time * 1.5 + norm * 3.2) + 1.0) * 0.5
                let h = 0.34 + wave * 0.24
                return hsvColor(h: h, s: 0.92, v: 0.95)
            }
        }
    }

    static func hsvColor(h: Double, s: Double, v: Double) -> MakoRGB {
        let hh = ((h.truncatingRemainder(dividingBy: 1.0)) + 1.0).truncatingRemainder(dividingBy: 1.0) * 6.0
        let i = Int(floor(hh))
        let f = hh - Double(i)
        let p = v * (1.0 - s)
        let q = v * (1.0 - s * f)
        let t = v * (1.0 - s * (1.0 - f))
        let (r, g, b): (Double, Double, Double)
        switch i % 6 {
        case 0: (r, g, b) = (v, t, p)
        case 1: (r, g, b) = (q, v, p)
        case 2: (r, g, b) = (p, v, t)
        case 3: (r, g, b) = (p, q, v)
        case 4: (r, g, b) = (t, p, v)
        default: (r, g, b) = (v, p, q)
        }
        return MakoRGB(r: UInt8(r * 255), g: UInt8(g * 255), b: UInt8(b * 255))
    }

    // MARK: - Full-Desk Smart Scenes

    func applyScene(_ scene: MakoSmartScene) {
        snapshot.autoSleepEnabled = scene.autoSleep
        snapshot.eqPreset = scene.eqPreset
        snapshot.chroma.brightness = scene.brightness
        snapshot.chroma.primaryColor = scene.primaryColor
        snapshot.chroma.mode = scene.chromaMode

        runHardwareTask(statusOK: "全桌面场景已切换：\(scene.title)") {
            if self.snapshot.isConnected {
                _ = try? await self.client.send(MakoProtocol.setAutoSleepMode(enabled: scene.autoSleep))
                _ = try? await self.client.send(MakoProtocol.setEQPreset(scene.eqPreset))
                if let bands = scene.customBands {
                    self.snapshot.eqBands = bands
                    _ = try? await self.client.send(MakoProtocol.setEQBands(bands, preset: .custom))
                } else if let bandsResp = try? await self.client.send(MakoProtocol.getEQBands(preset: scene.eqPreset)), bandsResp.isSuccess {
                    self.snapshot.eqBands = MakoProtocol.parseEQBands(bandsResp.data)
                }
            }

            // Also engage Gaming 8KHz + Game Mode + FPS Rapid Trigger on Huntsman for gaming scene!
            if scene.id == "gaming" && self.huntsman.isConnected {
                self.huntsman.pollingRateHz = 8000
                self.huntsman.gameModeEnabled = true
                _ = try? await self.huntsmanDriver.execute(HuntsmanV3ProDriver.setHighSpeedPollingRate(hz: 8000))
                _ = try? await self.huntsmanDriver.execute(HuntsmanV3ProDriver.setGameMode(true))
            }

            // Unified Chroma across all RGB devices via single serialized sync
            self.syncPrimaryColor = scene.primaryColor
            self.syncMasterBrightness = scene.brightness
            if scene.brightness > 0 { self.lastNonZeroMasterBrightness = scene.brightness }
            let fx: UnifiedChromaEffect
            if scene.id == "night" {
                fx = .off
            } else if scene.softwareEffect == .razerPulse {
                fx = .razerPulse
            } else if scene.softwareEffect == .auroraFlow {
                fx = .wave
            } else {
                fx = .static
            }
            self.syncEffect = fx
            self.lightingAuthority = .smartScene
            self.activeSmartSceneID = scene.id
            self.activeFullDeskThemeID = nil
            self.activeSpatialThemeID = nil
            self.persistLightingState()
            self.executeUnifiedSync(
                effect: fx,
                targetBrightness: scene.brightness,
                makoCustomZones: nil,
                fireflyCustomZones: nil,
                statusLabel: "场景 \(scene.title)"
            )
        }
    }

    // MARK: - Raw Multi-Device Inspector Command

    func sendRawCommand(cls: UInt8, cmd: UInt8, dataSize: UInt8, args: [UInt8]) {
        let targetPID = inspectorTargetPID
        runHardwareTask(statusOK: String(format: "已向 0x%04X 发送 0x%02X/0x%02X", targetPID, cls, cmd)) {
            let c = MakoProtocol.Command(
                name: String(format: "Custom (0x%02X/0x%02X)", cls, cmd),
                dataSize: dataSize,
                commandClass: cls,
                commandID: cmd,
                args: args
            )
            if targetPID == MakoProtocol.productID {
                _ = try await self.client.send(c, logPacket: true)
            } else if targetPID == BasiliskV3ProDriver.wiredPID || targetPID == BasiliskV3ProDriver.donglePID {
                _ = try await self.basiliskDriver.execute(c)
            } else if targetPID == HuntsmanV3ProDriver.productID {
                _ = try await self.huntsmanDriver.execute(c)
            } else if targetPID == FireflyV2ProDriver.productID {
                _ = try await self.fireflyDriver.execute(c)
            } else {
                _ = try await self.razerBus.sendAudioReport7(productID: targetPID, command: c, logPacket: true)
            }
        }
    }

    func openInspectorForDevice(_ dev: DiscoveredRazerDevice) {
        inspectorTargetPID = dev.productID
        selectedTab = .inspector
    }

    // MARK: - Helpers

    private func scheduleThrottled(key: String, delayMs: UInt64 = 55, statusOK: String? = nil, _ work: @escaping () async throws -> Void) {
        throttledTasks[key]?.cancel()
        throttledTasks[key] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delayMs * 1_000_000)
            guard !Task.isCancelled, let self else { return }
            self.lastError = nil
            do {
                try await work()
                if let statusOK { self.flashStatus(statusOK) }
            } catch {
                self.lastError = error.localizedDescription
            }
        }
    }

    private func runHardwareTask(statusOK: String?, _ work: @escaping () async throws -> Void) {
        Task { @MainActor in
            lastError = nil
            do {
                try await work()
                if let statusOK { flashStatus(statusOK) }
            } catch {
                lastError = error.localizedDescription
            }
        }
    }

    private func flashStatus(_ text: String) {
        statusBanner = text
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if self.statusBanner == text {
                self.statusBanner = nil
            }
        }
    }
}
