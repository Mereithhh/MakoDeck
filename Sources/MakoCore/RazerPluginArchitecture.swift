import Foundation

/// High-level device category for pluggable Razer hardware drivers.
public enum RazerDeviceCategory: String, CaseIterable, Codable, Sendable {
    case speaker = "Speaker"
    case microphone = "Microphone"
    case keyboard = "Keyboard"
    case mouse = "Mouse"
    case mousemat = "MouseMat"
    case headset = "Headset"
    case accessory = "Accessory"

    public var displayName: String {
        switch self {
        case .speaker: return "桌面音箱"
        case .microphone: return "麦克风"
        case .keyboard: return "键盘"
        case .mouse: return "鼠标"
        case .mousemat: return "发光鼠标垫"
        case .headset: return "耳机"
        case .accessory: return "外设"
        }
    }

    public var symbolName: String {
        switch self {
        case .speaker: return "hifispeaker.2.fill"
        case .microphone: return "mic.fill"
        case .keyboard: return "keyboard.fill"
        case .mouse: return "computermouse.fill"
        case .mousemat: return "rectangle.inset.filled"
        case .headset: return "headphones"
        case .accessory: return "cpu.fill"
        }
    }
}

/// Capabilities declared by a Razer device driver plugin.
public struct RazerDeviceCapabilities: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }

    public static let powerAndSleep  = RazerDeviceCapabilities(rawValue: 1 << 0)
    public static let chromaRGB      = RazerDeviceCapabilities(rawValue: 1 << 1)
    public static let equalizer10    = RazerDeviceCapabilities(rawValue: 1 << 2)
    public static let audioSource    = RazerDeviceCapabilities(rawValue: 1 << 3)
    public static let micHardware    = RazerDeviceCapabilities(rawValue: 1 << 4)
    public static let sampleRate     = RazerDeviceCapabilities(rawValue: 1 << 5)
    public static let rawInspector   = RazerDeviceCapabilities(rawValue: 1 << 6)
}

/// Wire framing family used by a Razer USB HID device.
public enum RazerWireFraming: String, Codable, Sendable {
    case audioReport7_64 = "Protocol 4.0 / Audio HID (Report ID 0x07, 64B)"
    case standardReport0_90 = "Protocol 2.5 / Standard HID (Report ID 0x00, 90B)"
}

/// Static descriptor that any community driver registers in `RazerDriverRegistry`.
public struct RazerDeviceDescriptor: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let vendorID: Int
    public let productID: Int
    public let category: RazerDeviceCategory
    public let framing: RazerWireFraming
    public let capabilities: RazerDeviceCapabilities
    public let reportID: UInt8
    public let reportLength: Int
    public let deviceTypeBits: UInt8
    public let isSupported: Bool

    public init(
        id: String,
        name: String,
        vendorID: Int = 0x1532,
        productID: Int,
        category: RazerDeviceCategory,
        framing: RazerWireFraming,
        capabilities: RazerDeviceCapabilities,
        reportID: UInt8,
        reportLength: Int,
        deviceTypeBits: UInt8,
        isSupported: Bool = true
    ) {
        self.id = id
        self.name = name
        self.vendorID = vendorID
        self.productID = productID
        self.category = category
        self.framing = framing
        self.capabilities = capabilities
        self.reportID = reportID
        self.reportLength = reportLength
        self.deviceTypeBits = deviceTypeBits
        self.isSupported = isSupported
    }

    public var vidPidHex: String {
        String(format: "%04X:%04X", vendorID, productID)
    }
}

/// Runtime info for any discovered Razer USB device (supported or community-extensible).
public struct DiscoveredRazerDevice: Identifiable, Equatable, Sendable {
    public let id: String // "\(pid)-\(locationID)"
    public let vendorID: Int
    public let productID: Int
    public let productName: String
    public let locationID: UInt32
    public let usagePage: Int
    public let usage: Int
    public let maxFeatureReportSize: Int
    public let descriptor: RazerDeviceDescriptor?

    public var isSupported: Bool { descriptor?.isSupported == true }
    public var displayName: String { descriptor?.name ?? productName }
    public var category: RazerDeviceCategory { descriptor?.category ?? Self.guessCategory(name: productName) }
    public var vidPidHex: String { String(format: "%04X:%04X", vendorID, productID) }

