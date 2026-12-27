import SwiftUI
import AppKit
import MakoCore

enum RazerTheme {
    static let acidGreen = Color(red: 0x44 / 255.0, green: 0xD6 / 255.0, blue: 0x2C / 255.0)
    static let acidGreenDim = Color(red: 0x22 / 255.0, green: 0x7A / 255.0, blue: 0x16 / 255.0)
    static let cyberCyan = Color(red: 0x00 / 255.0, green: 0xE5 / 255.0, blue: 0xFF / 255.0)
    static let warningAmber = Color(red: 0xFF / 255.0, green: 0xB0 / 255.0, blue: 0x20 / 255.0)
    static let dangerRed = Color(red: 0xFF / 255.0, green: 0x3B / 255.0, blue: 0x5C / 255.0)

    static let bgVoid = Color(red: 0x07 / 255.0, green: 0x08 / 255.0, blue: 0x0B / 255.0)
    static let bgSidebar = Color(red: 0x0B / 255.0, green: 0x0D / 255.0, blue: 0x11 / 255.0)
    static let bgCard = Color(red: 0x11 / 255.0, green: 0x14 / 255.0, blue: 0x1A / 255.0)
    static let bgCardElevated = Color(red: 0x17 / 255.0, green: 0x1B / 255.0, blue: 0x23 / 255.0)
    static let borderSubtle = Color.white.opacity(0.08)
    static let borderGreen = acidGreen.opacity(0.45)

    static let chromaGradient = LinearGradient(
        colors: [
            Color(red: 0.27, green: 0.84, blue: 0.17),
            Color(red: 0.00, green: 0.90, blue: 1.00),
            Color(red: 0.56, green: 0.24, blue: 1.00),
            Color(red: 1.00, green: 0.16, blue: 0.52),
            Color(red: 0.27, green: 0.84, blue: 0.17)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let greenGradient = LinearGradient(
        colors: [acidGreen, Color(red: 0.16, green: 0.72, blue: 0.25)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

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

struct RazerCard<Content: View>: View {
    var accentGlow: Bool = false
    var padding: CGFloat = 15
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(RazerTheme.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                accentGlow ? RazerTheme.borderGreen : RazerTheme.borderSubtle,
                                lineWidth: accentGlow ? 1.2 : 1
                            )
                    )
            )
    }
}

struct RazerSectionHeader: View {
    let title: String
    let subtitle: String?
    let icon: String

    init(_ title: String, subtitle: String? = nil, icon: String) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(RazerTheme.acidGreen)
                .frame(width: 26, height: 26)
                .background(RazerTheme.acidGreen.opacity(0.12), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(RazerTheme.acidGreen.opacity(0.3), lineWidth: 0.8)
                )
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .tracking(0.3)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Unified Hover, Hand Cursor & Full Hit-Area Controls

struct RazerPillButtonStyle: ButtonStyle {
    var isActive: Bool = false
    var accent: Color = RazerTheme.acidGreen

    func makeBody(configuration: Configuration) -> some View {
        RazerPillBody(configuration: configuration, isActive: isActive, accent: accent)
    }

    private struct RazerPillBody: View {
        let configuration: Configuration
        let isActive: Bool
        let accent: Color
        @State private var isHovering = false

        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isActive ? Color.black : (isHovering ? Color.white : Color.white.opacity(0.86)))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            isActive
                                ? accent.opacity(isHovering ? 0.92 : 1.0)
                                : (isHovering ? Color.white.opacity(0.11) : RazerTheme.bgCardElevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(
                                    isActive
                                        ? accent
                                        : (isHovering ? accent.opacity(0.48) : Color.white.opacity(0.09)),
                                    lineWidth: 1
                                )
                        )
                )
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
                .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
                .animation(.easeOut(duration: 0.13), value: isHovering)
                .onHover { hovering in
                    isHovering = hovering
                    if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                }
        }
    }
}

struct RazerInteractiveTileModifier: ViewModifier {
    var accent: Color = RazerTheme.acidGreen
    var isSelected: Bool = false
    var cornerRadius: CGFloat = 11

