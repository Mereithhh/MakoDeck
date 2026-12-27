import SwiftUI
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
    var padding: CGFloat = 16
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
                    .shadow(color: accentGlow ? RazerTheme.acidGreen.opacity(0.14) : Color.black.opacity(0.35), radius: accentGlow ? 14 : 8, y: 4)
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

struct RazerPillButtonStyle: ButtonStyle {
    var isActive: Bool = false
    var accent: Color = RazerTheme.acidGreen

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(isActive ? Color.black : Color.white.opacity(0.88))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isActive ? accent : RazerTheme.bgCardElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(isActive ? accent : Color.white.opacity(0.09), lineWidth: 1)
                    )
                    .shadow(color: isActive ? accent.opacity(0.35) : .clear, radius: 8, y: 2)
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Live stylized 2.0 Razer Mako X speaker visual stage with real-time 10-zone Chroma RGB underglow.
struct MakoSpeakerStageView: View {
    let previewZones: [MakoRGB]
    let brightness: Double
    let isConnected: Bool
    let audioSource: MakoAudioSource
    let autoSleepEnabled: Bool
    let powerStatus: MakoPowerStatus

    var body: some View {
        ZStack {
            // Subtle dark carbon grid glow backdrop
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.05, green: 0.06, blue: 0.08), Color(red: 0.08, green: 0.10, blue: 0.13)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [RazerTheme.acidGreen.opacity(isConnected ? 0.45 : 0.12), Color.white.opacity(0.06)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            // Ambient underglow bloom
            HStack(spacing: 36) {
                underglowAura(zones: Array(previewZones.prefix(5)))
                underglowAura(zones: Array(previewZones.suffix(5)))
            }
            .offset(y: 36)
            .opacity(isConnected ? max(0.12, brightness) : 0.06)

            // Dual angled Mako X speakers + telemetry badges
            VStack(spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed)
                            .frame(width: 7, height: 7)
                            .shadow(color: isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed, radius: 5)
                        Text(isConnected ? "RAZER MAKO X // ONLINE" : "RAZER MAKO X // DISCONNECTED")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(isConnected ? RazerTheme.acidGreen : .secondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        statusChip(icon: audioSource.symbolName, text: audioSource.shortName, color: RazerTheme.cyberCyan)
                        statusChip(
                            icon: autoSleepEnabled ? "moon.zzz.fill" : "bolt.shield.fill",
                            text: autoSleepEnabled ? "休眠开启" : "常亮防休眠",
                            color: autoSleepEnabled ? RazerTheme.warningAmber : RazerTheme.acidGreen
                        )
                        statusChip(
                            icon: "bolt.fill",
                            text: "\(powerStatus.pdStatus.maxRMSWatts)W RMS",
                            color: powerStatus.pdStatus.isFullPower ? RazerTheme.acidGreen : RazerTheme.warningAmber
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                HStack(spacing: 42) {
                    speakerUnit(label: "LEFT", zones: Array(previewZones.prefix(5)))
                    speakerUnit(label: "RIGHT", zones: Array(previewZones.suffix(5)))
                }
                .padding(.bottom, 14)
            }
        }
        .frame(height: 152)
    }

    private func speakerUnit(label: String, zones: [MakoRGB]) -> some View {
        VStack(spacing: 5) {
            ZStack {
                // Speaker acoustic housing (40-deg angled Mako X silhouette)
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.16), Color(white: 0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 112, height: 68)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    )

                // Full-range driver cone + subtle Razer green center accent
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(white: 0.22), Color(white: 0.06)],
                            center: .center,
                            startRadius: 2,
                            endRadius: 25
                        )
                    )
                    .frame(width: 46, height: 46)
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.14), lineWidth: 1.5))
                    .overlay(
                        Circle()
                            .fill(Color(white: 0.14))
                            .frame(width: 16, height: 16)
                            .overlay(
                                Circle()
                                    .strokeBorder(RazerTheme.acidGreen.opacity(isConnected ? 0.5 : 0.15), lineWidth: 1)
                            )
                    )

                Text(label)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.35))
                    .offset(x: 34, y: -22)
            }

            // 5-Zone underglow LED strip per speaker (total 10 zones)
            HStack(spacing: 3) {
                ForEach(0..<zones.count, id: \.self) { idx in
                    let c = zones[idx].swiftUIColor
                    Capsule()
                        .fill(c.opacity(isConnected ? max(0.18, brightness) : 0.08))
                        .frame(width: 19, height: 5)
                        .shadow(color: c.opacity(isConnected ? brightness * 0.9 : 0), radius: 6, y: 1)
                }
            }
        }
    }

    private func underglowAura(zones: [MakoRGB]) -> some View {
        let colors = zones.map { $0.swiftUIColor }
        return Capsule()
            .fill(LinearGradient(colors: colors.isEmpty ? [RazerTheme.acidGreen] : colors, startPoint: .leading, endPoint: .trailing))
            .frame(width: 130, height: 22)
            .blur(radius: 18)
    }

    private func statusChip(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9.5, weight: .bold))
            Text(text)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(color.opacity(0.12), in: Capsule())
        .overlay(Capsule().strokeBorder(color.opacity(0.32), lineWidth: 0.7))
    }
}
