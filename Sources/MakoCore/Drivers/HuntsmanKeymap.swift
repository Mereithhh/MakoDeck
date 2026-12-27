import Foundation

// MARK: - Device Mode & Keymap Layers

public enum HuntsmanDeviceMode: UInt8, Equatable, Sendable {
    case normal = 0x00
    case factory = 0x02
    case driver = 0x03

    public var displayName: String {
        switch self {
        case .normal:  return "板载硬件模式 (Normal)"
        case .factory: return "工程模式 (Factory)"
        case .driver:  return "Synapse 驱动劫持模式 (Driver)"
        }
    }

    public var isOnboardHardware: Bool { self == .normal }
}

public enum HuntsmanKeyLayer: UInt8, CaseIterable, Identifiable, Sendable {
    case normal = 0x00
    case hypershift = 0x01

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .normal:     return "默认层 (Normal)"
        case .hypershift: return "Fn 组合层 (Hypershift)"
        }
    }
}

// MARK: - Modifier Bitmask (Protocol 2.5 fnId=0x02 byte 0)

public struct HuntsmanModifiers: OptionSet, Hashable, Codable, Sendable {
    public let rawValue: UInt8
    public init(rawValue: UInt8) { self.rawValue = rawValue }

    public static let leftCtrl   = HuntsmanModifiers(rawValue: 0x01)
    public static let leftShift  = HuntsmanModifiers(rawValue: 0x02)
    public static let leftAlt    = HuntsmanModifiers(rawValue: 0x04)
    public static let leftGUI    = HuntsmanModifiers(rawValue: 0x08)
    public static let rightCtrl  = HuntsmanModifiers(rawValue: 0x10)
    public static let rightShift = HuntsmanModifiers(rawValue: 0x20)
    public static let rightAlt   = HuntsmanModifiers(rawValue: 0x40)
    public static let rightGUI   = HuntsmanModifiers(rawValue: 0x80)

    public var symbolSummary: String {
        var parts: [String] = []
        if contains(.leftCtrl) || contains(.rightCtrl)   { parts.append("⌃") }
        if contains(.leftAlt) || contains(.rightAlt)     { parts.append("⌥") }
        if contains(.leftShift) || contains(.rightShift) { parts.append("⇧") }
        if contains(.leftGUI) || contains(.rightGUI)     { parts.append("⌘") }
        return parts.joined()
    }
}

// MARK: - Consumer Media / System Usages (Protocol 2.5 fnId=0x0A, big-endian UInt16)

public enum HuntsmanMediaUsage: UInt16, CaseIterable, Identifiable, Sendable {
    case volumeUp       = 0x00E9
    case volumeDown     = 0x00EA
    case muteVolume     = 0x00E2
    case playPause      = 0x00CD
    case nextTrack      = 0x00B5
    case previousTrack  = 0x00B6
    case mediaStop      = 0x00B7
    case brightnessUp   = 0x006F
    case brightnessDown = 0x0070
    case spotlight      = 0x0221
    case cycleApps      = 0x029F
    case eject          = 0x00B8

    public var id: UInt16 { rawValue }

    public var displayName: String {
        switch self {
        case .volumeUp:       return "音量 +"
        case .volumeDown:     return "音量 -"
        case .muteVolume:     return "静音切换"
        case .playPause:      return "播放 / 暂停"
        case .nextTrack:      return "下一曲"
        case .previousTrack:  return "上一曲"
        case .mediaStop:      return "停止播放"
        case .brightnessUp:   return "屏幕亮度 +"
        case .brightnessDown: return "屏幕亮度 -"
        case .spotlight:      return "聚焦搜索 (Spotlight)"
        case .cycleApps:      return "切换应用 (Cycle Apps)"
        case .eject:          return "弹出 (Eject)"
        }
    }

