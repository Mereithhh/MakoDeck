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
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            ShadcnPageHeader(
                title: "Razer Huntsman V3 Pro TKL 8KHz",
                subtitle: "第二代模拟光轴 · 8000Hz HyperPolling · 固件 \(vm.huntsman.firmwareVersion)",
                statusText: vm.huntsman.isConnected ? "在线" : "离线",
                statusOnline: vm.huntsman.isConnected,
                stats: [
                    ShadcnHeaderStat(
                        vm.huntsman.deviceMode.isOnboardHardware ? "板载硬件" : "驱动劫持",
                        variant: vm.huntsman.deviceMode.isOnboardHardware ? .primary : .warning
                    ),
                    ShadcnHeaderStat("\(String(vm.huntsman.pollingRateHz))Hz", variant: .neutral),
                    ShadcnHeaderStat(vm.huntsman.activeProfileSlot.displayName, variant: .outline)
                ]
            )

            ShadcnTabs(
                tabs: SubTab.allCases,
                selection: $subTab,
                title: { $0.rawValue },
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
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            // 1. 8KHz Polling Rate & Game Mode
            HStack(alignment: .top, spacing: UI.Space.lg) {
                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "HyperPolling 轮询率",
                            description: "原生硬件回报率直写，最高 8000Hz (0.125ms)"
                        ) {
                            Text("\(String(vm.huntsman.pollingRateHz)) Hz")
                                .font(UI.FontToken.mono)
                                .foregroundStyle(vm.huntsman.pollingRateHz == 8000 ? UI.ColorToken.primary : UI.ColorToken.foreground)
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 4), spacing: UI.Space.sm) {
                            ForEach(HuntsmanV3ProDriver.supportedPollingRates, id: \.self) { hz in
                                Button(hz >= 1000 ? "\(hz / 1000)K Hz" : "\(hz) Hz") {
                                    vm.setHuntsmanPollingRate(hz)
                                }
                                .buttonStyle(ShadcnButtonStyle(
                                    variant: vm.huntsman.pollingRateHz == hz ? .selected : .outline,
                                    size: .sm,
                                    fullWidth: true
                                ))
                            }
                        }
                    }
                }

                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "游戏模式与硬件状态",
                            description: "开启后屏蔽 Win 键防误触并点亮 Game Mode 指示灯"
                        )

                        ShadcnToggleRow(
                            title: vm.huntsman.gameModeEnabled ? "游戏模式已开启" : "游戏模式已关闭",
                            description: "板载硬件直写 · 实时生效",
                            isOn: Binding(
                                get: { vm.huntsman.gameModeEnabled },
                                set: { vm.setHuntsmanGameMode($0) }
                            )
                        )

                        ShadcnSeparator()

                        HStack(spacing: UI.Space.sm) {
                            ShadcnStatCard(label: "固件版本", value: vm.huntsman.firmwareVersion, accent: UI.ColorToken.primary)
                            ShadcnStatCard(label: "序列号", value: vm.huntsman.serialNumber)
                        }

                        if let fwStatus = vm.firmwareStatus(for: HuntsmanV3ProDriver.productID),
                           fwStatus.state.hasActionableUpdate,
                           let latest = fwStatus.latestVersion {
                            ShadcnAlert(
                                title: "存在较新官方固件 \(latest)",
                                message: fwStatus.macOSFlashNote,
                                icon: "arrow.up.circle",
                                tone: .warning
                            ) {
                                if fwStatus.guideURL != nil {
                                    Button("官方更新页") {
                                        vm.openFirmwareGuide(for: fwStatus)
                                    }
                                    .buttonStyle(ShadcnButtonStyle(variant: .outline, size: .sm))
                                }
                            }
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            // 2. Onboard Analog Profile Slots
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "板载光轴配置档",
                        description: "一键切换 Rapid Trigger 快速触发与模拟摇杆预设"
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 3), spacing: UI.Space.sm) {
                        ForEach(HuntsmanProfileSlot.allCases) { slot in
                            ShadcnOptionButton(
                                title: slot.displayName,
                                subtitle: slot.subtitle,
                                isSelected: vm.huntsman.activeProfileSlot == slot
                            ) {
                                vm.setHuntsmanProfileSlot(slot)
                            }
                        }
                    }
                }
            }

            // 3. Keyboard Backlight Chroma RGB
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "全键 Chroma RGB 背光",
                        description: "独立调节背光亮度、内置灯效与波浪方向"
                    )

                    ShadcnSliderField(
                        label: "亮度",
                        valueText: "\(vm.huntsman.brightnessPercent)%",
                        value: Binding(
                            get: { Double(vm.huntsman.brightness) },
                            set: { vm.setHuntsmanBrightness(UInt8(round($0))) }
                        ),
                        range: 0...255,
                        labelWidth: 48
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 4), spacing: UI.Space.sm) {
                        ForEach(kbEffects) { fx in
                            ShadcnOptionButton(title: fx.displayName, isSelected: vm.huntsman.chromaEffect == fx) {
                                vm.setHuntsmanChromaEffect(fx)
                            }
                        }
                    }

                    if vm.huntsman.chromaEffect == .wave {
                        ShadcnSeparator()
                        HStack(spacing: UI.Space.sm) {
                            Text("波浪方向")
                                .font(UI.FontToken.label)
                                .foregroundStyle(UI.ColorToken.mutedForeground)
                            Spacer()
                            ShadcnTabs(
                                tabs: DeskWaveDirection.allCases,
                                selection: Binding(
                                    get: { DeskWaveDirection(rawValue: vm.huntsman.waveDirection) ?? .leftToRight },
                                    set: { vm.setHuntsmanChromaEffect(.wave, waveDirection: $0.rawValue) }
                                ),
                                title: { $0.displayName },
                                fullWidth: false
                            )
                        }
                    } else if [.static, .breathing, .reactive, .starlight].contains(vm.huntsman.chromaEffect) {
                        ShadcnSeparator()
                        ShadcnColorBar(
                            primaryLabel: "背光主色",
                            primaryColor: Binding(
                                get: { vm.huntsman.primaryColor.swiftUIColor },
                                set: { vm.setHuntsmanChromaEffect(vm.huntsman.chromaEffect, color: MakoRGB(swiftUIColor: $0)) }
                            ),
                            onSwatchSelected: { swatch in
                                vm.setHuntsmanChromaEffect(vm.huntsman.chromaEffect, color: swatch)
                            }
                        )
                    }
                }
            }
        }
    }
}
