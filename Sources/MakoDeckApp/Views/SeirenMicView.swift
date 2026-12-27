import SwiftUI
import MakoCore

struct SeirenMicView: View {
    var vm: MakoViewModel

    private let gainPresets: [(label: String, value: Double)] = [
        ("轻声会议 55%", 0.55),
        ("日常语音 75%", 0.75),
        ("直播播客 88%", 0.88),
        ("满增益 100%", 1.00)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            ShadcnPageHeader(
                title: "Razer Seiren V3 Mini",
                subtitle: "超心形 USB 电容麦克风 · 最高 96kHz · 固件 \(vm.seiren.firmwareVersion)",
                statusText: vm.seiren.isConnected ? (vm.seiren.isHardwareMuted ? "硬件静音" : "正常收音") : "离线",
                statusOnline: vm.seiren.isConnected && !vm.seiren.isHardwareMuted,
                stats: [
                    ShadcnHeaderStat(vm.seiren.sampleRateHz == 96_000 ? "96kHz" : "\(vm.seiren.sampleRateHz / 1000)kHz", icon: "waveform", variant: .info),
                    ShadcnHeaderStat("增益 \(vm.seiren.gainPercent)%", variant: .neutral)
                ]
            ) {
                Button(vm.seiren.isHardwareMuted ? "解除静音" : "立即静音") {
                    vm.toggleSeirenHardwareMute()
                }
                .buttonStyle(ShadcnButtonStyle(variant: vm.seiren.isHardwareMuted ? .primary : .destructive, size: .md))
            }

            // 1. Hardware Mute Sync + Studio Sample Rate
            HStack(alignment: .top, spacing: UI.Space.lg) {
                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "硬件静音与顶灯同步",
                            description: "与麦克风顶部触控静音键和红/绿指示灯双向实时同步"
                        )

                        Button {
                            vm.toggleSeirenHardwareMute()
                        } label: {
                            HStack(spacing: UI.Space.md) {
                                ZStack {
                                    Circle()
                                        .fill(vm.seiren.isHardwareMuted ? UI.ColorToken.destructiveSoft : UI.ColorToken.primarySoft)
                                        .frame(width: 40, height: 40)
                                    Image(systemName: vm.seiren.isHardwareMuted ? "mic.slash.fill" : "mic.fill")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(vm.seiren.isHardwareMuted ? UI.ColorToken.destructive : UI.ColorToken.primary)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(vm.seiren.isHardwareMuted ? "硬件已静音（红灯）" : "正在正常收音（绿灯）")
                                        .font(UI.FontToken.label)
                                        .foregroundStyle(vm.seiren.isHardwareMuted ? UI.ColorToken.destructive : UI.ColorToken.primary)
                                    Text("点击此处切换静音，或轻触麦克风顶部")
                                        .font(UI.FontToken.caption)
                                        .foregroundStyle(UI.ColorToken.mutedForeground)
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(UI.ColorToken.muted, in: RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: UI.Radius.md).strokeBorder(UI.ColorToken.border, lineWidth: 1))
                            .contentShape(RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
                            .pointerCursor()
                        }
                        .buttonStyle(.plain)
                    }
                }

                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "USB 硬件采样率",
                            description: "原生 CoreAudio 直写采样率，最高 96kHz 录音室规格"
                        )

