import Foundation

/// Physical wave / gradient direction across the desk.
public enum DeskWaveDirection: UInt8, CaseIterable, Identifiable, Codable, Sendable {
    case leftToRight = 1
    case rightToLeft = 2

    public var id: UInt8 { rawValue }

    public var displayName: String {
        switch self {
        case .leftToRight: return "从左向右 →"
        case .rightToLeft: return "← 从右向左"
        }
    }

    public var shortName: String {
        switch self {
        case .leftToRight: return "左 → 右"
        case .rightToLeft: return "右 → 左"
        }
    }
}

/// Physical slot on the user's desk along the horizontal X axis [0.0 ... 1.0].
public enum DeskSpatialSlot: String, CaseIterable, Identifiable, Codable, Sendable {
    case makoLeft = "mako_left"
    case huntsman = "huntsman"
    case fireflyAndMouse = "firefly_mouse"
    case makoRight = "mako_right"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .makoLeft: return "左音箱"
        case .huntsman: return "键盘"
        case .fireflyAndMouse: return "鼠标垫 & 鼠标"
        case .makoRight: return "右音箱"
        }
    }

    public var shortLabel: String {
        switch self {
        case .makoLeft: return "Mako L"
        case .huntsman: return "Huntsman"
        case .fireflyAndMouse: return "Firefly + 鼠标"
        case .makoRight: return "Mako R"
        }
    }

    public var symbolName: String {
        switch self {
        case .makoLeft: return "hifispeaker.fill"
        case .huntsman: return "keyboard.fill"
        case .fireflyAndMouse: return "rectangle.inset.filled"
        case .makoRight: return "hifispeaker.fill"
        }
    }

    /// Relative physical width weight on a typical desk.
    public var widthWeight: Double {
        switch self {
        case .makoLeft: return 1.0
        case .huntsman: return 2.2
        case .fireflyAndMouse: return 2.0
        case .makoRight: return 1.0
        }
    }
}

/// Preset physical desk arrangements for spatial Chroma mapping.
public enum DeskLayoutPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case rightHanded = "right_handed"
    case leftHanded = "left_handed"
    case speakersCenter = "speakers_center"
    case custom = "custom"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .rightHanded: return "标准右手桌"
        case .leftHanded: return "左手鼠标桌"
        case .speakersCenter: return "音箱居中桌"
        case .custom: return "自定义摆放"
        }
    }

    public var defaultOrder: [DeskSpatialSlot] {
        switch self {
        case .rightHanded:
            return [.makoLeft, .huntsman, .fireflyAndMouse, .makoRight]
        case .leftHanded:
            return [.makoLeft, .fireflyAndMouse, .huntsman, .makoRight]
        case .speakersCenter:
            return [.huntsman, .makoLeft, .makoRight, .fireflyAndMouse]
        case .custom:
            return [.makoLeft, .huntsman, .fireflyAndMouse, .makoRight]
        }
    }
}

/// Maps physical desk device placement onto continuous [0.0 ... 1.0] X coordinates
/// so gradients and real-time waves flow seamlessly across Mako X (L+R), Huntsman, Basilisk, and Firefly V2 Pro.
public struct DeskSpatialLayout: Equatable, Codable, Sendable {
    public var preset: DeskLayoutPreset = .rightHanded
    public var slotOrder: [DeskSpatialSlot] = DeskLayoutPreset.rightHanded.defaultOrder
    public var waveDirection: DeskWaveDirection = .leftToRight

    public init(
        preset: DeskLayoutPreset = .rightHanded,
        slotOrder: [DeskSpatialSlot]? = nil,
        waveDirection: DeskWaveDirection = .leftToRight
    ) {
        self.preset = preset
        let candidate = slotOrder ?? preset.defaultOrder
        self.slotOrder = Self.sanitizedOrder(candidate)
        self.waveDirection = waveDirection
    }

    public static func sanitizedOrder(_ order: [DeskSpatialSlot]) -> [DeskSpatialSlot] {
        var result: [DeskSpatialSlot] = []
        for s in order where !result.contains(s) {
            result.append(s)
        }
        for s in DeskSpatialSlot.allCases where !result.contains(s) {
            result.append(s)
        }
        return result
    }

    public mutating func applyPreset(_ preset: DeskLayoutPreset) {
        self.preset = preset
        if preset != .custom {
            self.slotOrder = preset.defaultOrder
        }
    }