    private static func guessCategory(name: String) -> RazerDeviceCategory {
        let low = name.lowercased()
        if low.contains("mako") || low.contains("nommo") || low.contains("leviathan") { return .speaker }
        if low.contains("seiren") { return .microphone }
        if low.contains("huntsman") || low.contains("blackwidow") || low.contains("deathstalker") { return .keyboard }
        if low.contains("basilisk") || low.contains("viper") || low.contains("deathadder") || low.contains("naga") { return .mouse }
        if low.contains("firefly") || low.contains("goliathus") || low.contains("strider") { return .mousemat }
        if low.contains("kraken") || low.contains("blackshark") || low.contains("barracuda") { return .headset }
        return .accessory
    }
}

/// Protocol for pluggable hardware drivers. Add a new Razer device by conforming to this protocol
/// and registering its descriptor in `RazerDriverRegistry`.
public protocol RazerDeviceDriver: AnyObject {
    static var descriptor: RazerDeviceDescriptor { get }
}

/// Central pluggable registry of Razer device drivers.
public enum RazerDriverRegistry {
    public static let makoX = RazerDeviceDescriptor(
        id: "razer-mako-x",
        name: "Razer Mako X",
        productID: 0x05AD,
        category: .speaker,
        framing: .audioReport7_64,
        capabilities: [.powerAndSleep, .chromaRGB, .equalizer10, .audioSource, .rawInspector],
        reportID: 0x07,
        reportLength: 64,
        deviceTypeBits: 3
    )

    public static let seirenV3Mini = RazerDeviceDescriptor(
        id: "razer-seiren-v3-mini",
        name: "Razer Seiren V3 Mini",
        productID: 0x056A,
        category: .microphone,
        framing: .audioReport7_64,
        capabilities: [.micHardware, .sampleRate, .rawInspector],
        reportID: 0x07,
        reportLength: 64,
        deviceTypeBits: 3
    )

    public static let basiliskV3Pro35K = RazerDeviceDescriptor(
        id: "razer-basilisk-v3-pro-35k",
        name: "Razer Basilisk V3 Pro 35K",
        productID: 0x00CC,
        category: .mouse,
        framing: .standardReport0_90,
        capabilities: [.powerAndSleep, .chromaRGB, .rawInspector],
        reportID: 0x00,
        reportLength: 90,
        deviceTypeBits: 0
    )

    public static let basiliskV3Pro35KDongle = RazerDeviceDescriptor(
        id: "razer-basilisk-v3-pro-35k-dongle",
        name: "Razer Basilisk V3 Pro 35K (2.4GHz)",
        productID: 0x00CD,
        category: .mouse,
        framing: .standardReport0_90,
        capabilities: [.powerAndSleep, .chromaRGB, .rawInspector],
        reportID: 0x00,
        reportLength: 90,
        deviceTypeBits: 0
    )

    public static let huntsmanV3ProTKL8K = RazerDeviceDescriptor(
        id: "razer-huntsman-v3-pro-tkl-8k",
        name: "Razer Huntsman V3 Pro TKL 8KHz",
        productID: 0x02D0,
        category: .keyboard,
        framing: .standardReport0_90,
        capabilities: [.chromaRGB, .rawInspector],
        reportID: 0x00,
        reportLength: 90,
        deviceTypeBits: 0
    )

    public static let fireflyV2Pro = RazerDeviceDescriptor(
        id: "razer-firefly-v2-pro",
        name: "Razer Firefly V2 Pro",
        productID: 0x0C08,
        category: .mousemat,
        framing: .standardReport0_90,
        capabilities: [.chromaRGB, .rawInspector],
        reportID: 0x00,
        reportLength: 90,
        deviceTypeBits: 0
    )

    /// Register all built-in drivers here. Community plugins append their descriptor to this list.
    public static let builtInDrivers: [RazerDeviceDescriptor] = [
        makoX,
        seirenV3Mini,
        basiliskV3Pro35K,
        basiliskV3Pro35KDongle,
        huntsmanV3ProTKL8K,
        fireflyV2Pro
    ]

    public static func descriptor(forVendorID vid: Int, productID pid: Int) -> RazerDeviceDescriptor? {
        builtInDrivers.first { $0.vendorID == vid && $0.productID == pid }
    }
}
