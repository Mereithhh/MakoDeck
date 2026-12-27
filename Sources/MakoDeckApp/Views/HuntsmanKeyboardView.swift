import SwiftUI
import MakoCore

struct HuntsmanKeyboardView: View {
    @ObservedObject var vm: MakoViewModel

    private let kbEffects: [Razer25ChromaEffect] = [.off, .static, .breathing, .spectrum, .wave, .reactive, .starlight]

    var body: some View {
        VStack(spacing: 16) {
            // 1. Stylized TKL 8KHz Keyboard Visual Stage
            keyboardStage

            // 2. True 8000Hz HyperPolling & Game Mode
            HStack(alignment: .top, spacing: 14) {
                RazerCard(accentGlow: vm.huntsman.pollingRateHz >= 4000) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            RazerSectionHeader("8KHz HyperPolling 轮询率", subtitle: "原生硬件回报率直写 (0x00/0x40)，最高 8000Hz (0.125ms)", icon: "bolt.horizontal.fill")
                            Text("\(vm.huntsman.pollingRateHz) Hz")
                                .font(.system(size: 16, weight: .black, design: .monospaced))
                                .foregroundStyle(vm.huntsman.pollingRateHz == 8000 ? RazerTheme.acidGreen : RazerTheme.cyberCyan)
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                            ForEach(HuntsmanV3ProDriver.supportedPollingRates, id: \.self) { hz in
                                Button(hz >= 1000 ? "\(hz / 1000)K Hz" : "\(hz) Hz") {
                                    vm.setHuntsmanPollingRate(hz)
                                }
                                .buttonStyle(RazerPillButtonStyle(
                                    isActive: vm.huntsman.pollingRateHz == hz,
                                    accent: hz == 8000 ? RazerTheme.acidGreen : RazerTheme.cyberCyan
                                ))
                            }
                        }
                    }
                }