    public var shortBadge: String {
        switch self {
        case .volumeUp:       return "VOL+"
        case .volumeDown:     return "VOL-"
        case .muteVolume:     return "MUTE"
        case .playPause:      return "PLAY"
        case .nextTrack:      return "NEXT"
        case .previousTrack:  return "PREV"
        case .mediaStop:      return "STOP"
        case .brightnessUp:   return "BRI+"
        case .brightnessDown: return "BRI-"
        case .spotlight:      return "SPOT"
        case .cycleApps:      return "APPS"
        case .eject:          return "EJCT"
        }
    }
}

// MARK: - Mouse Button Codes (Protocol 2.5 fnId=0x01)

public enum HuntsmanMouseAction: UInt8, CaseIterable, Identifiable, Sendable {
    case leftClick   = 1
    case rightClick  = 2
    case middleClick = 3
    case back        = 4
    case forward     = 5
    case scrollUp    = 9
    case scrollDown  = 10
    case scrollLeft  = 104
    case scrollRight = 105

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .leftClick:   return "鼠标左键"
        case .rightClick:  return "鼠标右键"
        case .middleClick: return "鼠标中键"
        case .back:        return "鼠标后退 (Side 4)"
        case .forward:     return "鼠标前进 (Side 5)"
        case .scrollUp:    return "滚轮向上滚动"
        case .scrollDown:  return "滚轮向下滚动"
        case .scrollLeft:  return "滚轮向左滚动"
        case .scrollRight: return "滚轮向右滚动"
        }
    }

    public var shortBadge: String {
        switch self {
        case .leftClick:   return "LMB"
        case .rightClick:  return "RMB"
        case .middleClick: return "MMB"
        case .back:        return "MB4"
        case .forward:     return "MB5"
        case .scrollUp:    return "SCR↑"
        case .scrollDown:  return "SCR↓"
        case .scrollLeft:  return "SCR←"
        case .scrollRight: return "SCR→"
        }
    }
}

// MARK: - Razer Special Function Codes (Protocol 2.5 fnId=0x11)

public enum HuntsmanRazerSpecial: UInt8, CaseIterable, Identifiable, Sendable {
    case hypershiftFn     = 0x01
    case actuationMode    = 112
    case rapidTriggerMode = 113
    case snapTapToggle    = 117
    case micMute          = 216
    case dedicatedA       = 0xF5
    case dedicatedB       = 0xF6
    case dedicatedC       = 0xF7

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .hypershiftFn:     return "Fn / Hypershift 切层"
        case .actuationMode:    return "触发行程快调模式"
        case .rapidTriggerMode: return "Rapid Trigger 快调"
        case .snapTapToggle:    return "Snap Tap 急停开关"
        case .micMute:          return "系统麦克风静音"
        case .dedicatedA:       return "雷蛇默认快捷键 A (0xF5)"
        case .dedicatedB:       return "雷蛇默认快捷键 B (0xF6)"
        case .dedicatedC:       return "雷蛇默认快捷键 C (0xF7)"
        }
    }

    public var shortBadge: String {
        switch self {
        case .hypershiftFn:     return "FN"
        case .actuationMode:    return "ACT"
        case .rapidTriggerMode: return "RT"
        case .snapTapToggle:    return "SNAP"
        case .micMute:          return "MIC"
        case .dedicatedA:       return "RZ-A"
        case .dedicatedB:       return "RZ-B"
        case .dedicatedC:       return "RZ-C"
        }
    }
}

// MARK: - Unified Hardware Key Action (Bidirectional Protocol 2.5 Codec)

public enum HuntsmanKeyAction: Equatable, Hashable, Sendable {
    case disabled
    case keyCode(modifiers: HuntsmanModifiers, hidKey: UInt8)
    case mediaKey(usage: UInt16)
    case mouseButton(buttonId: UInt8)
    case doubleClick
    case systemPower(code: UInt8)
    case razerSpecial(code: UInt8)
    case raw(fnId: UInt8, data: [UInt8])

