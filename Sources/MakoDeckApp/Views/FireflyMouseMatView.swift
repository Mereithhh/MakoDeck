import SwiftUI
import MakoCore

private struct FireflyZonePalette: Identifiable {
    let id: String
    let name: String
    let colors: [MakoRGB]

    init(name: String, hexes: [UInt32]) {
        self.id = name
        self.name = name
        self.colors = FireflyV2ProDriver.normalizeLEDs(hexes.map { MakoRGB(hex: $0) })
    }

    static let presets: [FireflyZonePalette] = [
        FireflyZonePalette(name: "Razer Acid", hexes: [0x14D623, 0x1AD228, 0x20CE2D, 0x26CA32, 0x2CC637, 0x32C23C, 0x38BE41, 0x3EBA46, 0x44D62C, 0x44D62C]),
        FireflyZonePalette(name: "Cyberpunk", hexes: [0xFF007F, 0xFF00AA, 0xC800FF, 0x7A00FF, 0x2B59FF, 0x00A2FF, 0x00E5FF, 0x00FFC8, 0x20FF88, 0x44D62C]),
        FireflyZonePalette(name: "Solar Flare", hexes: [0xFF1E00, 0xFF3C00, 0xFF5E00, 0xFF8800, 0xFFB300, 0xFFB300, 0xFF8800, 0xFF5E00, 0xFF3C00, 0xFF1E00]),
        FireflyZonePalette(name: "Arctic Cyan", hexes: [0x0033FF, 0x0066FF, 0x0099FF, 0x00CCFF, 0x00FFEE, 0x00FFEE, 0x00CCFF, 0x0099FF, 0x0066FF, 0x0033FF]),
        FireflyZonePalette(name: "Sakura Neon", hexes: [0xFF2E93, 0xFF5CAD, 0xFF85C0, 0xFFB3D9, 0xE0C3FC, 0xC8A2FF, 0xA87CFF, 0x8A5CF6, 0xFF5CAD, 0xFF2E93]),
        FireflyZonePalette(name: "Toxic Dual", hexes: [0x44D62C, 0x44D62C, 0x44D62C, 0x44D62C, 0x44D62C, 0x00F0FF, 0x00F0FF, 0x00F0FF, 0x00F0FF, 0x00F0FF])
    ]
}

struct FireflyMouseMatView: View {
    var vm: MakoViewModel

    private let matEffects = FireflyV2ProDriver.supportedEffects
    private let palettes = FireflyZonePalette.presets

