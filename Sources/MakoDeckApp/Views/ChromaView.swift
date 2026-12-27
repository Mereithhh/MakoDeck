import SwiftUI
import MakoCore

private struct ZonePalette: Identifiable {
    let id: String
    let name: String
    let zones: [MakoRGB]

    init(name: String, hexes: [UInt32]) {
        self.id = name
        self.name = name
        self.zones = hexes.map { MakoRGB(hex: $0) }
    }

    static let presets: [ZonePalette] = [
        ZonePalette(name: "Razer Acid", hexes: [0x14D623, 0x1AD228, 0x20CE2D, 0x26CA32, 0x2CC637, 0x32C23C, 0x38BE41, 0x3EBA46, 0x44D62C, 0x44D62C]),
        ZonePalette(name: "Cyberpunk", hexes: [0xFF007F, 0xFF00AA, 0xC800FF, 0x7A00FF, 0x2B59FF, 0x00A2FF, 0x00E5FF, 0x00FFC8, 0x20FF88, 0x44D62C]),
        ZonePalette(name: "Solar Flare", hexes: [0xFF1E00, 0xFF3C00, 0xFF5E00, 0xFF8800, 0xFFB300, 0xFFB300, 0xFF8800, 0xFF5E00, 0xFF3C00, 0xFF1E00]),
        ZonePalette(name: "Arctic Cyan", hexes: [0x0033FF, 0x0066FF, 0x0099FF, 0x00CCFF, 0x00FFEE, 0x00FFEE, 0x00CCFF, 0x0099FF, 0x0066FF, 0x0033FF]),
        ZonePalette(name: "Sakura Neon", hexes: [0xFF2E93, 0xFF5CAD, 0xFF85C0, 0xFFB3D9, 0xE0C3FC, 0xC8A2FF, 0xA87CFF, 0x8A5CF6, 0xFF5CAD, 0xFF2E93]),
        ZonePalette(name: "Toxic Dual", hexes: [0x44D62C, 0x44D62C, 0x44D62C, 0x44D62C, 0x44D62C, 0x00F0FF, 0x00F0FF, 0x00F0FF, 0x00F0FF, 0x00F0FF])
    ]
}

struct ChromaView: View {
    var vm: MakoViewModel

    private let palettes = ZonePalette.presets