    /// Protocol 2.5 (fnId, dataSize, dataBytes)
    public func encode() -> (fnId: UInt8, dataSize: UInt8, data: [UInt8]) {
        switch self {
        case .disabled:
            return (0x00, 0, [])
        case .keyCode(let mods, let hidKey):
            return (0x02, 2, [mods.rawValue, hidKey])
        case .mediaKey(let usage):
            return (0x0A, 2, [UInt8((usage >> 8) & 0xFF), UInt8(usage & 0xFF)])
        case .mouseButton(let buttonId):
            return (0x01, 1, [buttonId])
        case .doubleClick:
            return (0x0B, 1, [0x01])
        case .systemPower(let code):
            return (0x09, 1, [code])
        case .razerSpecial(let code):
            return (0x11, 1, [code])
        case .raw(let fnId, let bytes):
            let clipped = Array(bytes.prefix(5))
            return (fnId, UInt8(clipped.count), clipped)
        }
    }

    public static func decode(fnId: UInt8, dataSize: UInt8, data: [UInt8]) -> HuntsmanKeyAction {
        let sz = min(Int(dataSize), data.count)
        let slice = Array(data.prefix(sz))
        switch fnId {
        case 0x00:
            return .disabled
        case 0x01 where sz >= 1:
            return .mouseButton(buttonId: slice[0])
        case 0x02 where sz >= 2:
            return .keyCode(modifiers: HuntsmanModifiers(rawValue: slice[0]), hidKey: slice[1])
        case 0x09 where sz >= 1:
            return .systemPower(code: slice[0])
        case 0x0A where sz >= 2:
            let usage = (UInt16(slice[0]) << 8) | UInt16(slice[1])
            return .mediaKey(usage: usage)
        case 0x0B:
            return .doubleClick
        case 0x11 where sz >= 1:
            return .razerSpecial(code: slice[0])
        default:
            return .raw(fnId: fnId, data: slice)
        }
    }

    public var displayName: String {
        switch self {
        case .disabled:
            return "已禁用 (OFF)"
        case .keyCode(let mods, let hidKey):
            if hidKey == 0 && !mods.isEmpty {
                return Self.standaloneModifierName(mods)
            }
            let keyName = HuntsmanHIDKeyCatalog.name(for: hidKey)
            return mods.isEmpty ? keyName : "\(mods.symbolSummary)\(keyName)"
        case .mediaKey(let usage):
            if let known = HuntsmanMediaUsage(rawValue: usage) {
                return known.displayName
            }
            return String(format: "媒体键 0x%04X", usage)
        case .mouseButton(let buttonId):
            if let known = HuntsmanMouseAction(rawValue: buttonId) {
                return known.displayName
            }
            return "鼠标按键 #\(buttonId)"
        case .doubleClick:
            return "鼠标左键双击"
        case .systemPower(let code):
            switch code {
            case 129: return "系统关机"
            case 130: return "系统休眠"
            case 131: return "系统唤醒"
            default:  return "电源键 #\(code)"
            }
        case .razerSpecial(let code):
            if let known = HuntsmanRazerSpecial(rawValue: code) {
                return known.displayName
            }
            return String(format: "雷蛇功能 0x%02X", code)
        case .raw(let fnId, let data):
            let hex = data.map { String(format: "%02X", $0) }.joined(separator: " ")
            return String(format: "原生 0x%02X [%@]", fnId, hex)
        }
    }

    public var shortBadge: String {
        switch self {
        case .disabled:
            return "OFF"
        case .keyCode(let mods, let hidKey):
            if hidKey == 0 && !mods.isEmpty {
                return mods.symbolSummary
            }
            let keyShort = HuntsmanHIDKeyCatalog.shortLabel(for: hidKey)
            return mods.isEmpty ? keyShort : "\(mods.symbolSummary)\(keyShort)"
        case .mediaKey(let usage):
            return HuntsmanMediaUsage(rawValue: usage)?.shortBadge ?? String(format: "M:%02X", usage & 0xFF)
        case .mouseButton(let buttonId):
            return HuntsmanMouseAction(rawValue: buttonId)?.shortBadge ?? "M\(buttonId)"
        case .doubleClick:
            return "2xLMB"
        case .systemPower(let code):
            return code == 130 ? "SLEEP" : "PWR"
        case .razerSpecial(let code):
            return HuntsmanRazerSpecial(rawValue: code)?.shortBadge ?? String(format: "RZ:%02X", code)
        case .raw(let fnId, _):
            return String(format: "0x%02X", fnId)
        }
    }

