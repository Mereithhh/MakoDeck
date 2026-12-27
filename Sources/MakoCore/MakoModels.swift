import Foundation

public struct MakoRGB: Equatable, Hashable, Codable, Sendable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8

    public init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }

    public init(hex: UInt32) {
        self.r = UInt8((hex >> 16) & 0xFF)
        self.g = UInt8((hex >> 8) & 0xFF)
        self.b = UInt8(hex & 0xFF)
    }

    public var hexString: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }

    public static let razerGreen   = MakoRGB(r: 0x44, g: 0xD6, b: 0x2C)
    public static let cyanNeon     = MakoRGB(r: 0x00, g: 0xF0, b: 0xFF)
    public static let cyberCyan    = cyanNeon
    public static let magenta      = MakoRGB(r: 0xFF, g: 0x00, b: 0xAA)
    public static let fireOrange   = MakoRGB(r: 0xFF, g: 0x48, b: 0x00)
    public static let electricBlue = MakoRGB(r: 0x1A, g: 0x75, b: 0xFF)
    public static let off          = MakoRGB(r: 0x00, g: 0x00, b: 0x00)
    public static let white        = MakoRGB(r: 0xFF, g: 0xFF, b: 0xFF)
}

public enum MakoAudioSource: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case usb = 4
    case bluetooth = 3
    case auxIn = 2

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .usb: return "USB-C"
        case .bluetooth: return "Bluetooth 5.3"
        case .auxIn: return "AUX 3.5mm"
        }
    }

    public var shortName: String {
        switch self {
        case .usb: return "USB"
        case .bluetooth: return "BT"
        case .auxIn: return "AUX"
        }
    }

    public var symbolName: String {
        switch self {
        case .usb: return "cable.connector"
        case .bluetooth: return "dot.radiowaves.left.and.right"
        case .auxIn: return "waveform.path"
        }
    }
}

public enum MakoPCPowerStatus: UInt8, Codable, Sendable {
    case notConnected = 0
    case usb5V500mA = 1
    case usb5V3A = 2

    public var label: String {
        switch self {
        case .notConnected: return "未连接"
        case .usb5V500mA: return "USB 5V / 0.5A"
        case .usb5V3A: return "USB-C 5V / 3A (15W)"
        }
    }
}

public enum MakoPDPowerStatus: UInt8, Codable, Sendable {
    case none = 0
    case pd45W = 1
    case pd30W = 2
    case pd15W15V = 3
    case pd15W5V = 4
    case pd18W12V = 5
    case pd18W9V = 6
    case pd5W12V = 7
    case pd5W9V = 8
    case pd5W5V = 9

    public var label: String {
        switch self {
        case .none: return "未接 PD 电源 (限 15W RMS)"
        case .pd45W: return "PD 45W+ 满血供电 (30W RMS)"
        case .pd30W: return "PD 30W 供电"
        case .pd15W15V: return "PD 15W (15V)"
        case .pd15W5V: return "PD 15W (5V)"
        case .pd18W12V: return "PD 18W (12V)"
        case .pd18W9V: return "PD 18W (9V)"
        case .pd5W12V: return "PD 5W (12V)"
        case .pd5W9V: return "PD 5W (9V)"
        case .pd5W5V: return "PD 5W (5V)"
        }
    }

    public var isFullPower: Bool {
        self == .pd45W
    }

    public var isUnderPowered: Bool {
        self != .pd45W && self != .pd30W
    }

    public var maxRMSWatts: Int {
        switch self {
        case .pd45W: return 30
        case .pd30W: return 24
        default: return 15
        }
    }
}

public struct MakoPowerStatus: Equatable, Codable, Sendable {
    public var pcStatus: MakoPCPowerStatus
    public var pdStatus: MakoPDPowerStatus

    public init(pcStatus: MakoPCPowerStatus = .notConnected, pdStatus: MakoPDPowerStatus = .none) {
        self.pcStatus = pcStatus
        self.pdStatus = pdStatus
    }
}

public struct MakoAudioIOStatus: Equatable, Codable, Sendable {
    public var headphone: Bool
    public var usb: Bool
    public var auxIn: Bool
    public var spdifIn: Bool
    public var bluetooth: Bool

    public init(headphone: Bool = false, usb: Bool = false, auxIn: Bool = false, spdifIn: Bool = false, bluetooth: Bool = false) {
        self.headphone = headphone
        self.usb = usb
        self.auxIn = auxIn
        self.spdifIn = spdifIn
        self.bluetooth = bluetooth
    }
}

public enum MakoEQPreset: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case `default` = 0
    case game = 1
    case music = 2
    case movie = 3
    case custom = 16

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .default: return "Default 均衡"
        case .game: return "Game 电竞"
        case .music: return "Music 音乐"
        case .movie: return "Movie 影院"
        case .custom: return "Custom 自定义"
        }
    }

    public var shortName: String {
        switch self {
        case .default: return "Default"
        case .game: return "Game"
        case .music: return "Music"
        case .movie: return "Movie"
        case .custom: return "Custom"
        }
    }

    public var defaultBands: [Int] {
        switch self {
        case .default: return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        case .game:    return [-4, -4, -2, -1, 2, 2, 2, 2, 1, 1]
        case .music:   return [0, 3, 1, -2, -1, 1, 2, 1, 0, 1]
        case .movie:   return [1, 3, 3, 1, -2, -3, -1, 2, 3, 1]
        case .custom:  return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        }
    }
}

