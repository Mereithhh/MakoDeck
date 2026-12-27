import SwiftUI
import MakoCore

struct ChromaSyncView: View {
    @Bindable var vm: MakoViewModel

    var body: some View {
        VStack(spacing: 14) {
            // 1. Compact Telemetry Header Bar (replaces toy drawing)
            RazerDeviceHeaderBar(
                title: "Chroma 全桌面灯效同步",
                subtitle: "零 Synapse 后台 · 直连 USB HID 同步控制音箱、键盘与鼠标",
                icon: "sparkles.rectangle.stack.fill",
                isConnected: vm.connectedRGBCount > 0,
                accentColors: vm.syncEffect == .off ? [Color.white.opacity(0.15)] : vm.previewZones.map(\.swiftUIColor),
                metrics: [
                    RazerHeaderMetric("\(vm.connectedRGBCount)/3 RGB 在线", icon: "checkmark.circle.fill", color: RazerTheme.acidGreen),
                    RazerHeaderMetric(vm.syncEffect.displayName, icon: vm.syncEffect.icon, color: RazerTheme.cyberCyan),
                    RazerHeaderMetric("\(Int(round(Double(vm.syncMasterBrightness) / 255.0 * 100)))%", icon: "sun.max.fill", color: .white.opacity(0.85))
                ]
            )

            // 2. Master Brightness + Participation Toggles + Unified Sync Effects
            RazerCard(accentGlow: vm.syncEffect != .off && vm.syncMasterBrightness > 0) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        RazerSectionHeader(
                            "全桌面 Chroma RGB 统一同步引擎",
                            subtitle: "一条指令同步驱动音箱、键盘与鼠标（\(vm.connectedRGBCount)/3 台 RGB 设备在线）",
                            icon: "sparkles.rectangle.stack.fill"
                        )
                        Button(vm.syncMasterBrightness > 0 && vm.syncEffect != .off ? "全桌面熄灯" : "全桌面点亮") {
                            vm.toggleAllDeskLights()
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: vm.syncMasterBrightness > 0 && vm.syncEffect != .off))
                    }

                    // Device Participation Pills
                    HStack(spacing: 10) {
                        syncDeviceToggle(
                            title: "Mako X 音箱",
                            subtitle: vm.snapshot.isConnected ? "10 区底座" : "离线",
                            icon: "hifispeaker.2.fill",
                            online: vm.snapshot.isConnected,
                            isOn: $vm.syncIncludeMako
                        )
                        syncDeviceToggle(
                            title: "Huntsman V3 Pro 8K",
                            subtitle: vm.huntsman.isConnected ? "全键背光" : "离线",
                            icon: "keyboard.fill",
                            online: vm.huntsman.isConnected,
                            isOn: $vm.syncIncludeHuntsman
                        )
                        syncDeviceToggle(
                            title: "Basilisk V3 Pro 35K",
                            subtitle: vm.basilisk.isConnected ? "滚轮+Logo+底座" : "离线",
                            icon: "computermouse.fill",
                            online: vm.basilisk.isConnected,
                            isOn: $vm.syncIncludeBasilisk
                        )
                    }

                    // Master Brightness
                    HStack(spacing: 12) {
                        Text("全局亮度")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 54, alignment: .leading)
                        Slider(
                            value: Binding(
                                get: { Double(vm.syncMasterBrightness) },
                                set: { vm.setUnifiedBrightness(UInt8($0)) }
                            ),
                            in: 0...255,
                            step: 1
                        )
                        .tint(RazerTheme.acidGreen)
                        Text("\(Int(round(Double(vm.syncMasterBrightness) / 255.0 * 100)))%")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                            .frame(width: 42, alignment: .trailing)
                    }

                    // Unified Sync Effects Grid
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(UnifiedChromaEffect.allCases) { fx in
                            Button {
                                vm.applyUnifiedEffect(fx)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: fx.icon)
                                    Text(fx.displayName)
                                    Spacer()
                                }
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.syncEffect == fx))
                        }
                    }

                    // Unified Color Pickers & Swatches
                    if vm.syncEffect == .static || vm.syncEffect == .breathing {
                        Divider().overlay(Color.white.opacity(0.08))
                        HStack(spacing: 16) {
                            ColorPicker("主色", selection: Binding(
                                get: { vm.syncPrimaryColor.swiftUIColor },
                                set: {
                                    vm.syncPrimaryColor = MakoRGB(swiftUIColor: $0)
                                    vm.applyUnifiedEffect(vm.syncEffect)
                                }
                            ), supportsOpacity: false)
                            .font(.system(size: 12, weight: .semibold))

                            if vm.syncEffect == .breathing {
                                Toggle("随机色", isOn: Binding(
                                    get: { vm.syncBreathingRandom },
                                    set: {
                                        vm.syncBreathingRandom = $0
                                        vm.applyUnifiedEffect(.breathing)
                                    }
                                ))
                                .toggleStyle(.switch)
                                .tint(RazerTheme.acidGreen)
                                .font(.system(size: 12))

                                if !vm.syncBreathingRandom {
                                    ColorPicker("副色", selection: Binding(
                                        get: { vm.syncSecondaryColor.swiftUIColor },
                                        set: {
                                            vm.syncSecondaryColor = MakoRGB(swiftUIColor: $0)
                                            vm.applyUnifiedEffect(.breathing)
                                        }
                                    ), supportsOpacity: false)
                                    .font(.system(size: 12, weight: .semibold))
                                }
                            }

                            Spacer()

                            HStack(spacing: 7) {
                                ForEach([MakoRGB.razerGreen, .cyberCyan, .magenta, .fireOrange, .electricBlue, .white], id: \.self) { swatch in
                                    Button {
                                        vm.syncPrimaryColor = swatch
                                        vm.applyUnifiedEffect(vm.syncEffect)
                                    } label: {
                                        Circle()
                                            .fill(swatch.swiftUIColor)
                                            .frame(width: 22, height: 22)
                                            .overlay(Circle().strokeBorder(.white.opacity(0.45), lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }

            // 3. One-Click Full-Desk Ambient Themes
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("全桌面一键氛围主题", subtitle: "同时编排音箱 10 区渐变、键盘背光与鼠标底盘灯效", icon: "wand.and.stars")

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(FullDeskTheme.presets) { theme in
                            Button {
                                vm.applyFullDeskTheme(theme)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(theme.name)
                                            .font(.system(size: 12.5, weight: .bold))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Text("\(Int(round(Double(theme.brightness) / 255.0 * 100)))%")
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(theme.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)

                                    HStack(spacing: 2) {
                                        ForEach(0..<theme.makoZones.count, id: \.self) { i in
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(theme.brightness == 0 ? Color.white.opacity(0.08) : theme.makoZones[i].swiftUIColor)
                                                .frame(height: 6)
                                        }
                                    }
                                }
                                .padding(12)
                                .razerInteractiveTile(
                                    accent: theme.brightness == 0 ? Color.white.opacity(0.35) : theme.primary.swiftUIColor,
                                    isSelected: false,
                                    cornerRadius: 11
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func syncDeviceToggle(title: String, subtitle: String, icon: String, online: Bool, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(online && isOn.wrappedValue ? RazerTheme.acidGreen : .secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 9.5))
                    .foregroundStyle(online ? .secondary : RazerTheme.dangerRed)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(RazerTheme.acidGreen)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(online && isOn.wrappedValue ? RazerTheme.acidGreen.opacity(0.35) : Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}
