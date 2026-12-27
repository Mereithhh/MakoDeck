import SwiftUI

// MARK: - Layer 2: shadcn/ui Dashboard Sidebar Primitives

struct ShadcnSidebarSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(UI.ColorToken.subtleForeground)
                .padding(.horizontal, 10)
                .padding(.bottom, 2)
            content()
        }
    }
}

struct ShadcnSidebarItem: View {
    let title: String
    let icon: String
    let isSelected: Bool
    var badgeText: String? = nil
    var badgeAccent: Color? = nil
    var isOnlineDot: Bool? = nil
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? UI.ColorToken.primary : (isHovering ? UI.ColorToken.foreground : UI.ColorToken.mutedForeground))
                    .frame(width: 17)

                Text(title)
                    .font(.system(size: 12.5, weight: isSelected ? .medium : .regular))
                    .foregroundStyle(isSelected ? UI.ColorToken.foreground : (isHovering ? UI.ColorToken.foreground : UI.ColorToken.mutedForeground))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let badge = badgeText {
                    Text(badge)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(badgeAccent ?? UI.ColorToken.mutedForeground)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: UI.Radius.xs, style: .continuous)
                                .fill((badgeAccent ?? UI.ColorToken.mutedForeground).opacity(0.12))
                        )
                } else if let online = isOnlineDot {
                    Circle()
                        .fill(online ? UI.ColorToken.primary : UI.ColorToken.subtleForeground.opacity(0.4))
                        .frame(width: 5.5, height: 5.5)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                    .fill(isSelected ? UI.ColorToken.secondary : (isHovering ? UI.ColorToken.muted : .clear))
            )
            .contentShape(RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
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