                        HStack(spacing: UI.Space.sm) {
                            ForEach([44_100, 48_000, 96_000], id: \.self) { rate in
                                let active = vm.seiren.sampleRateHz == rate
                                Button {
                                    vm.setSeirenSampleRate(rate)
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(rate == 44_100 ? "44.1 kHz" : "\(rate / 1000) kHz")
                                            .font(UI.FontToken.mono)
                                        Text(rate == 96_000 ? "录音室" : (rate == 48_000 ? "直播/视频" : "CD"))
                                            .font(UI.FontToken.micro)
                                            .foregroundStyle(UI.ColorToken.mutedForeground)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 4)
                                }
                                .buttonStyle(ShadcnButtonStyle(variant: active ? .selected : .outline, size: .sm, fullWidth: true))
                            }
                        }

                        Text("当前：\(vm.seiren.sampleRateLabel) · 单声道超心形指向")
                            .font(UI.FontToken.caption)
                            .foregroundStyle(UI.ColorToken.mutedForeground)
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            // 2. Input Gain + Live 24-Segment VU Meter
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "输入增益与实时电平表",
                        description: "按需开启实时 VU 电平监测（关闭时零 CPU 占用）"
                    ) {
                        Button(vm.isMicMonitoring ? "停止监测" : "开启实时电平") {
                            vm.toggleMicLevelMonitor(!vm.isMicMonitoring)
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: vm.isMicMonitoring ? .selected : .outline, size: .sm))
                    }

                    ShadcnSliderField(
                        label: "输入增益",
                        valueText: "\(vm.seiren.gainPercent)%",
                        value: Binding(
                            get: { vm.seiren.inputGain },
                            set: { vm.setSeirenInputGain($0) }
                        ),
                        range: 0...1
                    )

                    HStack(spacing: UI.Space.sm) {
                        ForEach(gainPresets, id: \.label) { preset in
                            Button(preset.label) {
                                vm.setSeirenInputGain(preset.value)
                            }
                            .buttonStyle(ShadcnButtonStyle(
                                variant: abs(vm.seiren.inputGain - preset.value) < 0.03 ? .selected : .outline,
                                size: .sm
                            ))
                        }
                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("INPUT LEVEL")
                                .font(UI.FontToken.monoSmall)
                                .foregroundStyle(UI.ColorToken.subtleForeground)
                            Spacer()
                            Text(vm.isMicMonitoring ? String(format: "%.1f dBFS", vm.micPeakDB) : "已待机")
                                .font(UI.FontToken.monoSmall)
                                .foregroundStyle(vm.micPeakDB > -3 ? UI.ColorToken.destructive : (vm.isMicMonitoring ? UI.ColorToken.primary : UI.ColorToken.subtleForeground))
                        }

                        HStack(spacing: 3) {
                            ForEach(0..<24, id: \.self) { idx in
                                let threshold = Double(idx + 1) / 24.0
                                let lit = vm.isMicMonitoring && !vm.seiren.isHardwareMuted && vm.micLevelNormalized >= threshold
                                let segColor: Color = idx >= 20 ? UI.ColorToken.destructive : (idx >= 15 ? UI.ColorToken.warning : UI.ColorToken.primary)
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(lit ? segColor : UI.ColorToken.secondary)
                                    .frame(height: 12)
                            }
                        }
                    }
                    .padding(12)
                    .background(UI.ColorToken.background, in: RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: UI.Radius.md).strokeBorder(UI.ColorToken.border, lineWidth: 1))
                }
            }

            // 3. macOS Default Input & Hardware Info
            HStack(alignment: .top, spacing: UI.Space.lg) {
                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "macOS 默认输入设备",
                            description: "一键切换系统默认麦克风"
                        ) {
                            Button("设为默认") {
                                vm.switchMacInputToSeiren()
                            }
                            .buttonStyle(ShadcnButtonStyle(variant: vm.seiren.isDefaultMacInput ? .selected : .outline, size: .sm))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(vm.macInputs) { dev in
                                    Button(dev.name) {
                                        vm.selectMacInput(dev)
                                    }
                                    .buttonStyle(ShadcnButtonStyle(variant: dev.isDefault ? .selected : .outline, size: .sm))
                                }
                            }
                        }
                    }
                }

                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "硬件信息",
                            description: "无 Chroma RGB，仅含顶部静音状态灯"
                        )

                        HStack(spacing: UI.Space.sm) {
                            ShadcnStatCard(label: "固件版本", value: vm.seiren.firmwareVersion, accent: UI.ColorToken.primary)
                            ShadcnStatCard(label: "序列号", value: vm.seiren.serialNumber)
                        }

                        if let fwStatus = vm.firmwareStatus(for: SeirenV3MiniDriver.productID),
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
                        } else if vm.firmwareStatus(for: SeirenV3MiniDriver.productID) == nil && vm.seiren.hasFirmwareUpdateAvailable {
                            ShadcnAlert(
                                title: "存在较新官方固件 \(vm.seiren.latestKnownFirmware)",
                                message: "依赖 Realtek 闭源音频刷写库 UpAudioFWLib.dll，仅支持 Windows 端官方更新器",
                                icon: "arrow.up.circle",
                                tone: .warning
                            )
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
