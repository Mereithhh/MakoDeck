import SwiftUI
import MakoCore

struct BasiliskMouseView: View {
    @ObservedObject var vm: MakoViewModel

    private let quickDPIs = [400, 800, 1600, 3200, 6400]
    private let mouseEffects: [Razer25ChromaEffect] = [.off, .static, .breathing, .spectrum, .wave]

    var body: some View {
        VStack(spacing: 16) {
            // 1. Basilisk V3 Pro 35K Visual Stage
            mouseStage

            // 2. DPI Control Studio & 5-Stage Onboard Matrix
            RazerCard(accentGlow: vm.basilisk.isConnected) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        RazerSectionHeader("Focus Pro 35K 光学传感器 · DPI 控制台", subtitle: "实时调节 100 – 35,000 DPI，同步写入鼠标 5 档板载内存", icon: "scope")
                        Text("\(vm.basilisk.dpiX) DPI")
                            .font(.system(size: 18, weight: .black, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                    }

                    // 5-Stage Selector
                    HStack(spacing: 8) {
                        ForEach(0..<vm.basilisk.dpiStages.count, id: \.self) { idx in
                            let stage = idx + 1
                            let val = vm.basilisk.dpiStages[idx]
                            Button {
                                vm.selectBasiliskDPIStage(stage)
                            } label: {
                                VStack(spacing: 2) {
                                    Text("STAGE \(stage)")
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .opacity(0.75)
                                    Text("\(val)")
                                        .font(.system(size: 13, weight: .black, design: .monospaced))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.basilisk.activeDPIStage == stage))
                        }
                    }

                    // Live DPI Slider
                    HStack(spacing: 12) {
                        Text("微调")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Slider(
                            value: Binding(
                                get: { Double(vm.basilisk.dpiX) },
                                set: { vm.setBasiliskDPI(Int($0)) }
                            ),
                            in: 100...16000,
                            step: 50
                        )
                        .tint(RazerTheme.acidGreen)
                    }

                    // Quick DPI Presets
                    HStack(spacing: 8) {
                        ForEach(quickDPIs, id: \.self) { dpi in
                            Button("\(dpi)") {
                                vm.setBasiliskDPI(dpi)
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.basilisk.dpiX == dpi))
                        }
                        Spacer()
                        HStack(spacing: 6) {
                            Text("轮询率:")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary)
                            ForEach([125, 500, 1000], id: \.self) { hz in
                                Button("\(hz)Hz") {
                                    vm.setBasiliskPollingRate(hz)
                                }
                                .buttonStyle(RazerPillButtonStyle(isActive: vm.basilisk.pollingRateHz == hz, accent: RazerTheme.cyberCyan))
                            }
                        }
                    }
                }
            }

            // 3. HyperScroll Tilt Wheel + Wireless Power & Battery
            HStack(alignment: .top, spacing: 14) {
                // HyperScroll Smart-Reel Wheel
                RazerCard {
                    VStack(alignment: .leading, spacing: 12) {
                        RazerSectionHeader("HyperScroll 智能滚轮", subtitle: "一键切换段落感与无极疾速滚轮", icon: "arrow.up.arrow.down.circle.fill")

                        HStack(spacing: 8) {
                            ForEach(BasiliskScrollMode.allCases) { mode in
                                Button(mode.displayName) {
                                    vm.setBasiliskScrollMode(mode)
                                }
                                .buttonStyle(RazerPillButtonStyle(isActive: vm.basilisk.scrollMode == mode))
                                .frame(maxWidth: .infinity)
                            }
                        }

                        Divider().overlay(Color.white.opacity(0.08))

                        Toggle(isOn: Binding(
                            get: { vm.basilisk.smartReelEnabled },
                            set: { vm.setBasiliskSmartReel($0) }
                        )) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Smart-Reel 智能自动切换")
                                    .font(.system(size: 12, weight: .semibold))
                                Text("快速拨动滚轮时自动从段落切换为无极滚动")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .toggleStyle(.switch)
                        .tint(RazerTheme.acidGreen)

                        Toggle(isOn: Binding(
                            get: { vm.basilisk.scrollAccelEnabled },
                            set: { vm.setBasiliskScrollAccel($0) }
                        )) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("滚轮加速度 (Scroll Acceleration)")
                                    .font(.system(size: 12, weight: .semibold))
                                Text("越快滚动页面翻滚距离越大")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .toggleStyle(.switch)
                        .tint(RazerTheme.cyberCyan)
                    }
                }

                // Wireless Battery & Power Saving
                RazerCard {
                    VStack(alignment: .leading, spacing: 12) {
                        RazerSectionHeader("电量与无线省电", subtitle: vm.basilisk.isCharging ? "正在充电 / 有线满电状态" : "无线电池供电", icon: "battery.100.bolt")

                        HStack {
                            Text("\(vm.basilisk.batteryPercent)%")
                                .font(.system(size: 24, weight: .black, design: .monospaced))
                                .foregroundStyle(vm.basilisk.batteryPercent > 25 ? RazerTheme.acidGreen : RazerTheme.dangerRed)
                            if vm.basilisk.isCharging {
                                Label("充电中", systemImage: "bolt.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(RazerTheme.acidGreen)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(RazerTheme.acidGreen.opacity(0.14), in: Capsule())
                            }
                            Spacer()
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("闲置休眠时长")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("\(vm.basilisk.idleSleepSeconds / 60) 分钟")
                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(RazerTheme.acidGreen)
                            }
                            HStack(spacing: 6) {
                                ForEach([1, 3, 5, 10, 15], id: \.self) { m in
                                    Button("\(m)m") {
                                        vm.setBasiliskIdleSleep(minutes: m)
                                    }
                                    .buttonStyle(RazerPillButtonStyle(isActive: vm.basilisk.idleSleepSeconds == m * 60))
                                }
                            }
                        }
                    }
                }
            }

            // 4. 3-Region Chroma RGB (Scroll Wheel / Logo / Underglow)
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("鼠标三区独立 Chroma RGB", subtitle: "滚轮 (0x01) · Logo (0x04) · 11 区底盘环光 (0x0A)", icon: "sparkles")

                    HStack(spacing: 8) {
                        ForEach(mouseEffects) { fx in
                            Button(fx.displayName) {
                                vm.setBasiliskChromaEffect(fx)
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.basilisk.chromaEffect == fx))
                            .frame(maxWidth: .infinity)
                        }
                    }

                    if vm.basilisk.chromaEffect == .static || vm.basilisk.chromaEffect == .breathing {
                        ColorPicker("鼠标灯光主色", selection: Binding(
                            get: { vm.basilisk.primaryColor.swiftUIColor },
                            set: { vm.setBasiliskChromaEffect(vm.basilisk.chromaEffect, color: MakoRGB(swiftUIColor: $0)) }
                        ), supportsOpacity: false)
                        .font(.system(size: 12, weight: .semibold))
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    regionSlider("底盘环光", value: vm.basilisk.brightnessUnderglow) { vm.setBasiliskRegionBrightness(region: 0x0A, value: $0) }
                    regionSlider("滚轮灯效", value: vm.basilisk.brightnessScroll) { vm.setBasiliskRegionBrightness(region: 0x01, value: $0) }
                    regionSlider("Logo 灯效", value: vm.basilisk.brightnessLogo) { vm.setBasiliskRegionBrightness(region: 0x04, value: $0) }
                }
            }
        }
    }

    private func regionSlider(_ title: String, value: UInt8, onChange: @escaping (UInt8) -> Void) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 60, alignment: .leading)
            Slider(value: Binding(get: { Double(value) }, set: { onChange(UInt8($0)) }), in: 0...255, step: 1)
                .tint(RazerTheme.acidGreen)
            Text("\(Int(round(Double(value) / 255.0 * 100)))%")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .frame(width: 38, alignment: .trailing)
        }
    }

    private var mouseStage: some View {
        let glow = vm.basilisk.chromaEffect == .off ? Color.gray : vm.basilisk.primaryColor.swiftUIColor
        return ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.08), Color(red: 0.08, green: 0.10, blue: 0.13)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(RazerTheme.acidGreen.opacity(vm.basilisk.isConnected ? 0.45 : 0.12), lineWidth: 1))

            Capsule().fill(glow.opacity(0.28)).frame(width: 110, height: 34).blur(radius: 22).offset(y: 26)

            VStack(spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Circle().fill(vm.basilisk.isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed).frame(width: 7, height: 7)
                        Text(vm.basilisk.isConnected ? "RAZER BASILISK V3 PRO 35K // ONLINE" : "RAZER BASILISK V3 PRO 35K // OFFLINE")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(vm.basilisk.isConnected ? RazerTheme.acidGreen : .secondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        badge("\(vm.basilisk.dpiX) DPI", RazerTheme.acidGreen)
                        badge("\(vm.basilisk.pollingRateHz)Hz", RazerTheme.cyberCyan)
                        badge("\(vm.basilisk.batteryPercent)%", RazerTheme.acidGreen)
                        badge(vm.basilisk.scrollMode.shortName, .white.opacity(0.8))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Mouse silhouette
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.17), Color(white: 0.07)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 58, height: 82)
                    .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(glow.opacity(0.7), lineWidth: 1.5))
                    .overlay(
                        VStack(spacing: 16) {
                            Capsule().fill(glow).frame(width: 7, height: 18).shadow(color: glow, radius: 5)
                            Circle().fill(glow).frame(width: 11, height: 11).shadow(color: glow, radius: 6)
                        }
                    )
                    .shadow(color: glow.opacity(0.45), radius: 14, y: 4)
                    .padding(.bottom, 12)
            }
        }
        .frame(height: 152)
    }

    private func badge(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(color.opacity(0.12), in: Capsule())
            .overlay(Capsule().strokeBorder(color.opacity(0.3), lineWidth: 0.7))
    }
}