    public mutating func moveSlot(_ slot: DeskSpatialSlot, offset: Int) {
        guard let idx = slotOrder.firstIndex(of: slot) else { return }
        let target = max(0, min(slotOrder.count - 1, idx + offset))
        guard target != idx else { return }
        slotOrder.remove(at: idx)
        slotOrder.insert(slot, at: target)
        preset = DeskLayoutPreset.allCases.first { $0 != .custom && $0.defaultOrder == slotOrder } ?? .custom
    }

    /// Returns the normalized horizontal span `[start, end]` in `[0.0, 1.0]` for a given physical slot.
    public func xSpan(for slot: DeskSpatialSlot) -> ClosedRange<Double> {
        let totalWeight = slotOrder.reduce(0.0) { $0 + $1.widthWeight }
        guard totalWeight > 0 else { return 0.0...1.0 }
        var cursor = 0.0
        for item in slotOrder {
            let next = cursor + item.widthWeight / totalWeight
            if item == slot {
                return cursor...next
            }
            cursor = next
        }
        return 0.0...1.0
    }

    /// Center X coordinate in `[0.0, 1.0]` for single-zone / representative color sampling.
    public func xCenter(for slot: DeskSpatialSlot) -> Double {
        let span = xSpan(for: slot)
        return (span.lowerBound + span.upperBound) * 0.5
    }

    /// Normalized X coordinates for all 10 Mako X zones (Z0..Z4 = Left Speaker, Z5..Z9 = Right Speaker).
    public func makoZoneCoordinates() -> [Double] {
        let left = xSpan(for: .makoLeft)
        let right = xSpan(for: .makoRight)
        let leftCoords = (0..<5).map { i in
            left.lowerBound + (Double(i) / 4.0) * (left.upperBound - left.lowerBound)
        }
        let rightCoords = (0..<5).map { i in
            right.lowerBound + (Double(i) / 4.0) * (right.upperBound - right.lowerBound)
        }
        return leftCoords + rightCoords
    }

    /// Normalized X coordinates for all 17 Firefly V2 Pro LEDs spanning the mouse mat slot.
    public func fireflyLEDCoordinates() -> [Double] {
        let span = xSpan(for: .fireflyAndMouse)
        let count = FireflyV2ProDriver.ledCount
        return (0..<count).map { i in
            span.lowerBound + (Double(i) / Double(max(1, count - 1))) * (span.upperBound - span.lowerBound)
        }
    }

    /// Linearly interpolates an RGB color along a continuous desk-wide gradient palette at `x` in `[0.0, 1.0]`.
    public static func sampleGradient(_ stops: [MakoRGB], at x: Double, reversed: Bool = false) -> MakoRGB {
        guard !stops.isEmpty else { return .razerGreen }
        if stops.count == 1 { return stops[0] }
        let clamped = max(0.0, min(1.0, reversed ? (1.0 - x) : x))
        let scaled = clamped * Double(stops.count - 1)
        let lo = Int(floor(scaled))
        let hi = min(stops.count - 1, lo + 1)
        let t = scaled - Double(lo)
        let a = stops[lo]
        let b = stops[hi]
        return MakoRGB(
            r: UInt8(max(0, min(255, Int(round(Double(a.r) + (Double(b.r) - Double(a.r)) * t))))),
            g: UInt8(max(0, min(255, Int(round(Double(a.g) + (Double(b.g) - Double(a.g)) * t))))),
            b: UInt8(max(0, min(255, Int(round(Double(a.b) + (Double(b.b) - Double(a.b)) * t)))))
        )
    }

    /// Samples a spatially coherent real-time wave / pulse color at desk coordinate `x` and phase `time`.
    public static func sampleSpatialWave(
        isPulse: Bool,
        primary: MakoRGB,
        x: Double,
        time: Double,
        direction: DeskWaveDirection
    ) -> MakoRGB {
        let dirSign: Double = (direction == .leftToRight) ? -1.0 : 1.0
        if isPulse {
            let phase = time * 2.4 + dirSign * x * .pi * 2.2
            let wave = (sin(phase) + 1.0) * 0.5
            let v = 0.14 + 0.86 * wave
            return MakoRGB(
                r: UInt8(Double(primary.r) * v),
                g: UInt8(Double(primary.g) * v),
                b: UInt8(Double(primary.b) * v)
            )
        } else {
            let h = (x * 0.85 + dirSign * time * 0.24).truncatingRemainder(dividingBy: 1.0)
            return hsv(h: h < 0 ? h + 1.0 : h, s: 0.96, v: 1.0)
        }
    }

    private static func hsv(h: Double, s: Double, v: Double) -> MakoRGB {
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
}
