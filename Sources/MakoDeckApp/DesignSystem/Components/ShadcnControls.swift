import SwiftUI
import MakoCore

// MARK: - Layer 2: shadcn/ui Badge, Tabs, Switch, Slider, StatCard, ColorBar & Sonner Toast

enum ShadcnBadgeVariant {
    case neutral
    case primary
    case outline
    case info
    case warning
    case destructive
}

struct ShadcnBadge: View {
    let text: String
    var icon: String? = nil
    var variant: ShadcnBadgeVariant = .neutral

    init(_ text: String, icon: String? = nil, variant: ShadcnBadgeVariant = .neutral) {
        self.text = text
        self.icon = icon
        self.variant = variant
    }

    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 9.5, weight: .semibold))
            }
            Text(text)
                .font(UI.FontToken.monoSmall)
                .lineLimit(1)
        }
        .foregroundStyle(foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 3.5)
        .background(Capsule().fill(background))
        .overlay(Capsule().strokeBorder(border, lineWidth: 1))
    }

    private var foreground: Color {
        switch variant {
        case .neutral:     return UI.ColorToken.foreground.opacity(0.86)
        case .primary:     return UI.ColorToken.primary
        case .outline:     return UI.ColorToken.mutedForeground
        case .info:        return UI.ColorToken.info
        case .warning:     return UI.ColorToken.warning
        case .destructive: return UI.ColorToken.destructive
        }
    }

    private var background: Color {
        switch variant {
        case .neutral:     return UI.ColorToken.secondary
        case .primary:     return UI.ColorToken.primarySoft
        case .outline:     return .clear
        case .info:        return UI.ColorToken.infoSoft
        case .warning:     return UI.ColorToken.warningSoft
        case .destructive: return UI.ColorToken.destructiveSoft
        }
    }

    private var border: Color {
        switch variant {
        case .neutral:     return UI.ColorToken.border
        case .primary:     return UI.ColorToken.primaryBorder
        case .outline:     return UI.ColorToken.border
        case .info:        return UI.ColorToken.info.opacity(0.28)
        case .warning:     return UI.ColorToken.warning.opacity(0.28)
        case .destructive: return UI.ColorToken.destructive.opacity(0.30)
        }
    }
}

// MARK: - shadcn/ui Tabs (TabsList + TabsTrigger)

struct ShadcnTabs<Tab: Hashable & Identifiable>: View {
    let tabs: [Tab]
    @Binding var selection: Tab
    let title: (Tab) -> String
    var icon: ((Tab) -> String)? = nil
    var fullWidth: Bool = true

    var body: some View {
        HStack(spacing: 4) {
            ForEach(tabs) { tab in
                ShadcnTabTrigger(
                    title: title(tab),
                    icon: icon?(tab),
                    isSelected: selection == tab,
                    fullWidth: fullWidth
                ) {
                    withAnimation(.easeOut(duration: 0.14)) {
                        selection = tab
                    }
                }
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: UI.Radius.md + 2, style: .continuous)
                .fill(UI.ColorToken.muted)
        )
        .overlay(
            RoundedRectangle(cornerRadius: UI.Radius.md + 2, style: .continuous)
                .strokeBorder(UI.ColorToken.borderSubtle, lineWidth: 1)
        )
    }

    private struct ShadcnTabTrigger: View {
        let title: String
        let icon: String?
        let isSelected: Bool
        let fullWidth: Bool
        let action: () -> Void
        @State private var isHovering = false

        var body: some View {
            Button(action: action) {
                HStack(spacing: 6) {
                    if let icon {
                        Image(systemName: icon)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(isSelected ? UI.ColorToken.primary : UI.ColorToken.mutedForeground)
                    }
                    Text(title)
                        .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? UI.ColorToken.foreground : (isHovering ? UI.ColorToken.foreground.opacity(0.85) : UI.ColorToken.mutedForeground))
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6.5)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .background(
                    RoundedRectangle(cornerRadius: UI.Radius.sm + 1, style: .continuous)
                        .fill(isSelected ? UI.ColorToken.secondary : (isHovering ? UI.ColorToken.secondary.opacity(0.45) : .clear))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: UI.Radius.sm + 1, style: .continuous)
                        .strokeBorder(isSelected ? UI.ColorToken.borderHover : .clear, lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: UI.Radius.sm + 1, style: .continuous))
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHovering = hovering
                if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
            }
        }
    }
}