    var body: some View {
        let isLit = vm.firefly.brightness > 0 && (vm.firefly.isCustomFrameActive || vm.firefly.chromaEffect != .off)
        let effectLabel: String = {
            if vm.fireflySoftwareEffect != .none { return vm.fireflySoftwareEffect.displayName }
            if vm.firefly.isCustomFrameActive { return "17 区自定义" }
            return vm.firefly.chromaEffect.displayName
        }()

        VStack(alignment: .leading, spacing: UI.Space.lg) {
            ShadcnPageHeader(
                title: "Razer Firefly V2 Pro",
                subtitle: "全表面 LED 发光鼠标垫 · 17 颗独立灯珠 · 固件 \(vm.firefly.firmwareVersion)",
                statusText: vm.firefly.isConnected ? "在线" : "离线",
                statusOnline: vm.firefly.isConnected,
                stats: [
                    ShadcnHeaderStat("\(vm.firefly.brightnessPercent)%", icon: "sun.max", variant: .neutral),
                    ShadcnHeaderStat(effectLabel, variant: .primary)
                ],
                accentStripColors: isLit ? vm.fireflyPreviewLEDs.map(\.swiftUIColor) : nil
            ) {
                Button(isLit ? "熄灯" : "点亮") {
                    vm.toggleFireflyLightingQuick()
                }
                .buttonStyle(ShadcnButtonStyle(variant: isLit ? .outline : .primary, size: .md))
            }

            // 1. Built-in Hardware Effects
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnCardHeader(
                        "硬件内置灯效",
                        description: "由鼠标垫主控独立运行，关闭 App 后依然保持，零 CPU 占用"
                    )

                    ShadcnSliderField(
                        label: "亮度",
                        valueText: "\(vm.firefly.brightnessPercent)%",
                        value: Binding(
                            get: { Double(vm.firefly.brightness) },
                            set: { vm.setFireflyBrightness(UInt8(round($0))) }
                        ),
                        range: 0...255,
                        labelWidth: 48
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 3), spacing: UI.Space.sm) {
                        ForEach(matEffects) { fx in
                            let active = !vm.firefly.isCustomFrameActive && vm.fireflySoftwareEffect == .none && vm.firefly.chromaEffect == fx
                            ShadcnOptionButton(title: fx.displayName, isSelected: active) {
                                vm.setFireflyChromaEffect(fx)
                            }
                        }
                    }

                    if !vm.firefly.isCustomFrameActive && vm.firefly.chromaEffect == .wave {
                        ShadcnSeparator()
                        HStack(spacing: UI.Space.sm) {
                            Text("波浪方向")
                                .font(UI.FontToken.label)
                                .foregroundStyle(UI.ColorToken.mutedForeground)
                            Spacer()
                            ShadcnTabs(
                                tabs: DeskWaveDirection.allCases,
                                selection: Binding(
                                    get: { DeskWaveDirection(rawValue: vm.firefly.waveDirection) ?? .leftToRight },
                                    set: { vm.setFireflyChromaEffect(.wave, waveDirection: $0.rawValue) }
                                ),
                                title: { $0.displayName },
                                fullWidth: false
                            )
                        }
                    } else if !vm.firefly.isCustomFrameActive && [.static, .breathing, .starlight].contains(vm.firefly.chromaEffect) {
                        ShadcnSeparator()
                        ShadcnColorBar(
                            primaryLabel: "主色",
                            primaryColor: Binding(
                                get: { vm.firefly.primaryColor.swiftUIColor },
                                set: { vm.setFireflyChromaEffect(vm.firefly.chromaEffect, primary: MakoRGB(swiftUIColor: $0)) }
                            ),
                            showDualControls: vm.firefly.chromaEffect == .breathing || vm.firefly.chromaEffect == .starlight,
                            randomToggle: Binding(
                                get: { vm.firefly.breathingRandom },
                                set: { vm.setFireflyChromaEffect(vm.firefly.chromaEffect, random: $0) }
                            ),
                            secondaryColor: Binding(
                                get: { vm.firefly.secondaryColor.swiftUIColor },
                                set: { vm.setFireflyChromaEffect(vm.firefly.chromaEffect, secondary: MakoRGB(swiftUIColor: $0)) }
                            ),
                            onSwatchSelected: { swatch in
                                vm.setFireflyChromaEffect(vm.firefly.chromaEffect, primary: swatch)
                            }
                        )
                    }
                }
            }

            // 2. Real-Time 17-LED Flow Engine
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "17 区实时流光",
                        description: "按 15fps 逐帧驱动全部 17 颗独立灯珠"
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 3), spacing: UI.Space.sm) {
                        ForEach(MakoSoftwareChromaEffect.allCases) { fx in
                            ShadcnOptionButton(title: fx.displayName, isSelected: vm.fireflySoftwareEffect == fx) {
                                vm.setFireflySoftwareEffect(fx)
                            }
                        }
                    }
                }
            }

            // 3. Per-LED Custom Studio
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    let safeIdx = min(vm.fireflySelectedLEDIndex, max(0, vm.firefly.ledZones.count - 1))
                    ShadcnCardHeader(
                        "17 颗 LED 逐灯画板",
                        description: "选择任意灯珠单独调色，或一键应用多色静态渐变"
                    ) {
                        ColorPicker("编辑 L\(safeIdx + 1)", selection: Binding(
                            get: { vm.firefly.ledZones[safeIdx].swiftUIColor },
                            set: { vm.setFireflyLEDColor(index: safeIdx, color: MakoRGB(swiftUIColor: $0)) }
                        ), supportsOpacity: false)
                        .font(UI.FontToken.label)
                        .foregroundStyle(UI.ColorToken.mutedForeground)
                    }

                    HStack(spacing: 4) {
                        ForEach(0..<FireflyV2ProDriver.ledCount, id: \.self) { idx in
                            let color = idx < vm.fireflyPreviewLEDs.count
                                ? vm.fireflyPreviewLEDs[idx].swiftUIColor
                                : UI.ColorToken.primary
                            let selected = vm.fireflySelectedLEDIndex == idx
                            Button {
                                vm.fireflySelectedLEDIndex = idx
                            } label: {
                                VStack(spacing: 5) {
                                    RoundedRectangle(cornerRadius: UI.Radius.sm, style: .continuous)
                                        .fill(color)
                                        .frame(height: 28)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: UI.Radius.sm, style: .continuous)
                                                .strokeBorder(selected ? UI.ColorToken.foreground : UI.ColorToken.border, lineWidth: selected ? 2 : 1)
                                        )
                                    Text("\(idx + 1)")
                                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                                        .foregroundStyle(selected ? UI.ColorToken.foreground : UI.ColorToken.subtleForeground)
                                }
                                .contentShape(Rectangle())
                                .pointerCursor()
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    ShadcnSeparator()

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 3), spacing: UI.Space.sm) {
                        ForEach(palettes) { preset in
                            FireflyPaletteTile(preset: preset) {
                                vm.applyFireflyPalette(preset.colors, name: preset.name)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct FireflyPaletteTile: View {
    let preset: FireflyZonePalette
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 7) {
                Text(preset.name)
                    .font(UI.FontToken.label)
                    .foregroundStyle(UI.ColorToken.foreground)
                LinearGradient(colors: preset.colors.map(\.swiftUIColor), startPoint: .leading, endPoint: .trailing)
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
