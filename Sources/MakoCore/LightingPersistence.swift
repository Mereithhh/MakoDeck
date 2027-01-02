import Foundation

/// Active lighting control authority persisted across app restarts, system sleep/wake, and USB hot-plugs.
public enum PersistedLightingAuthority: String, Codable, Equatable, Sendable {
    /// Master Unified Chroma Sync effect (`off`, `static`, `breathing`, `spectrum`, `wave`, `razer_pulse`).
    case unifiedEffect = "unified_effect"
    /// Full-desk spatial preset theme (`razer_acid`, `cyberpunk`, `arctic_ice`, `solar_flare`, `spectrum_full`, `stealth_off`).
    case fullDeskTheme = "full_desk_theme"
    /// Full-desk smart scene (`gaming`, `hifi`, `cinema`, `night`).
    case smartScene = "smart_scene"
}

/// Complete user lighting & sync profile stored in `UserDefaults` so MakoDeck reliably restores
/// and re-applies Chroma lighting on macOS login, app relaunch, sleep/wake, and USB hot-plugs.
public struct PersistedLightingState: Codable, Equatable, Sendable {
    public static let storageKey = "makodeck.lightingProfile.v1"
    public static let currentVersion = 1

    public var version: Int = Self.currentVersion
    public var autoSyncOnLaunchAndWake: Bool = true
    public var authority: PersistedLightingAuthority = .unifiedEffect
    public var activeThemeID: String? = nil
    public var activeSceneID: String? = nil

    // Unified Chroma Sync master settings
    public var syncIncludeMako: Bool = true
    public var syncIncludeHuntsman: Bool = true
    public var syncIncludeBasilisk: Bool = true
    public var syncIncludeFirefly: Bool = true
    public var syncMasterBrightness: UInt8 = 204
    public var lastNonZeroMasterBrightness: UInt8 = 204
    public var syncEffectRaw: String = "spectrum"
    public var syncPrimaryColor: MakoRGB = .razerGreen
    public var syncSecondaryColor: MakoRGB = .cyberCyan
    public var syncBreathingRandom: Bool = false

    // Per-device custom lighting state (restored for excluded devices or standalone custom palettes)
    public var makoChroma: MakoChromaState = .init()
    public var makoSoftwareEffect: MakoSoftwareChromaEffect = .none
    public var makoLastNonZeroBrightness: UInt8 = 178

    public var fireflyBrightness: UInt8 = 204
    public var fireflyLastNonZeroBrightness: UInt8 = 204
    public var fireflyChromaEffect: Razer25ChromaEffect = .spectrum
    public var fireflyIsCustomFrameActive: Bool = false
    public var fireflySoftwareEffect: MakoSoftwareChromaEffect = .none
    public var fireflyWaveDirection: UInt8 = 1
    public var fireflyPrimaryColor: MakoRGB = .razerGreen
    public var fireflySecondaryColor: MakoRGB = .cyberCyan
    public var fireflyBreathingRandom: Bool = false
    public var fireflyLEDZones: [MakoRGB] = Array(repeating: .razerGreen, count: FireflyV2ProSnapshot.ledCount)

    public init() {}

    public func encodeJSON() -> Data? {
        try? JSONEncoder().encode(self)
    }

    public static func decodeJSON(_ data: Data) -> PersistedLightingState? {
        guard var decoded = try? JSONDecoder().decode(PersistedLightingState.self, from: data) else {
            return nil
        }
        if decoded.makoChroma.zones.count != 10 {
            decoded.makoChroma.zones = Array(repeating: .razerGreen, count: 10)
        }
        decoded.fireflyLEDZones = FireflyV2ProDriver.normalizeLEDs(decoded.fireflyLEDZones)
        return decoded
    }

    /// Checks whether two RGB zone arrays are visually indistinguishable (max channel delta <= tolerance),
    /// allowing software animation loops to skip redundant USB EP0 Feature Report transmissions.
    public static func framesVisuallyEqual(_ a: [MakoRGB], _ b: [MakoRGB], tolerance: Int = 2) -> Bool {
        guard a.count == b.count else { return false }
        for i in 0..<a.count {
            if abs(Int(a[i].r) - Int(b[i].r)) > tolerance { return false }
            if abs(Int(a[i].g) - Int(b[i].g)) > tolerance { return false }
            if abs(Int(a[i].b) - Int(b[i].b)) > tolerance { return false }
        }
        return true
    }
}