// MARK: - shadcn/ui Switch

struct ShadcnSwitch: View {
    @Binding var isOn: Bool
    var tint: Color = UI.ColorToken.primary
    var compact: Bool = false

    var body: some View {
        let w: CGFloat = compact ? 32 : 38
        let h: CGFloat = compact ? 18 : 21
        let knob: CGFloat = compact ? 14 : 17

        Button {
            withAnimation(.spring(response: 0.20, dampingFraction: 0.82)) {
                isOn.toggle()
            }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? tint : UI.ColorToken.secondary)
                    .frame(width: w, height: h)
                    .overlay(
                        Capsule()
                            .strokeBorder(isOn ? tint : UI.ColorToken.borderHover, lineWidth: 1)
                    )
                Circle()
                    .fill(isOn ? UI.ColorToken.primaryForeground : UI.ColorToken.foreground.opacity(0.9))
                    .frame(width: knob, height: knob)
                    .padding(2)
            }
            .contentShape(Capsule())
            .pointerCursor()
        }
        .buttonStyle(.plain)
    }
}

struct ShadcnToggleRow: View {
    let title: String
    let description: String
    var tint: Color = UI.ColorToken.primary
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: UI.Space.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(UI.FontToken.label)
                    .foregroundStyle(UI.ColorToken.foreground)
                Text(description)
                    .font(UI.FontToken.caption)
                    .foregroundStyle(UI.ColorToken.mutedForeground)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: UI.Space.md)
            ShadcnSwitch(isOn: $isOn, tint: tint)
        }
    }
}

// MARK: - shadcn/ui Custom Slider (Zero macOS tick marks, razor-thin 4px track, 0% idle overhead)

struct ShadcnSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var tint: Color = UI.ColorToken.primary
    var disabled: Bool = false

    @State private var isDragging = false
    @State private var isHovering = false

    var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let span = max(0.0001, range.upperBound - range.lowerBound)
            let ratio = max(0, min(1, (value - range.lowerBound) / span))
            let thumbSize: CGFloat = 14
            let usable = max(1, w - thumbSize)
            let thumbCenterX = thumbSize * 0.5 + ratio * usable

            ZStack(alignment: .leading) {
                // Background track
                Capsule()
                    .fill(UI.ColorToken.secondary)
                    .frame(height: 4)

                // Active progress track
                Capsule()
                    .fill(disabled ? UI.ColorToken.subtleForeground : tint)
                    .frame(width: max(4, thumbCenterX), height: 4)

                // Crisp circular thumb
                Circle()
                    .fill(UI.ColorToken.foreground)
                    .frame(width: thumbSize, height: thumbSize)
                    .overlay(
                        Circle()
                            .strokeBorder(disabled ? UI.ColorToken.border : tint, lineWidth: isDragging ? 2 : 1.5)
                    )
                    .scaleEffect(isDragging ? 1.12 : (isHovering ? 1.05 : 1.0))
                    .position(x: thumbCenterX, y: geo.size.height * 0.5)
                    .animation(.easeOut(duration: 0.1), value: isDragging)
                    .animation(.easeOut(duration: 0.1), value: isHovering)
            }
            .frame(height: 20)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        guard !disabled else { return }
                        isDragging = true
                        let pct = max(0, min(1, (drag.location.x - thumbSize * 0.5) / usable))
                        value = range.lowerBound + pct * span
                    }
                    .onEnded { _ in
                        isDragging = false
                    }
            )
            .onHover { hovering in
                isHovering = hovering
                if !disabled {
                    if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                }
            }
        }
        .frame(height: 20)
        .opacity(disabled ? 0.45 : 1.0)
    }
}