                RazerCard(accentGlow: vm.huntsman.gameModeEnabled) {
                    VStack(alignment: .leading, spacing: 12) {
                        RazerSectionHeader("游戏模式与硬件状态", subtitle: "开启后屏蔽 Win 键防误触并点亮 Game Mode 指示灯", icon: "gamecontroller.fill")

                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(vm.huntsman.gameModeEnabled ? "游戏模式已开启" : "游戏模式已关闭")
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundStyle(vm.huntsman.gameModeEnabled ? RazerTheme.acidGreen : .white)
                                Text("硬件寄存器 0x03/0x00 · 实时生效")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { vm.huntsman.gameModeEnabled },
                                set: { vm.setHuntsmanGameMode($0) }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .tint(RazerTheme.acidGreen)
                        }
                        .padding(10)
                        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        HStack(spacing: 8) {
                            infoChip("固件版本", vm.huntsman.firmwareVersion)
                            infoChip("序列号", vm.huntsman.serialNumber)
                        }
                    }
                }
            }

            // 3. Onboard Analog Optical Switch Profile Slots
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("第二代模拟光轴 · 板载配置档切换", subtitle: "一键切换 Rapid Trigger 快速触发与模拟摇杆预设 (0x05/0x04)", icon: "switch.2")

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                        ForEach(HuntsmanProfileSlot.allCases) { slot in
                            let active = vm.huntsman.activeProfileSlot == slot
                            Button {
                                vm.setHuntsmanProfileSlot(slot)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("SLOT \(slot.rawValue)")
                                        .font(.system(size: 9, weight: .black, design: .monospaced))
                                        .foregroundStyle(active ? Color.black.opacity(0.75) : RazerTheme.acidGreen)
                                    Text(slot.displayName)
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundStyle(active ? Color.black : .white)
                                        .lineLimit(1)
                                    Text(slot.subtitle)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(active ? Color.black.opacity(0.7) : .secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(active ? RazerTheme.acidGreen : RazerTheme.bgCardElevated)
                                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(active ? RazerTheme.acidGreen : Color.white.opacity(0.08), lineWidth: 1))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // 4. Keyboard Chroma Backlight Controls
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("键盘全键 Chroma RGB 背光", subtitle: "独立调节背光亮度与内置灯效（支持波浪方向与按键响应）", icon: "sparkles")

                    HStack(spacing: 12) {
                        Text("亮度")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 34, alignment: .leading)
                        Slider(
                            value: Binding(
                                get: { Double(vm.huntsman.brightness) },
                                set: { vm.setHuntsmanBrightness(UInt8($0)) }
                            ),
                            in: 0...255,
                            step: 1
                        )
                        .tint(RazerTheme.acidGreen)
                        Text("\(vm.huntsman.brightnessPercent)%")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                            .frame(width: 42, alignment: .trailing)
                    }

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(kbEffects) { fx in
                            Button(fx.displayName) {
                                vm.setHuntsmanChromaEffect(fx)
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.huntsman.chromaEffect == fx))
                        }
                    }

                    if vm.huntsman.chromaEffect == .wave {
                        HStack(spacing: 8) {
                            Text("波浪方向：")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Button("向左 → 右") { vm.setHuntsmanChromaEffect(.wave, waveDirection: 1) }
                                .buttonStyle(RazerPillButtonStyle(isActive: vm.huntsman.waveDirection == 1))
                            Button("向右 → 左") { vm.setHuntsmanChromaEffect(.wave, waveDirection: 2) }
                                .buttonStyle(RazerPillButtonStyle(isActive: vm.huntsman.waveDirection == 2))
                        }
                    } else if [.static, .breathing, .reactive, .starlight].contains(vm.huntsman.chromaEffect) {
                        ColorPicker("背光主色", selection: Binding(
                            get: { vm.huntsman.primaryColor.swiftUIColor },
                            set: { vm.setHuntsmanChromaEffect(vm.huntsman.chromaEffect, color: MakoRGB(swiftUIColor: $0)) }
                        ), supportsOpacity: false)
                        .font(.system(size: 12, weight: .semibold))
                    }
                }
            }
        }
    }

    private var keyboardStage: some View {
        let glow = vm.huntsman.chromaEffect == .off ? Color.gray : vm.huntsman.primaryColor.swiftUIColor
        let br = max(0.15, Double(vm.huntsman.brightness) / 255.0)

        return ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.08), Color(red: 0.08, green: 0.10, blue: 0.13)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(RazerTheme.acidGreen.opacity(vm.huntsman.isConnected ? 0.45 : 0.12), lineWidth: 1))

            Capsule().fill(glow.opacity(br * 0.28)).frame(width: 280, height: 28).blur(radius: 24).offset(y: 22)

            VStack(spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Circle().fill(vm.huntsman.isConnected ? RazerTheme.acidGreen : RazerTheme.dangerRed).frame(width: 7, height: 7)
                        Text(vm.huntsman.isConnected ? "RAZER HUNTSMAN V3 PRO TKL 8KHZ // ONLINE" : "RAZER HUNTSMAN V3 PRO TKL 8KHZ // OFFLINE")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(vm.huntsman.isConnected ? RazerTheme.acidGreen : .secondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        badge("\(vm.huntsman.pollingRateHz)Hz", vm.huntsman.pollingRateHz == 8000 ? RazerTheme.acidGreen : RazerTheme.cyberCyan)
                        badge(vm.huntsman.gameModeEnabled ? "GAME MODE" : "NORMAL", vm.huntsman.gameModeEnabled ? RazerTheme.acidGreen : .secondary)
                        badge(vm.huntsman.activeProfileSlot.displayName, .white.opacity(0.85))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Stylized TKL RGB Key Matrix
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(white: 0.09))
                    .frame(width: 310, height: 76)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(glow.opacity(0.5), lineWidth: 1))
                    .overlay(
                        VStack(spacing: 4) {
                            ForEach(0..<4, id: \.self) { row in
                                HStack(spacing: 4) {
                                    ForEach(0..<12, id: \.self) { col in
                                        let c = vm.huntsman.chromaEffect == .spectrum || vm.huntsman.chromaEffect == .wave
                                            ? vm.previewZones[col % 10].swiftUIColor
                                            : glow
                                        RoundedRectangle(cornerRadius: 2.5)
                                            .fill(vm.huntsman.isConnected ? c.opacity(br * 0.85) : Color.white.opacity(0.08))
                                            .frame(width: (row == 3 && col == 5) ? 44 : 18, height: 11)
                                    }
                                }
                            }
                        }
                    )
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

    private func infoChip(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(k).font(.system(size: 9.5)).foregroundStyle(.secondary)
            Text(v).font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(.white).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 8))
    }
}