    private static func standaloneModifierName(_ mods: HuntsmanModifiers) -> String {
        switch mods {
        case .leftCtrl:   return "Left Control (⌃)"
        case .leftShift:  return "Left Shift (⇧)"
        case .leftAlt:    return "Left Option / Alt (⌥)"
        case .leftGUI:    return "Left Command / Win (⌘)"
        case .rightCtrl:  return "Right Control (⌃)"
        case .rightShift: return "Right Shift (⇧)"
        case .rightAlt:   return "Right Option / Alt (⌥)"
        case .rightGUI:   return "Right Command / Win (⌘)"
        default:          return mods.symbolSummary
        }
    }
}

// MARK: - Hardware Assignment & Analog Optical Settings

public struct HuntsmanKeyAssignment: Equatable, Sendable {
    public var profileId: UInt8
    public var keyId: UInt8
    public var layer: HuntsmanKeyLayer
    public var thresholdL: UInt8
    public var thresholdH: UInt8
    public var action: HuntsmanKeyAction

    public init(
        profileId: UInt8,
        keyId: UInt8,
        layer: HuntsmanKeyLayer = .normal,
        thresholdL: UInt8 = 0x7F,
        thresholdH: UInt8 = 0x79,
        action: HuntsmanKeyAction
    ) {
        self.profileId = profileId
        self.keyId = keyId
        self.layer = layer
        self.thresholdL = thresholdL
        self.thresholdH = thresholdH
        self.action = action
    }
}

public struct HuntsmanAnalogKeyTuning: Equatable, Sendable {
    public var keyId: UInt8
    /// Actuation point in millimeters (0.1 ... 4.0 mm). Firmware scale: 16380 per 1.0 mm.
    public var actuationMm: Double
    public var rapidTriggerEnabled: Bool
    /// Rapid Trigger release sensitivity in mm (0.1 ... 1.0 mm).
    public var rapidTriggerUpMm: Double
    /// Rapid Trigger press sensitivity in mm (0.1 ... 1.0 mm).
    public var rapidTriggerDownMm: Double

    public static let unitsPerMm: Double = 16380.0

    public init(
        keyId: UInt8,
        actuationMm: Double = 2.0,
        rapidTriggerEnabled: Bool = false,
        rapidTriggerUpMm: Double = 0.3,
        rapidTriggerDownMm: Double = 0.3
    ) {
        self.keyId = keyId
        self.actuationMm = actuationMm
        self.rapidTriggerEnabled = rapidTriggerEnabled
        self.rapidTriggerUpMm = rapidTriggerUpMm
        self.rapidTriggerDownMm = rapidTriggerDownMm
    }

    public static func mmToFirmware(_ mm: Double) -> UInt16 {
        let clamped = max(0.1, min(4.0, mm))
        return UInt16(round(clamped * unitsPerMm))
    }

    public static func firmwareToMm(_ raw: UInt16) -> Double {
        let val = Double(raw) / unitsPerMm
        return (val * 10.0).rounded() / 10.0
    }
}

// MARK: - USB HID Keycode Catalog (Usage Page 0x07)

public struct HuntsmanHIDKeyOption: Identifiable, Hashable, Sendable {
    public let id: UInt8
    public let name: String
    public let shortLabel: String
    public let category: String

    public init(_ code: UInt8, _ name: String, short: String? = nil, category: String) {
        self.id = code
        self.name = name
        self.shortLabel = short ?? name
        self.category = category
    }
}

