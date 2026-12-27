import SwiftUI
import MakoCore

struct ChromaSyncView: View {
    @ObservedObject var vm: MakoViewModel

    var body: some View {
        VStack(spacing: 16) {
            // 1. Live Full-Desk Multi-Device Chroma RGB Stage
            fullDeskStage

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
                                .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(theme.primary.swiftUIColor.opacity(theme.brightness == 0 ? 0.12 : 0.4), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var fullDeskStage: some View {
        let glowColor = vm.previewZones.first?.swiftUIColor ?? RazerTheme.acidGreen
        let activeOpacity = vm.syncEffect == .off ? 0.05 : max(0.18, Double(vm.syncMasterBrightness) / 255.0)

        return ZStack {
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
                        .strokeBorder(glowColor.opacity(0.45), lineWidth: 1)
                )

            // Desk-wide ambient bloom
            Capsule()
                .fill(
                    LinearGradient(
                        colors: vm.previewZones.map(\.swiftUIColor),
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 26)
                .padding(.horizontal, 50)
                .blur(radius: 26)
                .offset(y: 34)
                .opacity(activeOpacity)

            VStack(spacing: 12) {
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(RazerTheme.acidGreen)
                            .frame(width: 7, height: 7)
                            .shadow(color: RazerTheme.acidGreen, radius: 5)
                        Text("RAZER CHROMA DESK // \(vm.connectedRGBCount) RGB DEVICES SYNCED")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                    }
                    Spacer()
                    Text("ZERO SYNAPSE · DIRECT USB HID")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Full-desk visual silhouette: Left Mako X + Huntsman TKL + Basilisk Mouse + Right Mako X
                HStack(alignment: .bottom, spacing: 22) {
                    deskDeviceMini(title: "MAKO X L", online: vm.snapshot.isConnected, glow: vm.previewZones[1].swiftUIColor, activeOpacity: activeOpacity) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(white: 0.12))
                            .frame(width: 58, height: 50)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 1.5).frame(width: 28, height: 28))
                    }

                    // Huntsman V3 Pro TKL
                    deskDeviceMini(title: "HUNTSMAN V3 PRO 8K", online: vm.huntsman.isConnected, glow: glowColor, activeOpacity: activeOpacity) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(white: 0.11))
                            .frame(width: 210, height: 56)
                            .overlay(
                                VStack(spacing: 4) {
                                    ForEach(0..<3, id: \.self) { row in
                                        HStack(spacing: 3) {
                                            ForEach(0..<10, id: \.self) { col in
                                                let zc = vm.previewZones[col].swiftUIColor
                                                RoundedRectangle(cornerRadius: 2)
                                                    .fill(vm.huntsman.isConnected ? zc.opacity(activeOpacity) : Color.white.opacity(0.08))
                                                    .frame(width: 15, height: 9)
                                            }
                                        }
                                    }
                                }
                            )
                    }

                    // Basilisk V3 Pro 35K
                    deskDeviceMini(title: "BASILISK 35K", online: vm.basilisk.isConnected, glow: vm.previewZones[7].swiftUIColor, activeOpacity: activeOpacity) {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color(white: 0.12))
                            .frame(width: 42, height: 60)
                            .overlay(
                                VStack(spacing: 10) {
                                    Capsule()
                                        .fill(vm.basilisk.isConnected ? glowColor.opacity(activeOpacity) : .gray.opacity(0.2))
                                        .frame(width: 5, height: 14)
                                    Circle()
                                        .fill(vm.basilisk.isConnected ? glowColor.opacity(activeOpacity) : .gray.opacity(0.2))
                                        .frame(width: 9, height: 9)
                                }
                            )
                    }

                    deskDeviceMini(title: "MAKO X R", online: vm.snapshot.isConnected, glow: vm.previewZones[8].swiftUIColor, activeOpacity: activeOpacity) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(white: 0.12))
                            .frame(width: 58, height: 50)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 1.5).frame(width: 28, height: 28))
                    }
                }
                .padding(.bottom, 14)
            }
        }
        .frame(height: 158)
    }

    private func deskDeviceMini<Content: View>(title: String, online: Bool, glow: Color, activeOpacity: Double, @ViewBuilder icon: () -> Content) -> some View {
        VStack(spacing: 5) {
            icon()
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(online ? glow.opacity(activeOpacity * 0.7) : Color.white.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: online ? glow.opacity(activeOpacity * 0.65) : .clear, radius: 10, y: 3)
            Text(title)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(online ? .white.opacity(0.75) : .secondary)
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
