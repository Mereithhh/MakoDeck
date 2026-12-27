import SwiftUI
import MakoCore

struct DashboardView: View {
    var vm: MakoViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            // 1. One-click Smart Scenes
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "一键场景模式",
                        description: "同时联动防休眠、硬件 EQ 与全桌面 Chroma 氛围灯效"
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.md), count: 4), spacing: UI.Space.md) {
                        ForEach(MakoViewModel.smartScenes) { scene in
                            SmartSceneCard(scene: scene) {
                                vm.applyScene(scene)
                            }
                        }
                    }
                }
            }

            // 2. Two-column core controls: Anti-Sleep + Audio Source
            HStack(alignment: .top, spacing: UI.Space.lg) {
                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "固件防休眠守护",
                            description: "写入硬件持久存储，重启与拔线均生效"
                        )

                        ShadcnToggleRow(
                            title: vm.snapshot.autoSleepEnabled ? "自动休眠已开启（\(vm.snapshot.sleepTimeoutSeconds / 60) 分钟）" : "自动休眠已关闭",
                            description: vm.snapshot.autoSleepEnabled ? "无音频超时后音箱会进入休眠断连" : "音箱保持常亮待命，无需手动重启",
                            isOn: Binding(
                                get: { !vm.snapshot.autoSleepEnabled },
                                set: { keepAwake in vm.setAutoSleep(enabled: !keepAwake) }
                            )
                        )

                        ShadcnSeparator()

                        ShadcnToggleRow(
                            title: "蓝牙静默心跳保活",
                            description: "输出 -88 dBFS 不可闻正弦信号，纯蓝牙模式额外兜底",
                            tint: UI.ColorToken.info,
                            isOn: Binding(
                                get: { vm.keepAliveEnabled },
                                set: { vm.toggleKeepAlive($0) }
                            )
                        )
                    }
                }

                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "输入音源与接口",
                            description: "直接切换硬件输入通道"
                        )

                        HStack(spacing: UI.Space.sm) {
                            ForEach(MakoAudioSource.allCases) { src in
                                ShadcnOptionButton(
                                    title: src.shortName,
                                    icon: src.symbolName,
                                    isSelected: vm.snapshot.audioSource == src
                                ) {
                                    vm.setAudioSource(src)
                                }
                            }
                        }

                        ShadcnSeparator()

                        HStack(spacing: UI.Space.sm) {
                            ioBadge("USB", active: vm.snapshot.audioIOStatus.usb || vm.snapshot.isConnected)
                            ioBadge("BT", active: vm.snapshot.audioIOStatus.bluetooth)
                            ioBadge("AUX", active: vm.snapshot.audioIOStatus.auxIn)
                            ioBadge("耳机口", active: vm.snapshot.audioIOStatus.headphone)
                            Spacer()
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            // 3. Bottom row: macOS Audio + Quick Lighting & Power
            HStack(alignment: .top, spacing: UI.Space.lg) {
                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "macOS 音频输出",
                            description: "原生 CoreAudio 输出设备与系统音量"
                        ) {
                            let isMakoDefault = vm.macOutputs.first(where: { $0.isDefault })?.isMako == true
                            Button("切到 Mako X") {
                                vm.switchMacOutputToMako()
                            }
                            .buttonStyle(ShadcnButtonStyle(variant: isMakoDefault ? .selected : .outline, size: .sm))
                        }

                        HStack(spacing: UI.Space.md) {
                            Button {
                                vm.toggleMacMute()
                            } label: {
                                Image(systemName: vm.macMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(vm.macMuted ? UI.ColorToken.destructive : UI.ColorToken.mutedForeground)
                                    .frame(width: 24)
                                    .pointerCursor()
                            }
                            .buttonStyle(.plain)

                            ShadcnSlider(
                                value: Binding(get: { vm.macVolume }, set: { vm.updateMacVolume($0) }),
                                range: 0...1
                            )

                            Text("\(Int(round(vm.macVolume * 100)))%")
                                .font(UI.FontToken.mono)
                                .foregroundStyle(UI.ColorToken.foreground)
                                .frame(width: 40, alignment: .trailing)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(vm.macOutputs) { dev in
                                    Button(dev.name) {
                                        vm.selectMacOutput(dev)
                                    }
                                    .buttonStyle(ShadcnButtonStyle(variant: dev.isDefault ? .selected : .outline, size: .sm))
                                }
                            }
                        }
                    }
                }

                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        let isLit = vm.snapshot.chroma.brightness > 0 && vm.snapshot.chroma.mode != .off
                        ShadcnCardHeader(
                            "供电与灯效速控",
                            description: vm.snapshot.powerStatus.pdStatus.label
                        ) {
                            Button(isLit ? "关灯" : "开灯") {
                                vm.toggleLightingQuick()
                            }
                            .buttonStyle(ShadcnButtonStyle(variant: isLit ? .outline : .primary, size: .sm))
                        }

                        ShadcnSliderField(
                            label: "底座亮度",
                            valueText: "\(vm.snapshot.chroma.brightnessPercent)%",
                            value: Binding(
                                get: { Double(vm.snapshot.chroma.brightness) },
                                set: { vm.setBrightness(UInt8(round($0))) }
                            ),
                            range: 0...255
                        )

                        HStack(spacing: UI.Space.sm) {
                            ShadcnStatCard(label: "USB 供电", value: vm.snapshot.powerStatus.pcStatus.label)
                            ShadcnStatCard(label: "当前 EQ", value: vm.snapshot.eqPreset.shortName, accent: UI.ColorToken.primary)
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func ioBadge(_ title: String, active: Bool) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(active ? UI.ColorToken.primary : UI.ColorToken.subtleForeground.opacity(0.35))
                .frame(width: 5.5, height: 5.5)
            Text(title)
                .font(UI.FontToken.monoSmall)
                .foregroundStyle(active ? UI.ColorToken.foreground : UI.ColorToken.subtleForeground)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(UI.ColorToken.muted, in: Capsule())
        .overlay(Capsule().strokeBorder(UI.ColorToken.border, lineWidth: 1))
    }
}

private struct SmartSceneCard: View {
    let scene: MakoSmartScene
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: scene.icon)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(scene.accent)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(UI.ColorToken.subtleForeground)
                }
                Text(scene.title)
                    .font(UI.FontToken.label)
                    .foregroundStyle(UI.ColorToken.foreground)
                Text(scene.subtitle)
                    .font(UI.FontToken.micro)
                    .foregroundStyle(UI.ColorToken.mutedForeground)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 82, alignment: .topLeading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                    .fill(isHovering ? UI.ColorToken.secondary : UI.ColorToken.muted)
            )
            .overlay(
                RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                    .strokeBorder(isHovering ? UI.ColorToken.borderHover : UI.ColorToken.border, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
            .animation(.easeOut(duration: 0.12), value: isHovering)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}
