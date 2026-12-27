import SwiftUI

// MARK: - Layer 2: shadcn/ui Button Primitive

enum ShadcnButtonVariant {
    case primary       // Razer acid green CTA (use sparingly: max 1 per card/page)
    case secondary     // Zinc-800 subtle filled button
    case outline       // Transparent with zinc-800 hairline border
    case ghost         // No border until hovered
    case selected      // Subtle elevated zinc-800 + acid-green accent border/dot (ideal for option selectors)
    case destructive   // Red subtle destructive action
}

enum ShadcnButtonSize {
    case sm
    case md
    case lg

    var horizontalPadding: CGFloat {
        switch self {
        case .sm: return 10
        case .md: return 12
        case .lg: return 14
        }
    }

    var verticalPadding: CGFloat {
        switch self {
        case .sm: return 5
        case .md: return 7
        case .lg: return 9
        }
    }

    var font: Font {
        switch self {
        case .sm: return .system(size: 11.5, weight: .medium)
        case .md: return .system(size: 12.5, weight: .medium)
        case .lg: return .system(size: 13, weight: .semibold)
        }
    }

    var radius: CGFloat {
        switch self {
        case .sm: return UI.Radius.sm
        case .md: return UI.Radius.md
        case .lg: return UI.Radius.md
        }
    }
}

struct ShadcnButtonStyle: ButtonStyle {
    var variant: ShadcnButtonVariant = .outline
    var size: ShadcnButtonSize = .md
    var fullWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        ShadcnButtonBody(
            configuration: configuration,
            variant: variant,
            size: size,
            fullWidth: fullWidth
        )
    }

    private struct ShadcnButtonBody: View {
        let configuration: Configuration
        let variant: ShadcnButtonVariant
        let size: ShadcnButtonSize
        let fullWidth: Bool
        @State private var isHovering = false

        var body: some View {
            configuration.label
                .font(size.font)
                .lineLimit(1)
                .foregroundStyle(foregroundColor)
                .padding(.horizontal, size.horizontalPadding)
                .padding(.vertical, size.verticalPadding)
                .frame(maxWidth: fullWidth ? .infinity : nil)
                .background(
                    RoundedRectangle(cornerRadius: size.radius, style: .continuous)
                        .fill(backgroundColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size.radius, style: .continuous)
                        .strokeBorder(borderColor, lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: size.radius, style: .continuous))
                .opacity(configuration.isPressed ? 0.86 : 1.0)
                .animation(.easeOut(duration: 0.12), value: isHovering)
                .onHover { hovering in
                    isHovering = hovering
                    if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                }
        }

        private var foregroundColor: Color {
            switch variant {
            case .primary:
                return UI.ColorToken.primaryForeground
            case .secondary:
                return UI.ColorToken.foreground
            case .outline:
                return isHovering ? UI.ColorToken.foreground : UI.ColorToken.foreground.opacity(0.88)
            case .ghost:
                return isHovering ? UI.ColorToken.foreground : UI.ColorToken.mutedForeground
            case .selected:
                return UI.ColorToken.foreground
            case .destructive:
                return UI.ColorToken.destructive
            }
        }

        private var backgroundColor: Color {
            switch variant {
            case .primary:
                return isHovering ? UI.ColorToken.primaryHover : UI.ColorToken.primary
            case .secondary:
                return isHovering ? UI.ColorToken.secondaryHover : UI.ColorToken.secondary
            case .outline:
                return isHovering ? UI.ColorToken.secondary : UI.ColorToken.muted.opacity(0.65)
            case .ghost:
                return isHovering ? UI.ColorToken.secondary : .clear
            case .selected:
                return isHovering ? UI.ColorToken.secondaryHover : UI.ColorToken.secondary
            case .destructive:
                return isHovering ? UI.ColorToken.destructive.opacity(0.20) : UI.ColorToken.destructiveSoft
            }
        }

        private var borderColor: Color {
            switch variant {
            case .primary:
                return UI.ColorToken.primary
            case .secondary:
                return isHovering ? UI.ColorToken.borderHover : UI.ColorToken.border
            case .outline:
                return isHovering ? UI.ColorToken.borderHover : UI.ColorToken.border
            case .ghost:
                return .clear
            case .selected:
                return UI.ColorToken.primary.opacity(0.65)
            case .destructive:
                return UI.ColorToken.destructive.opacity(0.35)
            }
        }
    }
}

// MARK: - Selectable Option Button (shadcn radio-card / segmented pill with crisp Razer accent dot)

struct ShadcnOptionButton: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    let isSelected: Bool
    var accent: Color = UI.ColorToken.primary
    var size: ShadcnButtonSize = .md
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(isSelected ? accent : UI.ColorToken.mutedForeground)
                } else if isSelected {
                    Circle()
                        .fill(accent)
                        .frame(width: 5.5, height: 5.5)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(size.font)
                        .foregroundStyle(isSelected ? UI.ColorToken.foreground : UI.ColorToken.foreground.opacity(0.82))
                        .lineLimit(1)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 10.5))
                            .foregroundStyle(UI.ColorToken.mutedForeground)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, subtitle == nil ? size.verticalPadding : size.verticalPadding + 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: size.radius, style: .continuous)
                    .fill(isSelected ? UI.ColorToken.secondary : (isHovering ? UI.ColorToken.muted : UI.ColorToken.background.opacity(0.45)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: size.radius, style: .continuous)
                    .strokeBorder(
                        isSelected ? accent.opacity(0.60) : (isHovering ? UI.ColorToken.borderHover : UI.ColorToken.border),
                        lineWidth: 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: size.radius, style: .continuous))
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .animation(.easeOut(duration: 0.12), value: isSelected)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}