public enum HuntsmanHIDKeyCatalog {
    public static let allKeys: [HuntsmanHIDKeyOption] = [
        // Letters A-Z
        .init(0x04, "A", category: "字母"), .init(0x05, "B", category: "字母"),
        .init(0x06, "C", category: "字母"), .init(0x07, "D", category: "字母"),
        .init(0x08, "E", category: "字母"), .init(0x09, "F", category: "字母"),
        .init(0x0A, "G", category: "字母"), .init(0x0B, "H", category: "字母"),
        .init(0x0C, "I", category: "字母"), .init(0x0D, "J", category: "字母"),
        .init(0x0E, "K", category: "字母"), .init(0x0F, "L", category: "字母"),
        .init(0x10, "M", category: "字母"), .init(0x11, "N", category: "字母"),
        .init(0x12, "O", category: "字母"), .init(0x13, "P", category: "字母"),
        .init(0x14, "Q", category: "字母"), .init(0x15, "R", category: "字母"),
        .init(0x16, "S", category: "字母"), .init(0x17, "T", category: "字母"),
        .init(0x18, "U", category: "字母"), .init(0x19, "V", category: "字母"),
        .init(0x1A, "W", category: "字母"), .init(0x1B, "X", category: "字母"),
        .init(0x1C, "Y", category: "字母"), .init(0x1D, "Z", category: "字母"),
        // Numbers 1-0
        .init(0x1E, "1", category: "数字与符号"), .init(0x1F, "2", category: "数字与符号"),
        .init(0x20, "3", category: "数字与符号"), .init(0x21, "4", category: "数字与符号"),
        .init(0x22, "5", category: "数字与符号"), .init(0x23, "6", category: "数字与符号"),
        .init(0x24, "7", category: "数字与符号"), .init(0x25, "8", category: "数字与符号"),
        .init(0x26, "9", category: "数字与符号"), .init(0x27, "0", category: "数字与符号"),
        .init(0x2D, "-", category: "数字与符号"), .init(0x2E, "=", category: "数字与符号"),
        .init(0x2F, "[", category: "数字与符号"), .init(0x30, "]", category: "数字与符号"),
        .init(0x31, "\\", category: "数字与符号"), .init(0x33, ";", category: "数字与符号"),
        .init(0x34, "'", category: "数字与符号"), .init(0x35, "`", category: "数字与符号"),
        .init(0x36, ",", category: "数字与符号"), .init(0x37, ".", category: "数字与符号"),
        .init(0x38, "/", category: "数字与符号"),
        // Control & Editing
        .init(0x28, "Enter", short: "RET", category: "控制与编辑"),
        .init(0x29, "Escape", short: "ESC", category: "控制与编辑"),
        .init(0x2A, "Backspace", short: "BKSP", category: "控制与编辑"),
        .init(0x2B, "Tab", short: "TAB", category: "控制与编辑"),
        .init(0x2C, "Space", short: "SPC", category: "控制与编辑"),
        .init(0x39, "Caps Lock", short: "CAPS", category: "控制与编辑"),
        .init(0x49, "Insert", short: "INS", category: "控制与编辑"),
        .init(0x4A, "Home", short: "HOME", category: "控制与编辑"),
        .init(0x4B, "Page Up", short: "PGUP", category: "控制与编辑"),
        .init(0x4C, "Delete", short: "DEL", category: "控制与编辑"),
        .init(0x4D, "End", short: "END", category: "控制与编辑"),
        .init(0x4E, "Page Down", short: "PGDN", category: "控制与编辑"),
        .init(0x4F, "Right Arrow", short: "→", category: "控制与编辑"),
        .init(0x50, "Left Arrow", short: "←", category: "控制与编辑"),
        .init(0x51, "Down Arrow", short: "↓", category: "控制与编辑"),
        .init(0x52, "Up Arrow", short: "↑", category: "控制与编辑"),
        .init(0x46, "Print Screen", short: "PRTS", category: "控制与编辑"),
        .init(0x47, "Scroll Lock", short: "SCRL", category: "控制与编辑"),
        .init(0x48, "Pause", short: "PAUS", category: "控制与编辑"),
        .init(0x65, "Menu / App", short: "MENU", category: "控制与编辑"),
        // Function Keys F1-F20
        .init(0x3A, "F1", category: "功能键"), .init(0x3B, "F2", category: "功能键"),
        .init(0x3C, "F3", category: "功能键"), .init(0x3D, "F4", category: "功能键"),
        .init(0x3E, "F5", category: "功能键"), .init(0x3F, "F6", category: "功能键"),
        .init(0x40, "F7", category: "功能键"), .init(0x41, "F8", category: "功能键"),
        .init(0x42, "F9", category: "功能键"), .init(0x43, "F10", category: "功能键"),
        .init(0x44, "F11", category: "功能键"), .init(0x45, "F12", category: "功能键"),
        .init(0x68, "F13", category: "功能键"), .init(0x69, "F14", category: "功能键"),
        .init(0x6A, "F15", category: "功能键"), .init(0x6B, "F16", category: "功能键"),
        .init(0x6C, "F17", category: "功能键"), .init(0x6D, "F18", category: "功能键"),
        .init(0x6E, "F19", category: "功能键"), .init(0x6F, "F20", category: "功能键")
    ]

