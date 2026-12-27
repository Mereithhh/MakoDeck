import SwiftUI
import MakoCore

struct DashboardView: View {
    @ObservedObject var vm: MakoViewModel

    var body: some View {
        VStack(spacing: 16) {
            // 1. One-click Smart Scenes
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("一键场景模式", subtitle: "同时联动防休眠、硬件 EQ 与 Chroma RGB 灯效", icon: "wand.and.stars")

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                        ForEach(MakoViewModel.smartScenes) { scene in
                            Button {
                                vm.applyScene(scene)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Image(systemName: scene.icon)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(scene.accent)
                                        Spacer()
                                        Image(systemName: "arrow.up.right")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.white.opacity(0.35))
                                    }
                                    Text(scene.title)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(.white)
                                    Text(scene.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(RazerTheme.bgCardElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                .strokeBorder(scene.accent.opacity(0.28), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // 2. Two-column core controls: Anti-Sleep Hero + Audio Source
            HStack(alignment: .top, spacing: 14) {
                // Hardware Auto-Sleep Guard
                RazerCard(accentGlow: !vm.snapshot.autoSleepEnabled) {
                    VStack(alignment: .leading, spacing: 12) {
                        RazerSectionHeader("固件防休眠守护", subtitle: "直接写入硬件 NVRAM，拔线/重启持久生效", icon: "bolt.shield.fill")

                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(vm.snapshot.autoSleepEnabled ? "自动休眠已开启（约 \(vm.snapshot.sleepTimeoutSeconds / 60) 分钟）" : "自动休眠已永久关闭")
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundStyle(vm.snapshot.autoSleepEnabled ? RazerTheme.warningAmber : RazerTheme.acidGreen)
                                Text(vm.snapshot.autoSleepEnabled ? "静音超时后音响会休眠断连" : "音响将保持常亮待命，不再需要长按 5 秒重启")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { !vm.snapshot.autoSleepEnabled },
                                set: { keepAwake in vm.setAutoSleep(enabled: !keepAwake) }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .tint(RazerTheme.acidGreen)
                        }

                        Divider().overlay(Color.white.opacity(0.07))

                        HStack(spacing: 8) {
                            Image(systemName: "waveform.badge.mic")
                                .foregroundStyle(vm.keepAliveEnabled ? RazerTheme.cyberCyan : .secondary)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("蓝牙双保险：静默音频心跳")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                Text("极低电平 -88 dBFS，人耳不可闻")
                                    .font(.system(size: 10))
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
                    }
                }

                // Input Source Switcher + I/O Status
                RazerCard {
                    VStack(alignment: .leading, spacing: 12) {
                        RazerSectionHeader("输入音源与接口状态", subtitle: "一键切换硬件通道，无需按音箱实体键", icon: "arrow.triangle.swap")

                        HStack(spacing: 8) {
                            ForEach(MakoAudioSource.allCases) { src in
                                Button {
                                    vm.setAudioSource(src)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: src.symbolName)
                                        Text(src.shortName)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(RazerPillButtonStyle(isActive: vm.snapshot.audioSource == src))
                            }
                        }

                        Divider().overlay(Color.white.opacity(0.07))

                        HStack(spacing: 12) {
                            ioBadge("USB", active: vm.snapshot.audioIOStatus.usb || vm.snapshot.isConnected)
                            ioBadge("BT", active: vm.snapshot.audioIOStatus.bluetooth)
                            ioBadge("AUX", active: vm.snapshot.audioIOStatus.auxIn)
                            ioBadge("耳机口", active: vm.snapshot.audioIOStatus.headphone)
                            Spacer()
                        }
                    }
                }
            }

            // 3. Bottom row: Mac CoreAudio Bridge + Quick Lighting & EQ + PD Power
            HStack(alignment: .top, spacing: 14) {
                // Mac System Audio Output & Volume
                RazerCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            RazerSectionHeader("macOS 音频直控", subtitle: "原生 CoreAudio 输出切换与系统音量", icon: "speaker.wave.3.fill")
                            Button("切到 Mako X") {
                                vm.switchMacOutputToMako()
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.macOutputs.first(where: { $0.isDefault })?.isMako == true))
                        }

                        HStack(spacing: 10) {
                            Button {
                                vm.toggleMacMute()
                            } label: {
                                Image(systemName: vm.macMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                    .foregroundStyle(vm.macMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen)
                                    .frame(width: 24)
                            }
                            .buttonStyle(.plain)

                            Slider(
                                value: Binding(
                                    get: { vm.macVolume },
                                    set: { vm.updateMacVolume($0) }
                                ),
                                in: 0...1
                            )
                            .tint(RazerTheme.acidGreen)

                            Text("\(Int(round(vm.macVolume * 100)))%")
                                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                                .frame(width: 38, alignment: .trailing)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(vm.macOutputs) { dev in
                                    Button {
                                        vm.selectMacOutput(dev)
                                    } label: {
                                        HStack(spacing: 4) {
                                            if dev.isMako {
                                                Image(systemName: "bolt.fill")
                                                    .font(.system(size: 9))
                                            }
                                            Text(dev.name)
                                                .lineLimit(1)
                                        }
                                    }
                                    .buttonStyle(RazerPillButtonStyle(isActive: dev.isDefault, accent: dev.isMako ? RazerTheme.acidGreen : RazerTheme.cyberCyan))
                                }
                            }
                        }
                    }
                }

                // Quick Lighting + Power Telemetry
                RazerCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            RazerSectionHeader("供电与灯效速控", subtitle: vm.snapshot.powerStatus.pdStatus.label, icon: "bolt.fill")
                            Button(vm.snapshot.chroma.brightness > 0 && vm.snapshot.chroma.mode != .off ? "一键关灯" : "一键开灯") {
                                vm.toggleLightingQuick()
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.snapshot.chroma.brightness > 0 && vm.snapshot.chroma.mode != .off))
                        }

                        HStack(spacing: 10) {
                            Image(systemName: "sun.max.fill")
                                .foregroundStyle(RazerTheme.acidGreen)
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
                                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                .frame(width: 38, alignment: .trailing)
                        }

                        HStack(spacing: 8) {
                            telemetryPill("USB 供电", vm.snapshot.powerStatus.pcStatus.label, color: RazerTheme.cyberCyan)
                            telemetryPill("当前 EQ", vm.snapshot.eqPreset.shortName, color: RazerTheme.acidGreen)
                        }
                    }
                }
            }
        }
    }

    private func ioBadge(_ title: String, active: Bool) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(active ? RazerTheme.acidGreen : Color.white.opacity(0.2))
                .frame(width: 6, height: 6)
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(active ? .white : .secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.white.opacity(active ? 0.08 : 0.03), in: Capsule())
    }

    private func telemetryPill(_ label: String, _ value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
