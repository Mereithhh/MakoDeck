import SwiftUI
import AppKit
import MakoCore

// MARK: - Layer 1: MakoDeck Design Tokens (shadcn/ui Zinc Dark × Razer Acid Green)

enum UI {
    enum ColorToken {
        // Zinc-based dark surface hierarchy (authentic shadcn/ui dark mode)
        static let background       = Color(red: 0x09 / 255.0, green: 0x09 / 255.0, blue: 0x0B / 255.0) // zinc-950
        static let sidebar          = Color(red: 0x0C / 255.0, green: 0x0C / 255.0, blue: 0x0F / 255.0)
        static let card             = Color(red: 0x11 / 255.0, green: 0x11 / 255.0, blue: 0x14 / 255.0)
        static let cardElevated     = Color(red: 0x16 / 255.0, green: 0x16 / 255.0, blue: 0x1A / 255.0)
        static let muted            = Color(red: 0x18 / 255.0, green: 0x18 / 255.0, blue: 0x1B / 255.0) // zinc-900
        static let secondary        = Color(red: 0x22 / 255.0, green: 0x22 / 255.0, blue: 0x26 / 255.0) // zinc-800/90
        static let secondaryHover   = Color(red: 0x2A / 255.0, green: 0x2A / 255.0, blue: 0x30 / 255.0)
        static let input            = Color(red: 0x13 / 255.0, green: 0x13 / 255.0, blue: 0x17 / 255.0)

        // Hairline borders
        static let border           = Color.white.opacity(0.085)
        static let borderHover      = Color.white.opacity(0.16)
        static let borderSubtle     = Color.white.opacity(0.055)

        // Typography foregrounds
        static let foreground       = Color(red: 0xFA / 255.0, green: 0xFA / 255.0, blue: 0xFA / 255.0) // zinc-50
        static let mutedForeground  = Color(red: 0xA1 / 255.0, green: 0xA1 / 255.0, blue: 0xAA / 255.0) // zinc-400
        static let subtleForeground = Color(red: 0x71 / 255.0, green: 0x71 / 255.0, blue: 0x7A / 255.0) // zinc-500

        // Razer classic primary & semantic accents (used with surgical restraint)
        static let primary           = Color(red: 0x44 / 255.0, green: 0xD6 / 255.0, blue: 0x2C / 255.0) // Razer Acid Green
        static let primaryHover      = Color(red: 0x52 / 255.0, green: 0xE2 / 255.0, blue: 0x3A / 255.0)
        static let primaryForeground = Color(red: 0x06 / 255.0, green: 0x12 / 255.0, blue: 0x04 / 255.0)
        static let primarySoft       = primary.opacity(0.12)
        static let primaryBorder     = primary.opacity(0.32)

        static let info              = Color(red: 0x22 / 255.0, green: 0xD3 / 255.0, blue: 0xEE / 255.0) // cyan-400
        static let infoSoft          = info.opacity(0.12)
        static let warning           = Color(red: 0xF5 / 255.0, green: 0x9E / 255.0, blue: 0x0B / 255.0) // amber-500
        static let warningSoft       = warning.opacity(0.12)
        static let destructive       = Color(red: 0xEF / 255.0, green: 0x44 / 255.0, blue: 0x44 / 255.0) // red-500
        static let destructiveSoft   = destructive.opacity(0.12)

        static let quickSwatches: [MakoRGB] = [
            .razerGreen, .cyberCyan, .magenta, .fireOrange, .electricBlue, .white
        ]

        static let chromaAccentLine = LinearGradient(
            colors: [
                primary,
                Color(red: 0.13, green: 0.83, blue: 0.93),
                Color(red: 0.65, green: 0.33, blue: 0.97),
                Color(red: 0.96, green: 0.25, blue: 0.56),
                primary
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    enum Radius {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 6
        static let md: CGFloat = 8
        static let lg: CGFloat = 12
        static let xl: CGFloat = 14
    }

    enum Space {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 6
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
    }

    enum FontToken {
        static let pageTitle   = Font.system(size: 19, weight: .semibold, design: .default)
        static let cardTitle   = Font.system(size: 13.5, weight: .semibold, design: .default)
        static let label       = Font.system(size: 12.5, weight: .medium, design: .default)
        static let body        = Font.system(size: 12.5, weight: .regular, design: .default)
        static let caption     = Font.system(size: 11.5, weight: .regular, design: .default)
        static let micro       = Font.system(size: 10.5, weight: .medium, design: .default)
        static let mono        = Font.system(size: 11.5, weight: .medium, design: .monospaced)
        static let monoSmall   = Font.system(size: 10.5, weight: .medium, design: .monospaced)
        static let kpi         = Font.system(size: 22, weight: .semibold, design: .monospaced)
    }
}

// MARK: - MakoRGB SwiftUI Bridge

extension MakoRGB {
    var swiftUIColor: Color {
        Color(red: Double(r) / 255.0, green: Double(g) / 255.0, blue: Double(b) / 255.0)
    }

    init(swiftUIColor: Color) {
        let ns = NSColor(swiftUIColor).usingColorSpace(.sRGB) ?? NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 1)
        self.init(
            r: UInt8(max(0, min(255, Int(round(ns.redComponent * 255))))),
            g: UInt8(max(0, min(255, Int(round(ns.greenComponent * 255))))),
            b: UInt8(max(0, min(255, Int(round(ns.blueComponent * 255)))))
        )
    }
}

// MARK: - Shared Hover Cursor Modifier (Lightweight, zero-allocation)

extension View {
    func pointerCursor() -> some View {
        onHover { hovering in
            if hovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}
