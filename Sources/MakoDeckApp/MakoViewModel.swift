import Foundation
import SwiftUI
import Observation
import ServiceManagement
import MakoCore

enum MakoNavTab: String, CaseIterable, Identifiable {
    case chromaSync = "全桌面 Chroma 同步"
    case makoSpeaker = "Mako X 音箱"
    case huntsmanKeyboard = "Huntsman V3 Pro 8K"
    case basiliskMouse = "Basilisk V3 Pro 35K"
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
            subtitle: "三设备同步彩虹循环",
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
    var isMainWindowVisible: Bool = true {
        didSet { updatePreviewTickerState() }
    }
    var isBusy: Bool = false
    var statusBanner: String?
    var lastError: String?

    // Pluggable Multi-Device Discovery
    var discoveredDevices: [DiscoveredRazerDevice] = []
    var inspectorTargetPID: Int = MakoProtocol.productID

    // Unified Chroma Sync State
    var syncIncludeMako: Bool = true
    var syncIncludeHuntsman: Bool = true
    var syncIncludeBasilisk: Bool = true
    var syncMasterBrightness: UInt8 = 204
    var syncEffect: UnifiedChromaEffect = .spectrum
    var syncPrimaryColor: MakoRGB = .razerGreen
    var syncSecondaryColor: MakoRGB = .cyberCyan
    var syncBreathingRandom: Bool = false
    @ObservationIgnored private var lastNonZeroMasterBrightness: UInt8 = 204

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

    // System & Inspector
    var launchAtLogin: Bool = false
    var packetLogs: [MakoPacketLogEntry] = []

    @ObservationIgnored let client = MakoHIDClient()
    @ObservationIgnored let razerBus = RazerHIDBus()
    @ObservationIgnored let usb90 = RazerUSB90Client()
    @ObservationIgnored private lazy var seirenDriver = SeirenV3MiniDriver(bus: razerBus)
    @ObservationIgnored private lazy var basiliskDriver = BasiliskV3ProDriver(usb: usb90)
    @ObservationIgnored private lazy var huntsmanDriver = HuntsmanV3ProDriver(usb: usb90)
    @ObservationIgnored private let keepAliveEngine = KeepAliveEngine()
    @ObservationIgnored private let micMonitor = MicLevelMonitor()
    @ObservationIgnored private var animationTask: Task<Void, Never>?
    @ObservationIgnored private var seirenPollTask: Task<Void, Never>?
    @ObservationIgnored private var throttledTasks: [String: Task<Void, Never>] = [:]