    var body: some View {
        let isLit = vm.snapshot.chroma.brightness > 0 && vm.snapshot.chroma.mode != .off

        VStack(alignment: .leading, spacing: UI.Space.lg) {
            // 1. Hardware Built-in Effects
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnCardHeader(
                        "硬件内置灯效",
                        description: "由音箱主控独立运行，关闭 App 后依然保持，零 CPU 占用"
                    ) {
                        Button(isLit ? "熄灯" : "点亮") {
                            vm.toggleLightingQuick()
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: isLit ? .outline : .primary, size: .sm))
                    }

                    ShadcnSliderField(
                        label: "亮度",
                        valueText: "\(vm.snapshot.chroma.brightnessPercent)%",
                        value: Binding(
                            get: { Double(vm.snapshot.chroma.brightness) },
                            set: { vm.setBrightness(UInt8(round($0))) }
                        ),
                        range: 0...255,
                        labelWidth: 48
                    )

                    HStack(spacing: UI.Space.sm) {
                        ForEach(MakoHardwareChromaMode.allCases) { mode in
                            let active = vm.snapshot.chroma.mode == mode && vm.softwareEffect == .none
                            ShadcnOptionButton(
                                title: mode.displayName,
                                icon: mode.symbolName,
                                isSelected: active
                            ) {
                                vm.setHardwareChromaMode(mode)
                            }
                        }
                    }

                    if vm.snapshot.chroma.mode == .static || vm.snapshot.chroma.mode == .breathing {
                        ShadcnSeparator()
                        ShadcnColorBar(
                            primaryLabel: "主色",
                            primaryColor: Binding(
                                get: { vm.snapshot.chroma.primaryColor.swiftUIColor },
                                set: { vm.setPrimaryColor(MakoRGB(swiftUIColor: $0)) }
                            ),
                            showDualControls: vm.snapshot.chroma.mode == .breathing,
                            randomToggle: Binding(
                                get: { vm.snapshot.chroma.breathingRandom },
                                set: {
                                    vm.snapshot.chroma.breathingRandom = $0
                                    vm.setHardwareChromaMode(.breathing)
                                }
                            ),
                            secondaryColor: Binding(
                                get: { vm.snapshot.chroma.secondaryColor.swiftUIColor },
                                set: { vm.setSecondaryColor(MakoRGB(swiftUIColor: $0)) }
                            ),
                            onSwatchSelected: { swatch in
                                vm.setPrimaryColor(swatch)
                            }
                        )
                    }
                }
            }

            // 2. Real-Time 10-Zone Flow Engine
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "10 区实时流光",
                        description: "按 15fps 逐帧驱动左右音箱 10 颗底座灯珠"
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 3), spacing: UI.Space.sm) {
                        ForEach(MakoSoftwareChromaEffect.allCases) { fx in
                            ShadcnOptionButton(title: fx.displayName, isSelected: vm.softwareEffect == fx) {
                                vm.setSoftwareEffect(fx)
                            }
                        }
                    }
                }
            }

            // 3. Per-Zone Custom Studio
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnCardHeader(
                        "10 区逐灯画板",
                        description: "点击任意灯珠单独调色，或一键应用多色静态渐变"
                    ) {
                        ColorPicker("编辑 Z\(vm.selectedZoneIndex + 1)", selection: Binding(
                            get: { vm.snapshot.chroma.zones[vm.selectedZoneIndex].swiftUIColor },
                            set: { vm.setZoneColor(index: vm.selectedZoneIndex, color: MakoRGB(swiftUIColor: $0)) }
                        ), supportsOpacity: false)
                        .font(UI.FontToken.label)
                        .foregroundStyle(UI.ColorToken.mutedForeground)
                    }

                    HStack(spacing: UI.Space.lg) {
                        zoneGroup(title: "LEFT SPEAKER · Z1–Z5", range: 0..<5)
                        zoneGroup(title: "RIGHT SPEAKER · Z6–Z10", range: 5..<10)
                    }

                    ShadcnSeparator()

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 3), spacing: UI.Space.sm) {
                        ForEach(palettes, id: \.name) { preset in
                            MakoPaletteTile(preset: preset) {
                                vm.applyZonePalette(preset.zones, name: preset.name)
                            }
                        }
                    }
                }
            }
        }
    }

    private func zoneGroup(title: String, range: Range<Int>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(UI.FontToken.monoSmall)
                .foregroundStyle(UI.ColorToken.subtleForeground)
            HStack(spacing: 6) {
                ForEach(range, id: \.self) { idx in
                    let color = vm.snapshot.chroma.zones[idx].swiftUIColor
                    let selected = vm.selectedZoneIndex == idx
                    Button {
                        vm.selectedZoneIndex = idx
                    } label: {
                        VStack(spacing: 5) {
                            RoundedRectangle(cornerRadius: UI.Radius.sm, style: .continuous)
                                .fill(color)
                                .frame(height: 28)
                                .overlay(
                                    RoundedRectangle(cornerRadius: UI.Radius.sm, style: .continuous)
                                        .strokeBorder(selected ? UI.ColorToken.foreground : UI.ColorToken.border, lineWidth: selected ? 2 : 1)
                                )
                            Text("Z\(idx + 1)")
                                .font(UI.FontToken.monoSmall)
                                .foregroundStyle(selected ? UI.ColorToken.foreground : UI.ColorToken.subtleForeground)
                        }
                        .contentShape(Rectangle())
                        .pointerCursor()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct MakoPaletteTile: View {
    let preset: ZonePalette
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 7) {
                Text(preset.name)
                    .font(UI.FontToken.label)
                    .foregroundStyle(UI.ColorToken.foreground)
                LinearGradient(colors: preset.zones.map(\.swiftUIColor), startPoint: .leading, endPoint: .trailing)
                    .frame(height: 4)
                    .clipShape(Capsule())
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                    .fill(isHovering ? UI.ColorToken.secondary : UI.ColorToken.muted)
            )
            .overlay(
                RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                    .strokeBorder(isHovering ? UI.ColorToken.borderHover : UI.ColorToken.border, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}
