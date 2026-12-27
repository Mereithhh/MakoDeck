import SwiftUI
import MakoCore

struct HuntsmanKeyboardView: View {
    var vm: MakoViewModel

    private enum SubTab: String, CaseIterable, Identifiable {
        case keymap = "深度改键与滚轮"
        case overview = "性能、配置档与灯效"
        var id: String { rawValue }
        var icon: String { self == .keymap ? "dial.high.fill" : "bolt.horizontal.fill" }
    }

    @State private var subTab: SubTab = .keymap
    private let kbEffects: [Razer25ChromaEffect] = [.off, .static, .breathing, .spectrum, .wave, .reactive, .starlight]

    var body: some View {
        VStack(spacing: 14) {
            // Compact Telemetry Header Bar (zero toy drawings)
            let glow = vm.huntsman.chromaEffect == .off ? RazerTheme.acidGreen : vm.huntsman.primaryColor.swiftUIColor
            RazerDeviceHeaderBar(
                title: "Razer Huntsman V3 Pro TKL 8KHz",
                subtitle: "第二代模拟光轴 · VID 1532:02D0 · 固件 \(vm.huntsman.firmwareVersion)",
                icon: "keyboard.fill",
                isConnected: vm.huntsman.isConnected,
                accentColor: glow,
                metrics: [
                    RazerHeaderMetric(
                        vm.huntsman.deviceMode.isOnboardHardware ? "ONBOARD HW" : "DRIVER MODE",
                        icon: vm.huntsman.deviceMode.isOnboardHardware ? "cpu.fill" : "exclamationmark.triangle.fill",
                        color: vm.huntsman.deviceMode.isOnboardHardware ? RazerTheme.acidGreen : RazerTheme.warningAmber
                    ),
                    RazerHeaderMetric("\(vm.huntsman.pollingRateHz)Hz", icon: "bolt.horizontal.fill", color: vm.huntsman.pollingRateHz == 8000 ? RazerTheme.acidGreen : RazerTheme.cyberCyan),
                    RazerHeaderMetric(vm.huntsman.activeProfileSlot.displayName, color: .white.opacity(0.85))
                ]
            )

            RazerSegmentedBar(
                tabs: SubTab.allCases,
                selection: $subTab,
                label: { $0.rawValue },
                icon: { $0.icon }
            )

            if subTab == .keymap {
                HuntsmanKeymapView(vm: vm)
            } else {
                overviewSections
            }
        }
    }

    private var overviewSections: some View {
        VStack(spacing: 14) {
            // 1. True 8000Hz HyperPolling & Game Mode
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

            // 2. Onboard Analog Optical Switch Profile Slots
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("第二代模拟光轴 · 板载配置档切换", subtitle: "一键切换 Rapid Trigger 快速触发与模拟摇杆预设 (0x05/0x04)", icon: "switch.2")

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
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
                                .razerInteractiveTile(accent: RazerTheme.acidGreen, isSelected: active, cornerRadius: 10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // 3. Keyboard Chroma Backlight Controls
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