    static let smartScenes: [MakoSmartScene] = [
        MakoSmartScene(
            id: "gaming",
            title: "电竞满血",
            subtitle: "Game EQ · 8KHz 键盘 · 酸绿全桌面",
            icon: "gamecontroller.fill",
            accent: RazerTheme.acidGreen,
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
            accent: RazerTheme.cyberCyan,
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
        (snapshot.isConnected ? 1 : 0) + (huntsman.isConnected ? 1 : 0) + (basilisk.isConnected ? 1 : 0)
    }

    init() {
        launchAtLogin = (SMAppService.mainApp.status == .enabled)
        setupCallbacks()
        client.startMonitoring()
        razerBus.startMonitoring()
        refreshMacAudio()
        updatePreviewTickerState()
        startSeirenHardwareSync()
        Task { await refreshAll() }
    }

    deinit {
        animationTask?.cancel()
        seirenPollTask?.cancel()
        keepAliveEngine.stop()
        micMonitor.stop()
        client.stopMonitoring()
        razerBus.stopMonitoring()
    }

    private func setupCallbacks() {
        client.onConnectionChanged = { [weak self] connected in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.snapshot.isConnected = connected
                self.refreshMacAudio()
                if connected {
                    await self.refreshMako()
                    self.flashStatus("已连接 Razer Mako X")
                } else {
                    self.stopSoftwareAnimation()
                    self.flashStatus("Razer Mako X USB 已断开")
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
                self.discoveredDevices = devices
                await self.refreshSeiren()
                await self.refreshBasilisk()
                await self.refreshHuntsman()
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

    // MARK: - Refresh All Devices

    func refreshAll() async {
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        refreshMacAudio()
        discoveredDevices = razerBus.currentDevices()
        await refreshMako()
        await refreshSeiren()
        await refreshBasilisk()
        await refreshHuntsman()
    }

    func refreshMako() async {
        do {
            let snap = try await client.readFullSnapshot()
            snapshot = snap
            if snap.chroma.brightness > 0 { lastNonZeroBrightness = snap.chroma.brightness }
            updatePreviewTickerState()
        } catch {
            // Device may simply be unplugged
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

    func refreshMacAudio() {
        macOutputs = CoreAudioBridge.listOutputDevices()
        let defOut = CoreAudioBridge.defaultOutputDeviceID()
        if defOut != 0 {
            macVolume = Double(CoreAudioBridge.getVolume(for: defOut))
            macMuted = CoreAudioBridge.isMuted(for: defOut)
        }
        macInputs = CoreAudioBridge.listInputDevices()
    }

    // MARK: - UNIFIED CHROMA SYNC ENGINE (Mako X + Huntsman V3 Pro + Basilisk V3 Pro)

    func setUnifiedBrightness(_ value: UInt8) {
        syncMasterBrightness = value
        if value > 0 { lastNonZeroMasterBrightness = value }
        if syncIncludeMako && snapshot.isConnected { snapshot.chroma.brightness = value }
        if syncIncludeHuntsman && huntsman.isConnected { huntsman.brightness = value }
        if syncIncludeBasilisk && basilisk.isConnected {
            basilisk.brightnessScroll = value
            basilisk.brightnessLogo = value
            basilisk.brightnessUnderglow = value
        }

        scheduleThrottled(key: "syncBrightness", delayMs: 55) {
            if self.syncIncludeMako && self.snapshot.isConnected {
                _ = try? await self.client.send(MakoProtocol.setChromaBrightness(value))
            }
            if self.syncIncludeHuntsman && self.huntsman.isConnected {
                try? await self.huntsmanDriver.setBrightness(value)
            }
            if self.syncIncludeBasilisk && self.basilisk.isConnected {
                try? await self.basiliskDriver.setAllRegionsBrightness(value)
            }
        }
    }

    func toggleAllDeskLights() {
        if syncMasterBrightness > 0 && syncEffect != .off {
            lastNonZeroMasterBrightness = syncMasterBrightness
            setUnifiedBrightness(0)
            flashStatus("全桌面雷蛇灯光已熄灭")
        } else {
            let target = lastNonZeroMasterBrightness > 15 ? lastNonZeroMasterBrightness : 204
            if syncEffect == .off {
                applyUnifiedEffect(.spectrum)
            }
            setUnifiedBrightness(target)
            flashStatus("全桌面雷蛇灯光已点亮 (\(Int(round(Double(target) / 255.0 * 100)))%)")
        }
    }

    func applyUnifiedEffect(_ effect: UnifiedChromaEffect) {
        syncEffect = effect
        let primary = syncPrimaryColor
        let secondary = syncBreathingRandom ? nil : syncSecondaryColor
        let random = syncBreathingRandom

        runHardwareTask(statusOK: "全设备光效已同步：\(effect.displayName)") {
            // 1. Mako X Speaker
            if self.syncIncludeMako && self.snapshot.isConnected {
                self.snapshot.chroma.primaryColor = primary
                self.snapshot.chroma.secondaryColor = self.syncSecondaryColor
                self.snapshot.chroma.breathingRandom = random
                switch effect {
                case .off:
                    self.stopSoftwareAnimation()
                    self.snapshot.chroma.mode = .off
                    _ = try? await self.client.send(MakoProtocol.setChromaOff())
                case .static:
                    self.stopSoftwareAnimation()
                    self.snapshot.chroma.mode = .static
                    _ = try? await self.client.send(MakoProtocol.setChromaStatic(color: primary))
                case .breathing:
                    self.stopSoftwareAnimation()
                    self.snapshot.chroma.mode = .breathing
                    _ = try? await self.client.send(MakoProtocol.setChromaBreathing(primary: primary, secondary: secondary, random: random))
                case .spectrum:
                    self.stopSoftwareAnimation()
                    self.snapshot.chroma.mode = .spectrum
                    _ = try? await self.client.send(MakoProtocol.setChromaSpectrum())
                case .wave:
                    self.setSoftwareEffect(.neonWave)
                case .razerPulse:
                    self.setSoftwareEffect(.razerPulse)
                }
            }

            // 2. Huntsman V3 Pro TKL 8KHz Keyboard
            if self.syncIncludeHuntsman && self.huntsman.isConnected {
                self.huntsman.primaryColor = primary
                let kbFx: Razer25ChromaEffect = {
                    switch effect {
                    case .off: return .off
                    case .static: return .static
                    case .breathing: return .breathing
                    case .spectrum: return .spectrum
                    case .wave: return .wave
                    case .razerPulse: return .breathing
                    }
                }()
                self.huntsman.chromaEffect = kbFx
                let kbPrimary = effect == .razerPulse ? MakoRGB.razerGreen : primary
                let kbSec = effect == .razerPulse ? nil : secondary
                let kbRand = effect == .razerPulse ? false : random
                try? await self.huntsmanDriver.applyChromaEffect(kbFx, primary: kbPrimary, secondary: kbSec, random: kbRand, waveDirection: self.huntsman.waveDirection)
            }

            // 3. Basilisk V3 Pro 35K Mouse
            if self.syncIncludeBasilisk && self.basilisk.isConnected {
                self.basilisk.primaryColor = primary
                let msFx: Razer25ChromaEffect = {
                    switch effect {
                    case .off: return .off
                    case .static: return .static
                    case .breathing: return .breathing
                    case .spectrum: return .spectrum
                    case .wave: return .wave
                    case .razerPulse: return .breathing
                    }
                }()
                self.basilisk.chromaEffect = msFx
                let msPrimary = effect == .razerPulse ? MakoRGB.razerGreen : primary
                let msSec = effect == .razerPulse ? nil : secondary
                let msRand = effect == .razerPulse ? false : random
                try? await self.basiliskDriver.applyChromaEffect(msFx, primary: msPrimary, secondary: msSec, random: msRand)
            }
        }
    }

    func applyFullDeskTheme(_ theme: FullDeskTheme) {
        syncPrimaryColor = theme.primary
        syncSecondaryColor = theme.secondary
        syncBreathingRandom = false
        syncMasterBrightness = theme.brightness
        if theme.brightness > 0 { lastNonZeroMasterBrightness = theme.brightness }
        syncEffect = theme.hardwareEffect

        runHardwareTask(statusOK: "全桌面主题已应用：\(theme.name)") {
            // Apply brightness across all synced devices
            if self.syncIncludeMako && self.snapshot.isConnected {
                self.snapshot.chroma.brightness = theme.brightness
                self.snapshot.chroma.zones = theme.makoZones
                _ = try? await self.client.send(MakoProtocol.setChromaBrightness(theme.brightness))
            }
            if self.syncIncludeHuntsman && self.huntsman.isConnected {
                self.huntsman.brightness = theme.brightness
                try? await self.huntsmanDriver.setBrightness(theme.brightness)
            }
            if self.syncIncludeBasilisk && self.basilisk.isConnected {
                self.basilisk.brightnessScroll = theme.brightness
                self.basilisk.brightnessLogo = theme.brightness
                self.basilisk.brightnessUnderglow = theme.brightness
                try? await self.basiliskDriver.setAllRegionsBrightness(theme.brightness)
            }

            // Apply effect / multi-zone palette
            if theme.id == "arctic_ice" || theme.id == "solar_flare" {
                if self.syncIncludeMako && self.snapshot.isConnected {
                    self.stopSoftwareAnimation()
                    self.snapshot.chroma.mode = .customFrame
                    self.previewZones = theme.makoZones
                    _ = try? await self.client.send(MakoProtocol.setChromaCustomMode())
                    _ = try? await self.client.send(MakoProtocol.setChromaCustomFrame(zones: theme.makoZones, expectResponse: true))
                }
                if self.syncIncludeHuntsman && self.huntsman.isConnected {
                    self.huntsman.chromaEffect = .breathing
                    self.huntsman.primaryColor = theme.primary
                    try? await self.huntsmanDriver.applyChromaEffect(.breathing, primary: theme.primary, secondary: theme.secondary, random: false)
                }
                if self.syncIncludeBasilisk && self.basilisk.isConnected {
                    self.basilisk.chromaEffect = .breathing
                    self.basilisk.primaryColor = theme.primary
                    try? await self.basiliskDriver.applyChromaEffect(.breathing, primary: theme.primary, secondary: theme.secondary, random: false)
                }
            } else {
                self.applyUnifiedEffect(theme.hardwareEffect)
            }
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
        runHardwareTask(statusOK: "键盘灯效已切换：\(effect.displayName)") {
            try await self.huntsmanDriver.applyChromaEffect(effect, primary: self.huntsman.primaryColor, waveDirection: self.huntsman.waveDirection)
        }
    }

    // MARK: - Seiren V3 Mini Controls

    private func startSeirenHardwareSync() {
        seirenPollTask?.cancel()
        seirenPollTask = Task { [weak self] in
            while !Task.isCancelled {
                let intervalNs: UInt64
                if let self {
                    intervalNs = (self.isMainWindowVisible && self.selectedTab == .seirenMic)
                        ? 2_500_000_000
                        : 5_000_000_000
                } else {
                    return
                }
                try? await Task.sleep(nanoseconds: intervalNs)
                guard let self, self.seiren.isConnected else { continue }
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
        }
    }

    func setZoneColor(index: Int, color: MakoRGB) {
        guard index >= 0 && index < 10 else { return }
        stopSoftwareAnimation()
        snapshot.chroma.zones[index] = color
        snapshot.chroma.mode = .customFrame
        previewZones = snapshot.chroma.zones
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
            return
        }
        snapshot.chroma.mode = .customFrame
        startSoftwareAnimation(effect)
        flashStatus("10 区流光引擎已启动：\(effect.displayName)")
    }

    private func startSoftwareAnimation(_ effect: MakoSoftwareChromaEffect) {
        animationTask?.cancel()
        updatePreviewTickerState()
        animationTask = Task { [weak self] in
            guard let self else { return }
            if self.snapshot.isConnected {
                _ = try? await self.client.send(MakoProtocol.setChromaCustomMode())
            }
            var t: Double = 0
            while !Task.isCancelled {
                let frame = Self.renderSoftwareFrame(effect: effect, time: t)
                if self.isMainWindowVisible && (self.selectedTab == .chromaSync || self.selectedTab == .makoSpeaker) {
                    self.previewZones = frame
                }
                if self.snapshot.isConnected {
                    _ = try? await self.client.send(
                        MakoProtocol.setChromaCustomFrame(zones: frame, expectResponse: false),
                        logPacket: false
                    )
                }
                t += 0.08
                try? await Task.sleep(nanoseconds: 65_000_000)
            }
        }
    }

    private func stopSoftwareAnimation() {
        animationTask?.cancel()
        animationTask = nil
        softwareEffect = .none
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

    static func renderSoftwareFrame(effect: MakoSoftwareChromaEffect, time: Double) -> [MakoRGB] {
        (0..<10).map { idx in
            let norm = Double(idx) / 9.0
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
                let pos = (sin(time * 2.2) + 1.0) * 4.5
                let dist = abs(Double(idx) - pos)
                let intensity = max(0.05, 1.0 - dist * 0.42)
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

            // Unified Chroma across all 3 RGB devices
            self.syncPrimaryColor = scene.primaryColor
            self.setUnifiedBrightness(scene.brightness)
            if scene.id == "night" {
                self.applyUnifiedEffect(.off)
            } else if scene.softwareEffect == .razerPulse {
                self.applyUnifiedEffect(.razerPulse)
            } else if scene.softwareEffect == .auroraFlow {
                self.applyUnifiedEffect(.wave)
            } else {
                self.applyUnifiedEffect(.static)
            }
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