public struct MakoEQCurveTemplate: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let subtitle: String
    public let bands: [Int]

    public static let frequencyLabels = ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]

    public static let builtInTemplates: [MakoEQCurveTemplate] = [
        .init(id: "bass_boost", name: "重低音增强", subtitle: "Bass Boost", bands: [6, 5, 4, 2, 0, 0, 0, 1, 2, 2]),
        .init(id: "night_voice", name: "深夜人声", subtitle: "压低低频、突出对白", bands: [-5, -4, -2, 0, 3, 4, 3, 2, 0, -2]),
        .init(id: "apex", name: "Apex Legends", subtitle: "Razer 电竞调音", bands: [-1, 0, 0, 0, -1, 0, 2, 3, 2, 3]),
        .init(id: "cs2", name: "CS2 / CSGO", subtitle: "脚步声增强", bands: [-5, -4, 3, 5, 3, -2, 1, 5, 4, -4]),
        .init(id: "valorant", name: "Valorant", subtitle: "精准定位", bands: [0, 0, 0, 0, 0, 1, 4, 4, 4, -3]),
        .init(id: "cod", name: "Call of Duty", subtitle: "低中频强化", bands: [2, 0, 5, 0, 0, 0, -5, -5, -5, -5]),
        .init(id: "fortnite", name: "Fortnite", subtitle: "清晰开阔", bands: [-4, 5, 5, 3, -2, 3, 4, 4, -1, 4]),
        .init(id: "v_shape", name: "Hi-Fi V-Shape", subtitle: "两头翘动态感", bands: [4, 3, 1, -1, -2, -1, 1, 3, 4, 3])
    ]
}

public enum MakoHardwareChromaMode: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case off = 0
    case `static` = 1
    case breathing = 2
    case spectrum = 3
    case customFrame = 8

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .off: return "关闭灯光"
        case .static: return "静态纯色"
        case .breathing: return "呼吸灯效"
        case .spectrum: return "光谱循环"
        case .customFrame: return "10 区自定义"
        }
    }

    public var symbolName: String {
        switch self {
        case .off: return "lightbulb.slash"
        case .static: return "circle.fill"
        case .breathing: return "aqi.medium"
        case .spectrum: return "rainbow"
        case .customFrame: return "slider.horizontal.below.square.filled.and.square"
        }
    }
}

public enum MakoSoftwareChromaEffect: String, CaseIterable, Identifiable, Codable, Sendable {
    case none = "none"
    case razerPulse = "razer_pulse"
    case neonWave = "neon_wave"
    case cyberScanner = "cyber_scanner"
    case fireEmbers = "fire_embers"
    case auroraFlow = "aurora_flow"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: return "关闭动画"
        case .razerPulse: return "雷蛇酸绿脉冲"
        case .neonWave: return "赛博虹彩波浪"
        case .cyberScanner: return "骑士雷达扫描"
        case .fireEmbers: return "熔岩火焰律动"
        case .auroraFlow: return "北极极光流彩"
        }
    }
}

public struct MakoChromaState: Equatable, Codable, Sendable {
    public var mode: MakoHardwareChromaMode
    public var brightness: UInt8 // 0..255
    public var primaryColor: MakoRGB
    public var secondaryColor: MakoRGB
    public var breathingRandom: Bool
    public var zones: [MakoRGB] // 10 underglow zones

    public init(
        mode: MakoHardwareChromaMode = .spectrum,
        brightness: UInt8 = 178,
        primaryColor: MakoRGB = .razerGreen,
        secondaryColor: MakoRGB = .cyanNeon,
        breathingRandom: Bool = false,
        zones: [MakoRGB] = Array(repeating: .razerGreen, count: 10)
    ) {
        self.mode = mode
        self.brightness = brightness
        self.primaryColor = primaryColor
        self.secondaryColor = secondaryColor
        self.breathingRandom = breathingRandom
        self.zones = zones.count == 10 ? zones : Array(repeating: .razerGreen, count: 10)
    }

    public var brightnessPercent: Int {
        Int(round(Double(brightness) / 255.0 * 100.0))
    }
}

public struct MakoDeviceSnapshot: Equatable, Sendable {
    public var isConnected: Bool = false
    public var productName: String = "Razer Mako X"
    public var firmwareVersion: String = "—"
    public var serialNumber: String = "—"
    public var locationID: UInt32 = 0
    public var autoSleepEnabled: Bool = false
    public var sleepTimeoutSeconds: Int = 900
    public var powerStatus: MakoPowerStatus = .init()
    public var audioSource: MakoAudioSource = .usb
    public var audioIOStatus: MakoAudioIOStatus = .init()
    public var eqPreset: MakoEQPreset = .default
    public var eqBands: [Int] = Array(repeating: 0, count: 10)
    public var chroma: MakoChromaState = .init()

    public init() {}
}

public struct MakoPacketLogEntry: Identifiable, Sendable {
    public let id = UUID()
    public let timestamp: Date
    public let label: String
    public let commandClass: UInt8
    public let commandID: UInt8
    public let status: UInt8
    public let durationMs: Double
    public let txHex: String
    public let rxHex: String

    public var isSuccess: Bool { status == 0x02 }

    public var statusName: String {
        switch status {
        case 0x00: return "NEW"
        case 0x01: return "BUSY"
        case 0x02: return "OK"
        case 0x03: return "FAIL"
        case 0x04: return "TIMEOUT"
        case 0x05: return "UNSUP"
        default:   return String(format: "0x%02X", status)
        }
    }
}