    private static let byCode: [UInt8: HuntsmanHIDKeyOption] = Dictionary(uniqueKeysWithValues: allKeys.map { ($0.id, $0) })

    public static func name(for code: UInt8) -> String {
        byCode[code]?.name ?? String(format: "HID 0x%02X", code)
    }

    public static func shortLabel(for code: UInt8) -> String {
        byCode[code]?.shortLabel ?? String(format: "%02X", code)
    }
}

// MARK: - Physical Huntsman V3 Pro TKL 8KHz Key Catalog (Verified Live via 0x02/0x8F & 0x02/0x92)

public struct HuntsmanPhysicalKey: Identifiable, Hashable, Sendable {
    public let id: UInt8 // firmware keyId
    public let label: String
    public let detailName: String
    public let widthUnits: Double
    public let defaultAction: HuntsmanKeyAction
    public let isAnalogOptical: Bool

    public init(
        keyId: UInt8,
        label: String,
        detailName: String? = nil,
        widthUnits: Double = 1.0,
        defaultAction: HuntsmanKeyAction,
        isAnalogOptical: Bool = true
    ) {
        self.id = keyId
        self.label = label
        self.detailName = detailName ?? label
        self.widthUnits = widthUnits
        self.defaultAction = defaultAction
        self.isAnalogOptical = isAnalogOptical
    }
}

public enum HuntsmanTKLKeyCatalog {
    // Top-right digital dial & dedicated control buttons (Verified live on Huntsman V3 Pro TKL 8KHz)
    public static let dialControls: [HuntsmanPhysicalKey] = [
        .init(keyId: 204, label: "滚轮 ↑", detailName: "数字滚轮 · 上旋 (Dial Up)", widthUnits: 1.5, defaultAction: .mediaKey(usage: HuntsmanMediaUsage.volumeUp.rawValue), isAnalogOptical: false),
        .init(keyId: 206, label: "滚轮 ↓", detailName: "数字滚轮 · 下旋 (Dial Down)", widthUnits: 1.5, defaultAction: .mediaKey(usage: HuntsmanMediaUsage.volumeDown.rawValue), isAnalogOptical: false),
        .init(keyId: 200, label: "滚轮按压", detailName: "数字滚轮 · 按压 (Dial Click)", widthUnits: 1.5, defaultAction: .mediaKey(usage: HuntsmanMediaUsage.muteVolume.rawValue), isAnalogOptical: false)
    ]

