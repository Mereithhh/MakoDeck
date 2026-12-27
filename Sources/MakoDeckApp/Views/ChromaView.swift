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
    @ObservedObject var vm: MakoViewModel

    private let palettes = ZonePalette.presets

    var body: some View {
        VStack(spacing: 16) {
            // 1. Brightness + Hardware Built-in Effects
            RazerCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        RazerSectionHeader("硬件内置 Chroma 灯效", subtitle: "直接由音箱主控运行，关闭 App 后依然保留", icon: "sparkles")
                        Button(vm.snapshot.chroma.brightness > 0 ? "熄灯" : "点亮") {
                            vm.toggleLightingQuick()
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: vm.snapshot.chroma.brightness > 0))
                    }

                    // Brightness bar
                    HStack(spacing: 12) {
                        Text("亮度")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 34, alignment: .leading)
                        Slider(
                            value: Binding(
                                get: { Double(vm.snapshot.chroma.brightness) },
                                set: { vm.setBrightness(UInt8($0)) }
                            ),
                            in: 0...255,
                            step: 1
                        )
                        .tint(RazerTheme.acidGreen)
                        Text("\(vm.snapshot.chroma.brightnessPercent)%")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                            .frame(width: 42, alignment: .trailing)
                    }

                    // Built-in Mode Selector
                    HStack(spacing: 8) {
                        ForEach(MakoHardwareChromaMode.allCases) { mode in
                            let active = vm.snapshot.chroma.mode == mode && vm.softwareEffect == .none
                            Button {
                                vm.setHardwareChromaMode(mode)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: mode.symbolName)
                                    Text(mode.displayName)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: active))
                        }
                    }

                    // Color pickers for Static / Breathing
                    if vm.snapshot.chroma.mode == .static || vm.snapshot.chroma.mode == .breathing {
                        Divider().overlay(Color.white.opacity(0.08))
                        HStack(spacing: 18) {
                            ColorPicker("主色", selection: Binding(
                                get: { vm.snapshot.chroma.primaryColor.swiftUIColor },
                                set: { vm.setPrimaryColor(MakoRGB(swiftUIColor: $0)) }
                            ), supportsOpacity: false)
                            .font(.system(size: 12, weight: .semibold))

                            if vm.snapshot.chroma.mode == .breathing {
                                Toggle("随机循环色", isOn: Binding(
                                    get: { vm.snapshot.chroma.breathingRandom },
                                    set: {
                                        vm.snapshot.chroma.breathingRandom = $0
                                        vm.setHardwareChromaMode(.breathing)
                                    }
                                ))
                                .toggleStyle(.switch)
                                .tint(RazerTheme.acidGreen)
                                .font(.system(size: 12))

                                if !vm.snapshot.chroma.breathingRandom {
                                    ColorPicker("副色", selection: Binding(
                                        get: { vm.snapshot.chroma.secondaryColor.swiftUIColor },
                                        set: { vm.setSecondaryColor(MakoRGB(swiftUIColor: $0)) }
                                    ), supportsOpacity: false)
                                    .font(.system(size: 12, weight: .semibold))
                                }
                            }

                            Spacer()

                            // Quick Razer color swatches
                            HStack(spacing: 6) {
                                ForEach([MakoRGB.razerGreen, .cyberCyan, .magenta, .fireOrange, .electricBlue, .white], id: \.self) { swatch in
                                    Button {
                                        vm.setPrimaryColor(swatch)
                                    } label: {
                                        Circle()
                                            .fill(swatch.swiftUIColor)
                                            .frame(width: 20, height: 20)
                                            .overlay(Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }

            // 2. Software Real-Time 10-Zone Chroma Engine
            RazerCard(accentGlow: vm.softwareEffect != .none) {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("10 区实时流光引擎", subtitle: "通过 HID Custom Frame (0F/03) 实时驱动 10 颗底座 RGB 灯珠", icon: "flame.fill")

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(MakoSoftwareChromaEffect.allCases) { fx in
                            Button {
                                vm.setSoftwareEffect(fx)
                            } label: {
                                HStack {
                                    Circle()
                                        .fill(vm.softwareEffect == fx ? Color.black : RazerTheme.acidGreen)
                                        .frame(width: 6, height: 6)
                                    Text(fx.displayName)
                                    Spacer()
                                }
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.softwareEffect == fx))
                        }
                    }
                }
            }

            // 3. Per-Zone 10-LED Custom Studio + Gradient Presets
            RazerCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        RazerSectionHeader("10 区逐灯自定义画板", subtitle: "点击下方任意灯珠单独调色，或一键套用电竞渐变主题", icon: "paintpalette.fill")
                        ColorPicker("编辑 Zone #\(vm.selectedZoneIndex + 1)", selection: Binding(
                            get: { vm.snapshot.chroma.zones[vm.selectedZoneIndex].swiftUIColor },
                            set: { vm.setZoneColor(index: vm.selectedZoneIndex, color: MakoRGB(swiftUIColor: $0)) }
                        ), supportsOpacity: false)
                        .font(.system(size: 12, weight: .semibold))
                    }

                    // 10 clickable LED zone pads (Left 1-5 | Right 6-10)
                    HStack(spacing: 14) {
                        zoneGroup(title: "LEFT SPEAKER (Z1–Z5)", range: 0..<5)
                        zoneGroup(title: "RIGHT SPEAKER (Z6–Z10)", range: 5..<10)
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    // Curated 10-zone multi-color presets
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(palettes, id: \.name) { preset in
                            Button {
                                vm.applyZonePalette(preset.zones, name: preset.name)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(preset.name)
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundStyle(.white)
                                    HStack(spacing: 2) {
                                        ForEach(0..<preset.zones.count, id: \.self) { i in
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(preset.zones[i].swiftUIColor)
                                                .frame(height: 8)
                                        }
                                    }
                                }
                                .padding(10)
                                .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func zoneGroup(title: String, range: Range<Int>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(range, id: \.self) { idx in
                    let color = vm.snapshot.chroma.zones[idx].swiftUIColor
                    let selected = vm.selectedZoneIndex == idx
                    Button {
                        vm.selectedZoneIndex = idx
                    } label: {
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(color)
                                .frame(height: 30)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(selected ? Color.white : Color.white.opacity(0.18), lineWidth: selected ? 2 : 1)
                                )
                                .shadow(color: color.opacity(0.55), radius: selected ? 8 : 3)
                            Text("Z\(idx + 1)")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(selected ? RazerTheme.acidGreen : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}