struct ShadcnSliderField: View {
    let label: String
    let valueText: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var tint: Color = UI.ColorToken.primary
    var labelWidth: CGFloat = 62
    var disabled: Bool = false

    var body: some View {
        HStack(spacing: UI.Space.md) {
            Text(label)
                .font(UI.FontToken.label)
                .foregroundStyle(UI.ColorToken.mutedForeground)
                .frame(width: labelWidth, alignment: .leading)
            ShadcnSlider(value: $value, range: range, tint: tint, disabled: disabled)
            Text(valueText)
                .font(UI.FontToken.mono)
                .foregroundStyle(disabled ? UI.ColorToken.subtleForeground : UI.ColorToken.foreground)
                .frame(width: 48, alignment: .trailing)
        }
    }
}

// MARK: - shadcn/ui Stat Card & Color Bar

struct ShadcnStatCard: View {
    let label: String
    let value: String
    var detail: String? = nil
    var accent: Color = UI.ColorToken.foreground

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(UI.FontToken.caption)
                .foregroundStyle(UI.ColorToken.mutedForeground)
            Text(value)
                .font(UI.FontToken.mono)
                .foregroundStyle(accent)
                .lineLimit(1)
            if let detail {
                Text(detail)
                    .font(UI.FontToken.micro)
                    .foregroundStyle(UI.ColorToken.subtleForeground)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, UI.Space.md)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .fill(UI.ColorToken.muted)
        )
        .overlay(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .strokeBorder(UI.ColorToken.border, lineWidth: 1)
        )
    }
}

struct ShadcnColorBar: View {
    let primaryLabel: String
    @Binding var primaryColor: Color
    var showDualControls: Bool = false
    var randomToggle: Binding<Bool>? = nil
    var secondaryColor: Binding<Color>? = nil
    let onSwatchSelected: (MakoRGB) -> Void

    var body: some View {
        HStack(spacing: UI.Space.lg) {
            ColorPicker(primaryLabel, selection: $primaryColor, supportsOpacity: false)
                .font(UI.FontToken.label)
                .foregroundStyle(UI.ColorToken.mutedForeground)

            if showDualControls, let randomToggle {
                HStack(spacing: 6) {
                    Text("随机色")
                        .font(UI.FontToken.label)
                        .foregroundStyle(UI.ColorToken.mutedForeground)
                    ShadcnSwitch(isOn: randomToggle, compact: true)
                }

                if !randomToggle.wrappedValue, let secondaryColor {
                    ColorPicker("副色", selection: secondaryColor, supportsOpacity: false)
                        .font(UI.FontToken.label)
                        .foregroundStyle(UI.ColorToken.mutedForeground)
                }
            }

            Spacer(minLength: UI.Space.sm)

            HStack(spacing: 8) {
                let currentRGB = MakoRGB(swiftUIColor: primaryColor)
                ForEach(UI.ColorToken.quickSwatches, id: \.self) { swatch in
                    let active = (currentRGB == swatch)
                    Button {
                        onSwatchSelected(swatch)
                    } label: {
                        Circle()
                            .fill(swatch.swiftUIColor)
                            .frame(width: 18, height: 18)
                            .padding(2)
                            .overlay(
                                Circle()
                                    .strokeBorder(active ? UI.ColorToken.foreground : UI.ColorToken.border, lineWidth: active ? 1.5 : 1)
                            )
                            .pointerCursor()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Sonner-Style Toast Notification

struct ShadcnToast: View {
    let text: String
    let isError: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isError ? "xmark.circle.fill" : "checkmark.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isError ? UI.ColorToken.destructive : UI.ColorToken.primary)
            Text(text)
                .font(UI.FontToken.label)
                .foregroundStyle(UI.ColorToken.foreground)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .fill(UI.ColorToken.cardElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .strokeBorder(isError ? UI.ColorToken.destructive.opacity(0.45) : UI.ColorToken.borderHover, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
        .padding(UI.Space.lg)
    }
}