    public static let topRightButtons: [HuntsmanPhysicalKey] = [
        .init(keyId: 205, label: "媒体键 1x", detailName: "右上媒体按钮 · 单击", widthUnits: 1.5, defaultAction: .mediaKey(usage: HuntsmanMediaUsage.playPause.rawValue), isAnalogOptical: false),
        .init(keyId: 202, label: "媒体键 2x", detailName: "右上媒体按钮 · 双击", widthUnits: 1.5, defaultAction: .mediaKey(usage: HuntsmanMediaUsage.nextTrack.rawValue), isAnalogOptical: false),
        .init(keyId: 201, label: "媒体键 3x", detailName: "右上媒体按钮 · 三击", widthUnits: 1.5, defaultAction: .mediaKey(usage: HuntsmanMediaUsage.previousTrack.rawValue), isAnalogOptical: false),
        .init(keyId: 214, label: "专用键 1", detailName: "右上专用控制键 1 (FW 214)", widthUnits: 1.5, defaultAction: .razerSpecial(code: 0xF5), isAnalogOptical: false),
        .init(keyId: 215, label: "专用键 2", detailName: "右上专用控制键 2 (FW 215)", widthUnits: 1.5, defaultAction: .razerSpecial(code: 0xF6), isAnalogOptical: false),
        .init(keyId: 216, label: "专用键 3", detailName: "右上专用控制键 3 (FW 216)", widthUnits: 1.5, defaultAction: .razerSpecial(code: 0xF7), isAnalogOptical: false)
    ]

    private static func k(_ id: UInt8, _ label: String, _ hid: UInt8, w: Double = 1.0, detail: String? = nil) -> HuntsmanPhysicalKey {
        HuntsmanPhysicalKey(keyId: id, label: label, detailName: detail ?? label, widthUnits: w, defaultAction: .keyCode(modifiers: [], hidKey: hid))
    }

    private static func mod(_ id: UInt8, _ label: String, _ m: HuntsmanModifiers, w: Double = 1.25, detail: String? = nil) -> HuntsmanPhysicalKey {
        HuntsmanPhysicalKey(keyId: id, label: label, detailName: detail ?? label, widthUnits: w, defaultAction: .keyCode(modifiers: m, hidKey: 0))
    }

