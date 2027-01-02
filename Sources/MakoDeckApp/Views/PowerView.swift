import SwiftUI
import MakoCore

struct PowerView: View {
    var vm: MakoViewModel

    private let timeoutPresets = [5, 15, 30, 45, 60, 120]

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            // 1. Hardware Auto-Sleep Configuration
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnCardHeader(
                        "固件自动休眠守护",
                        description: "直接读写音箱板载固件开关，断电与重启均持久生效"
                    )

                    ShadcnToggleRow(
                        title: "硬件自动休眠开关",
                        description: vm.snapshot.autoSleepEnabled
                            ? "当前已开启：无音频 \(vm.snapshot.sleepTimeoutSeconds / 60) 分钟后进入深度休眠"
                            : "当前已关闭：音箱将保持常亮待命，重启与拔线后依然生效",
                        tint: UI.ColorToken.warning,
                        isOn: Binding(
                            get: { vm.snapshot.autoSleepEnabled },
                            set: { vm.setAutoSleep(enabled: $0) }
                        )
                    )

                    ShadcnSeparator()

                    VStack(alignment: .leading, spacing: UI.Space.sm) {
                        HStack {
                            Text("休眠等待时长")
                                .font(UI.FontToken.label)
                                .foregroundStyle(UI.ColorToken.mutedForeground)
                            Spacer()
                            Text("\(vm.snapshot.sleepTimeoutSeconds / 60) 分钟")
                                .font(UI.FontToken.mono)
                                .foregroundStyle(UI.ColorToken.foreground)
                        }

                        HStack(spacing: UI.Space.sm) {
                            ForEach(timeoutPresets, id: \.self) { mins in
                                Button("\(mins) 分钟") {
                                    vm.setSleepTimeout(minutes: mins)
                                }
                                .buttonStyle(ShadcnButtonStyle(
                                    variant: vm.snapshot.sleepTimeoutSeconds == mins * 60 ? .selected : .outline,
                                    size: .sm
                                ))
                            }
                            Spacer()
                        }
                    }
                    .opacity(vm.snapshot.autoSleepEnabled ? 1.0 : 0.45)
                }
            }

            // 2. Power Telemetry
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "供电遥测诊断",
                        description: "实时监测 USB-C 端口与 45W PD 独立供电状态"
                    )

                    HStack(spacing: UI.Space.md) {
                        ShadcnStatCard(
                            label: "PC USB-C 供电",
                            value: vm.snapshot.powerStatus.pcStatus.label
                        )
                        ShadcnStatCard(
                            label: "外接 PD 电源",
                            value: vm.snapshot.powerStatus.pdStatus.label,
                            accent: vm.snapshot.powerStatus.pdStatus.isFullPower ? UI.ColorToken.primary : UI.ColorToken.warning
                        )
                        ShadcnStatCard(
                            label: "最大持续功率",
                            value: "\(vm.snapshot.powerStatus.pdStatus.maxRMSWatts)W RMS",
                            accent: vm.snapshot.powerStatus.pdStatus.isFullPower ? UI.ColorToken.primary : UI.ColorToken.warning
                        )
                    }
                }
            }

            // 3. System Integration
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "系统集成与双保险",
                        description: "专为 macOS 日常桌面体验设计的守护选项"
                    )

                    ShadcnToggleRow(
                        title: "静默音频防休眠保活引擎",
                        description: "后台输出 -88 dBFS 不可闻正弦心跳，纯蓝牙模式下额外兜底",
                        tint: UI.ColorToken.info,
                        isOn: Binding(
                            get: { vm.keepAliveEnabled },
                            set: { vm.toggleKeepAlive($0) }
                        )
                    )

                    ShadcnSeparator()

                    ShadcnToggleRow(
                        title: "启动、唤醒与重连时自动恢复灯光",
                        description: "在开机登录、休眠唤醒及 USB 重插后自动将保存的光效同步至全桌面设备",
                        isOn: Binding(
                            get: { vm.autoSyncOnLaunchAndWake },
                            set: { vm.autoSyncOnLaunchAndWake = $0 }
                        )
                    )

                    ShadcnSeparator()

                    ShadcnToggleRow(
                        title: "登录 macOS 时自动启动 MakoDeck",
                        description: "开机静默驻留顶部菜单栏（不弹主窗、不占程序坞），随时调灯光和音量",
                        isOn: Binding(
                            get: { vm.launchAtLogin },
                            set: { vm.toggleLaunchAtLogin($0) }
                        )
                    )
                }
            }
        }
    }
}