    @State private var isHovering = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        isSelected
                            ? accent
                            : (isHovering ? Color.white.opacity(0.09) : RazerTheme.bgCardElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                isSelected
                                    ? accent
                                    : (isHovering ? accent.opacity(0.55) : Color.white.opacity(0.09)),
                                lineWidth: isSelected ? 1.3 : 1
                            )
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .animation(.easeOut(duration: 0.13), value: isHovering)
            .animation(.easeOut(duration: 0.13), value: isSelected)
            .onHover { hovering in
                isHovering = hovering
                if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
            }
    }
}

extension View {
    func razerInteractiveTile(accent: Color = RazerTheme.acidGreen, isSelected: Bool = false, cornerRadius: CGFloat = 11) -> some View {
        modifier(RazerInteractiveTileModifier(accent: accent, isSelected: isSelected, cornerRadius: cornerRadius))
    }

    func razerHoverCursor() -> some View {
        onHover { hovering in
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}

// MARK: - Compact Telemetry Device Header (Zero Toy Placeholder Drawings)

struct RazerHeaderMetric: Identifiable {
    let id: String
    let icon: String?
    let text: String
    let color: Color

    init(_ text: String, icon: String? = nil, color: Color = .white.opacity(0.85)) {
        self.id = "\(icon ?? "")|\(text)"
        self.text = text
        self.icon = icon
        self.color = color
    }
}

struct RazerDeviceHeaderBar: View {
    let title: String
    let subtitle: String
    let icon: String
    let isConnected: Bool
    let accentColors: [Color]
    let metrics: [RazerHeaderMetric]

    init(
        title: String,
        subtitle: String,
        icon: String,
        isConnected: Bool,
        accentColor: Color = RazerTheme.acidGreen,
        accentColors: [Color]? = nil,
        metrics: [RazerHeaderMetric] = []
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.isConnected = isConnected
        self.accentColors = accentColors ?? [accentColor, accentColor.opacity(0.55)]
        self.metrics = metrics
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill((isConnected ? (accentColors.first ?? RazerTheme.acidGreen) : Color.gray).opacity(0.14))
                        .frame(width: 38, height: 38)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder((isConnected ? (accentColors.first ?? RazerTheme.acidGreen) : Color.gray).opacity(0.38), lineWidth: 1)
                        )
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(isConnected ? (accentColors.first ?? RazerTheme.acidGreen) : .secondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text(title)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        HStack(spacing: 4) {
                            Circle()
                                .fill(isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed)
                                .frame(width: 6.5, height: 6.5)
                                .shadow(color: isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed, radius: 4)
                            Text(isConnected ? "ONLINE" : "OFFLINE")
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .foregroundStyle(isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background((isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed).opacity(0.12), in: Capsule())
                    }
                    Text(subtitle)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    ForEach(metrics) { metric in
                        HStack(spacing: 4) {
                            if let icon = metric.icon {
                                Image(systemName: icon)
                                    .font(.system(size: 9.5, weight: .bold))
                            }
                            Text(metric.text)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                        }
                        .foregroundStyle(metric.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(metric.color.opacity(0.11), in: Capsule())
                        .overlay(Capsule().strokeBorder(metric.color.opacity(0.28), lineWidth: 0.7))
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12)

            // Subtle live Chroma/status accent edge
            LinearGradient(
                colors: isConnected ? accentColors : [Color.white.opacity(0.08), Color.white.opacity(0.04)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 2.5)
            .opacity(isConnected ? 0.85 : 0.35)
        }
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(RazerTheme.bgCard)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 1)
        )
    }
}

// MARK: - Unified Segmented Sub-Tab Bar

struct RazerSegmentedBar<Tab: Hashable & Identifiable>: View {
    let tabs: [Tab]
    @Binding var selection: Tab
    let label: (Tab) -> String
    let icon: (Tab) -> String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(tabs) { tab in
                let active = selection == tab
                Button {
                    selection = tab
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: icon(tab))
                            .font(.system(size: 11.5, weight: .bold))
                        Text(label(tab))
                            .font(.system(size: 12, weight: active ? .bold : .semibold))
                    }
                    .foregroundStyle(active ? Color.black : Color.white.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .razerInteractiveTile(accent: RazerTheme.acidGreen, isSelected: active, cornerRadius: 9)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(RazerTheme.bgSidebar)
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
        )
    }
}
