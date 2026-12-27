import SwiftUI

// MARK: - Layer 2: shadcn/ui Card, Page Header, Separator & Alert Primitives

struct ShadcnSeparator: View {
    var vertical: Bool = false

    var body: some View {
        Rectangle()
            .fill(UI.ColorToken.border)
            .frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
    }
}

struct ShadcnCard<Content: View>: View {
    var padding: CGFloat = UI.Space.lg
    var highlighted: Bool = false
    var fillHeight: Bool = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, maxHeight: fillHeight ? .infinity : nil, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: UI.Radius.lg, style: .continuous)
                    .fill(UI.ColorToken.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: UI.Radius.lg, style: .continuous)
                    .strokeBorder(
                        highlighted ? UI.ColorToken.primaryBorder : UI.ColorToken.border,
                        lineWidth: 1
                    )
            )
    }
}

struct ShadcnCardHeader<Trailing: View>: View {
    let title: String
    let description: String?
    @ViewBuilder let trailing: () -> Trailing

    init(
        _ title: String,
        description: String? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.title = title
        self.description = description
        self.trailing = trailing
    }

    var body: some View {
        HStack(alignment: .center, spacing: UI.Space.md) {
            VStack(alignment: .leading, spacing: 2.5) {
                Text(title)
                    .font(UI.FontToken.cardTitle)
                    .foregroundStyle(UI.ColorToken.foreground)
                if let description {
                    Text(description)
                        .font(UI.FontToken.caption)
                        .foregroundStyle(UI.ColorToken.mutedForeground)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: UI.Space.sm)
            trailing()
        }
    }
}

extension ShadcnCardHeader where Trailing == EmptyView {
    init(_ title: String, description: String? = nil) {
        self.title = title
        self.description = description
        self.trailing = { EmptyView() }
    }
}

// MARK: - Editorial Page Header (clean, breathable shadcn/ui Dashboard header)

struct ShadcnHeaderStat: Identifiable {
    let id: String
    let label: String
    let icon: String?
    let variant: ShadcnBadgeVariant

    init(_ label: String, icon: String? = nil, variant: ShadcnBadgeVariant = .outline) {
        self.id = "\(icon ?? "")|\(label)"
        self.label = label
        self.icon = icon
        self.variant = variant
    }
}

struct ShadcnPageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    var statusText: String? = nil
    var statusOnline: Bool = true
    var stats: [ShadcnHeaderStat] = []
    var accentStripColors: [Color]? = nil
    @ViewBuilder let trailing: () -> Trailing

    init(
        title: String,
        subtitle: String,
        statusText: String? = nil,
        statusOnline: Bool = true,
        stats: [ShadcnHeaderStat] = [],
        accentStripColors: [Color]? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.statusText = statusText
        self.statusOnline = statusOnline
        self.stats = stats
        self.accentStripColors = accentStripColors
        self.trailing = trailing
    }

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.md) {
            HStack(alignment: .top, spacing: UI.Space.md) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(UI.FontToken.pageTitle)
                            .foregroundStyle(UI.ColorToken.foreground)

                        if let statusText {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(statusOnline ? UI.ColorToken.primary : UI.ColorToken.destructive)
                                    .frame(width: 6, height: 6)
                                Text(statusText)
                                    .font(UI.FontToken.monoSmall)
                                    .foregroundStyle(statusOnline ? UI.ColorToken.primary : UI.ColorToken.destructive)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(
                                Capsule().fill(statusOnline ? UI.ColorToken.primarySoft : UI.ColorToken.destructiveSoft)
                            )
                        }
                    }

                    Text(subtitle)
                        .font(UI.FontToken.caption)
                        .foregroundStyle(UI.ColorToken.mutedForeground)
                }

                Spacer(minLength: UI.Space.md)

                HStack(spacing: UI.Space.xs) {
                    ForEach(stats) { stat in
                        ShadcnBadge(stat.label, icon: stat.icon, variant: stat.variant)
                    }
                    trailing()
                }
            }

            if let colors = accentStripColors, !colors.isEmpty {
                LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                    .frame(height: 1.5)
                    .clipShape(Capsule())
                    .opacity(0.85)
            } else {
                ShadcnSeparator()
            }
        }
    }
}

extension ShadcnPageHeader where Trailing == EmptyView {
    init(
        title: String,
        subtitle: String,
        statusText: String? = nil,
        statusOnline: Bool = true,
        stats: [ShadcnHeaderStat] = [],
        accentStripColors: [Color]? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.statusText = statusText
        self.statusOnline = statusOnline
        self.stats = stats
        self.accentStripColors = accentStripColors
        self.trailing = { EmptyView() }
    }
}

// MARK: - shadcn/ui Alert Banner

struct ShadcnAlert<Action: View>: View {
    enum Tone {
        case warning
        case info
        case destructive

        var color: Color {
            switch self {
            case .warning: return UI.ColorToken.warning
            case .info: return UI.ColorToken.info
            case .destructive: return UI.ColorToken.destructive
            }
        }

        var softBg: Color {
            switch self {
            case .warning: return UI.ColorToken.warningSoft
            case .info: return UI.ColorToken.infoSoft
            case .destructive: return UI.ColorToken.destructiveSoft
            }
        }
    }

    let title: String
    let message: String
    let icon: String
    var tone: Tone = .warning
    @ViewBuilder let action: () -> Action

    init(
        title: String,
        message: String,
        icon: String = "exclamationmark.triangle",
        tone: Tone = .warning,
        @ViewBuilder action: @escaping () -> Action
    ) {
        self.title = title
        self.message = message
        self.icon = icon
        self.tone = tone
        self.action = action
    }

    var body: some View {
        HStack(spacing: UI.Space.md) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tone.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(UI.FontToken.label)
                    .foregroundStyle(UI.ColorToken.foreground)
                Text(message)
                    .font(UI.FontToken.caption)
                    .foregroundStyle(UI.ColorToken.mutedForeground)
            }
            Spacer(minLength: UI.Space.sm)
            action()
        }
        .padding(UI.Space.md)
        .background(
            RoundedRectangle(cornerRadius: UI.Radius.lg, style: .continuous)
                .fill(tone.softBg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: UI.Radius.lg, style: .continuous)
                .strokeBorder(tone.color.opacity(0.30), lineWidth: 1)
        )
    }
}

extension ShadcnAlert where Action == EmptyView {
    init(title: String, message: String, icon: String = "info.circle", tone: Tone = .info) {
        self.title = title
        self.message = message
        self.icon = icon
        self.tone = tone
        self.action = { EmptyView() }
    }
}