    // Main ANSI TKL block rows (6 rows)
    public static let mainRows: [[HuntsmanPhysicalKey]] = [
        // Row 0: Esc + F1..F12
        [
            k(110, "Esc", 0x29, w: 1.15, detail: "Escape"),
            k(112, "F1", 0x3A), k(113, "F2", 0x3B), k(114, "F3", 0x3C), k(115, "F4", 0x3D),
            k(116, "F5", 0x3E), k(117, "F6", 0x3F), k(118, "F7", 0x40), k(119, "F8", 0x41),
            k(120, "F9", 0x42), k(121, "F10", 0x43), k(122, "F11", 0x44), k(123, "F12", 0x45)
        ],
        // Row 1: ` 1..0 - = Backspace
        [
            k(1, "`", 0x35), k(2, "1", 0x1E), k(3, "2", 0x1F), k(4, "3", 0x20), k(5, "4", 0x21),
            k(6, "5", 0x22), k(7, "6", 0x23), k(8, "7", 0x24), k(9, "8", 0x25), k(10, "9", 0x26),
            k(11, "0", 0x27), k(12, "-", 0x2D), k(13, "=", 0x2E), k(15, "⌫", 0x2A, w: 2.0, detail: "Backspace")
        ],
        // Row 2: Tab Q..P [ ] \
        [
            k(16, "Tab", 0x2B, w: 1.5),
            k(17, "Q", 0x14), k(18, "W", 0x1A), k(19, "E", 0x08), k(20, "R", 0x15), k(21, "T", 0x17),
            k(22, "Y", 0x1C), k(23, "U", 0x18), k(24, "I", 0x0C), k(25, "O", 0x12), k(26, "P", 0x13),
            k(27, "[", 0x2F), k(28, "]", 0x30), k(29, "\\", 0x31, w: 1.5)
        ],
        // Row 3: Caps A..L ; ' Enter
        [
            k(30, "Caps", 0x39, w: 1.75, detail: "Caps Lock"),
            k(31, "A", 0x04), k(32, "S", 0x16), k(33, "D", 0x07), k(34, "F", 0x09), k(35, "G", 0x0A),
            k(36, "H", 0x0B), k(37, "J", 0x0D), k(38, "K", 0x0E), k(39, "L", 0x0F),
            k(40, ";", 0x33), k(41, "'", 0x34), k(43, "Enter", 0x28, w: 2.25)
        ],
        // Row 4: LShift Z..M , . / RShift
        [
            mod(44, "Shift", .leftShift, w: 2.25, detail: "Left Shift"),
            k(46, "Z", 0x1D), k(47, "X", 0x1B), k(48, "C", 0x06), k(49, "V", 0x19), k(50, "B", 0x05),
            k(51, "N", 0x11), k(52, "M", 0x10), k(53, ",", 0x36), k(54, ".", 0x37), k(55, "/", 0x38),
            mod(57, "Shift", .rightShift, w: 2.75, detail: "Right Shift")
        ],
        // Row 5: Ctrl Cmd Opt Space Opt Fn Menu Ctrl
        [
            mod(58, "Ctrl", .leftCtrl, w: 1.25, detail: "Left Control"),
            mod(127, "⌘/Win", .leftGUI, w: 1.25, detail: "Left Command / Win"),
            mod(60, "⌥/Alt", .leftAlt, w: 1.25, detail: "Left Option / Alt"),
            k(61, "Space", 0x2C, w: 6.25),
            mod(62, "⌥/Alt", .rightAlt, w: 1.25, detail: "Right Option / Alt"),
            HuntsmanPhysicalKey(keyId: 59, label: "Fn", detailName: "Fn / Hypershift", widthUnits: 1.25, defaultAction: .razerSpecial(code: 0x01)),
            k(129, "Menu", 0x65, w: 1.25, detail: "Menu / App"),
            mod(64, "Ctrl", .rightCtrl, w: 1.25, detail: "Right Control")
        ]
    ]

    // Right-hand TKL navigation + arrows cluster (6 rows aligned with mainRows)
    public static let navRows: [[HuntsmanPhysicalKey?]] = [
        [k(124, "PrtSc", 0x46, detail: "Print Screen"), k(125, "ScrLk", 0x47, detail: "Scroll Lock"), k(126, "Pause", 0x48, detail: "Pause")],
        [k(75, "Ins", 0x49, detail: "Insert"), k(80, "Home", 0x4A), k(85, "PgUp", 0x4B, detail: "Page Up")],
        [k(76, "Del", 0x4C, detail: "Delete"), k(81, "End", 0x4D), k(86, "PgDn", 0x4E, detail: "Page Down")],
        [nil, nil, nil],
        [nil, k(83, "↑", 0x52, detail: "Up Arrow"), nil],
        [k(79, "←", 0x50, detail: "Left Arrow"), k(84, "↓", 0x51, detail: "Down Arrow"), k(89, "→", 0x4F, detail: "Right Arrow")]
    ]

    public static let allPhysicalKeys: [HuntsmanPhysicalKey] = {
        var result: [HuntsmanPhysicalKey] = []
        result.append(contentsOf: dialControls)
        result.append(contentsOf: topRightButtons)
        for row in mainRows { result.append(contentsOf: row) }
        for row in navRows { result.append(contentsOf: row.compactMap { $0 }) }
        return result
    }()

    private static let byKeyId: [UInt8: HuntsmanPhysicalKey] = Dictionary(uniqueKeysWithValues: allPhysicalKeys.map { ($0.id, $0) })

    public static func key(for keyId: UInt8) -> HuntsmanPhysicalKey? {
        byKeyId[keyId]
    }
}
