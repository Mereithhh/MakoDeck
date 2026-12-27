import SwiftUI
import MakoCore

struct PowerView: View {
    @ObservedObject var vm: MakoViewModel

    private let timeoutPresets = [5, 15, 30, 45, 60, 120]

    var body: some View {
        VStack(spacing: 16) {
            // 1. Hardware Auto-Sleep Configuration
            RazerCard(accentGlow: !vm.snapshot.autoSleepEnabled) {
                VStack(alignment: .leading, spacing: 14) {
                    RazerSectionHeader(
                        "固件自动休眠配置 (Class 0x07)",
                        subtitle: "绕过 Razer Synapse setSilenceDetectionControl Bug，直接读写硬件寄存器",
                        icon: "bolt.shield.fill"
                    )

                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("硬件自动休眠开关 (0x07 / 0x08)")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(.white)
                            Text(vm.snapshot.autoSleepEnabled
                                 ? "当前已开启：无音频 \(vm.snapshot.sleepTimeoutSeconds / 60) 分钟后自动进入深度休眠"
                                 : "当前已关闭：固件不再自动休眠（设置已持久化到音箱硬件，重启/拔线均生效）")
                                .font(.system(size: 11.5))
                                .foregroundStyle(vm.snapshot.autoSleepEnabled ? RazerTheme.warningAmber : RazerTheme.acidGreen)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { vm.snapshot.autoSleepEnabled },
                            set: { vm.setAutoSleep(enabled: $0) }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(RazerTheme.warningAmber)
                    }
                    .padding(12)
                    .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("休眠等待时长 (0x07 / 0x03)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.9))
                            Spacer()
                            Text("\(vm.snapshot.sleepTimeoutSeconds / 60) 分钟 (\(vm.snapshot.sleepTimeoutSeconds)s)")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(RazerTheme.acidGreen)
                        }

                        HStack(spacing: 8) {
                            ForEach(timeoutPresets, id: \.self) { mins in
                                Button("\(mins) 分钟") {
                                    vm.setSleepTimeout(minutes: mins)
                                }
                                .buttonStyle(RazerPillButtonStyle(isActive: vm.snapshot.sleepTimeoutSeconds == mins * 60))
                            }
                            Spacer()
                        }
                    }
                    .opacity(vm.snapshot.autoSleepEnabled ? 1.0 : 0.55)
                }
            }

            // 2. PD Power & USB-C Telemetry
            RazerCard {
                VStack(alignment: .leading, spacing: 14) {
                    RazerSectionHeader("供电遥测诊断 (0x07 / 0x9A)", subtitle: "实时监测 USB-C 端口与 45W PD 独立供电状态", icon: "bolt.batteryblock.fill")

                    HStack(spacing: 12) {
                        powerMetricCard(
                            title: "PC USB-C 供电",
                            value: vm.snapshot.powerStatus.pcStatus.label,
                            accent: RazerTheme.cyberCyan,
                            icon: "cable.connector"
                        )
                        powerMetricCard(
                            title: "外接 PD 电源",
                            value: vm.snapshot.powerStatus.pdStatus.label,
                            accent: vm.snapshot.powerStatus.pdStatus.isFullPower ? RazerTheme.acidGreen : RazerTheme.warningAmber,
                            icon: "bolt.fill"
                        )
                        powerMetricCard(
                            title: "最大持续功率",
                            value: "\(vm.snapshot.powerStatus.pdStatus.maxRMSWatts)W RMS",
                            accent: vm.snapshot.powerStatus.pdStatus.isFullPower ? RazerTheme.acidGreen : RazerTheme.warningAmber,
                            icon: "speaker.wave.3.fill"
                        )
                    }
                }
            }

            // 3. Bluetooth Keep-Alive & System Integration
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("系统级增强与双保险", subtitle: "专为 macOS 日常使用设计的守护选项", icon: "macmini.fill")

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("静默音频防休眠保活引擎")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("后台输出 -88 dBFS 不可闻正弦心跳，纯蓝牙模式或极少数固件场景下额外兜底")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { vm.keepAliveEnabled },
                            set: { vm.toggleKeepAlive($0) }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(RazerTheme.cyberCyan)
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("登录 macOS 时自动启动 MakoDeck")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                            Text("常驻顶部菜单栏，随时一键切音源、调灯光和音量")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { vm.launchAtLogin },
                            set: { vm.toggleLaunchAtLogin($0) }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(RazerTheme.acidGreen)
                    }
                }
            }
        }
    }

    private func powerMetricCard(title: String, value: String, accent: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(accent)
                Spacer()
                Text(title)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(RazerTheme.bgCardElevated)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(accent.opacity(0.28), lineWidth: 1))
        )
    }
}
