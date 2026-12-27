import SwiftUI
import MakoCore

struct SeirenMicView: View {
    @ObservedObject var vm: MakoViewModel

    private let gainPresets: [(label: String, value: Double)] = [
        ("轻声会议 55%", 0.55),
        ("日常语音 75%", 0.75),
        ("直播播客 88%", 0.88),
        ("满增益 100%", 1.00)
    ]

    var body: some View {
        VStack(spacing: 16) {
            // 1. Live Seiren V3 Mini Condenser Stage with real-time glowing Tap-to-Mute LED ring
            seirenVisualStage

            // 2. Two-column core controls: Hardware Tap-to-Mute + Studio Sample Rate
            HStack(alignment: .top, spacing: 14) {
                // Hardware Tap-to-Mute Bidirectional Sync
                RazerCard(accentGlow: !vm.seiren.isHardwareMuted && vm.seiren.isConnected) {
                    VStack(alignment: .leading, spacing: 12) {
                        RazerSectionHeader(
                            "硬件静音与状态灯同步 (0x08/0x08)",
                            subtitle: "与麦克风顶部触控静音键实时双向同步",
                            icon: vm.seiren.isHardwareMuted ? "mic.slash.fill" : "mic.fill"
                        )

                        Button {
                            vm.toggleSeirenHardwareMute()
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill((vm.seiren.isHardwareMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen).opacity(0.18))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: vm.seiren.isHardwareMuted ? "mic.slash.fill" : "mic.fill")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(vm.seiren.isHardwareMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(vm.seiren.isHardwareMuted ? "硬件已静音（顶灯红灯）" : "正在正常收音（顶灯绿灯）")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(vm.seiren.isHardwareMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen)
                                    Text("点击立即切换硬件静音，或直接轻触麦克风顶部")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(vm.seiren.isHardwareMuted ? "解除静音" : "立即静音")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(vm.seiren.isHardwareMuted ? RazerTheme.acidGreen : RazerTheme.dangerRed, in: Capsule())
                            }
                            .padding(12)
                            .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder((vm.seiren.isHardwareMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen).opacity(0.45), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Studio Sample Rate Switcher (44.1 / 48 / 96 kHz)
                RazerCard {
                    VStack(alignment: .leading, spacing: 12) {
                        RazerSectionHeader(
                            "USB 硬件采样率 (最高 96 kHz)",
                            subtitle: "原生 CoreAudio 直写声卡采样率，无需重插",
                            icon: "waveform.circle.fill"
                        )

                        HStack(spacing: 8) {
                            ForEach([44_100, 48_000, 96_000], id: \.self) { rate in
                                let active = vm.seiren.sampleRateHz == rate
                                Button {
                                    vm.setSeirenSampleRate(rate)
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(rate == 44_100 ? "44.1 kHz" : "\(rate / 1000) kHz")
                                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        Text(rate == 96_000 ? "录音室" : (rate == 48_000 ? "视频/直播" : "CD"))
                                            .font(.system(size: 9.5))
                                            .opacity(0.8)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(RazerPillButtonStyle(isActive: active, accent: rate == 96_000 ? RazerTheme.cyberCyan : RazerTheme.acidGreen))
                            }
                        }

                        HStack(spacing: 8) {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.secondary)
                            Text("当前采样率：\(vm.seiren.sampleRateLabel) · 单声道超心形指向")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            // 3. Input Gain + Live 24-Segment VU Meter
            RazerCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        RazerSectionHeader("输入增益与实时电平表", subtitle: "调节麦克风收音灵敏度，按需开启实时 VU 监测（关闭时零 CPU 占用）", icon: "waveform.path.ecg")
                        Button(vm.isMicMonitoring ? "停止电平监测" : "开启实时电平表") {
                            vm.toggleMicLevelMonitor(!vm.isMicMonitoring)
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: vm.isMicMonitoring, accent: RazerTheme.cyberCyan))
                    }

                    // Gain slider
                    HStack(spacing: 12) {
                        Text("增益")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 34, alignment: .leading)

                        Slider(
                            value: Binding(
                                get: { vm.seiren.inputGain },
                                set: { vm.setSeirenInputGain($0) }
                            ),
                            in: 0...1
                        )
                        .tint(RazerTheme.acidGreen)

                        Text("\(vm.seiren.gainPercent)%")
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                            .frame(width: 44, alignment: .trailing)
                    }

                    // Gain quick presets
                    HStack(spacing: 8) {
                        ForEach(gainPresets, id: \.label) { preset in
                            Button(preset.label) {
                                vm.setSeirenInputGain(preset.value)
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: abs(vm.seiren.inputGain - preset.value) < 0.03))
                        }
                        Spacer()
                    }

                    // 24-Segment Razer LED VU Meter
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("LIVE INPUT METER")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(vm.isMicMonitoring ? String(format: "%.1f dBFS", vm.micPeakDB) : "已待机（点击上方按钮开启监测）")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(vm.micPeakDB > -3 ? RazerTheme.dangerRed : (vm.isMicMonitoring ? RazerTheme.acidGreen : .secondary))
                        }

                        HStack(spacing: 3) {
                            ForEach(0..<24, id: \.self) { idx in
                                let threshold = Double(idx + 1) / 24.0
                                let lit = vm.isMicMonitoring && !vm.seiren.isHardwareMuted && vm.micLevelNormalized >= threshold
                                let segColor: Color = idx >= 20 ? RazerTheme.dangerRed : (idx >= 15 ? RazerTheme.warningAmber : RazerTheme.acidGreen)
                                RoundedRectangle(cornerRadius: 2.5)
                                    .fill(lit ? segColor : Color.white.opacity(0.08))
                                    .frame(height: 14)
                                    .shadow(color: lit ? segColor.opacity(0.65) : .clear, radius: 4)
                            }
                        }
                    }
                    .padding(10)
                    .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }

            // 4. macOS Default Input Switcher & Hardware Telemetry
            HStack(alignment: .top, spacing: 14) {
                RazerCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            RazerSectionHeader("macOS 默认输入设备", subtitle: "一键切换系统麦克风", icon: "macstudio.fill")
                            Button("设为默认麦克风") {
                                vm.switchMacInputToSeiren()
                            }
                            .buttonStyle(RazerPillButtonStyle(isActive: vm.seiren.isDefaultMacInput))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(vm.macInputs) { dev in
                                    Button {
                                        vm.selectMacInput(dev)
                                    } label: {
                                        HStack(spacing: 4) {
                                            if dev.isSeiren {
                                                Image(systemName: "mic.fill").font(.system(size: 9))
                                            }
                                            Text(dev.name).lineLimit(1)
                                        }
                                    }
                                    .buttonStyle(RazerPillButtonStyle(isActive: dev.isDefault, accent: dev.isSeiren ? RazerTheme.acidGreen : RazerTheme.cyberCyan))
                                }
                            }
                        }
                    }
                }

                RazerCard {
                    VStack(alignment: .leading, spacing: 10) {
                        RazerSectionHeader("固件与硬件遥测", subtitle: "VID 0x1532 · PID 0x056A (Protocol 2.5)", icon: "cpu.fill")
                        HStack(spacing: 10) {
                            infoTile("固件版本", vm.seiren.firmwareVersion, accent: RazerTheme.acidGreen)
                            infoTile("序列号", vm.seiren.serialNumber, accent: .white)
                        }
                        if vm.seiren.hasFirmwareUpdateAvailable {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.up.circle.fill")
                                    .foregroundStyle(RazerTheme.warningAmber)
                                Text("雷蛇官方存在较新固件 \(vm.seiren.latestKnownFirmware)（需在 Windows 更新器升级）")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(RazerTheme.warningAmber)
                            }
                        }
                    }
                }
            }
        }
    }

    private var seirenVisualStage: some View {
        let ledColor = !vm.seiren.isConnected
            ? Color.gray
            : (vm.seiren.isHardwareMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen)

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
                        .strokeBorder(ledColor.opacity(0.45), lineWidth: 1)
                )

            // Ambient LED glow
            Circle()
                .fill(ledColor.opacity(0.22))
                .frame(width: 140, height: 60)
                .blur(radius: 26)
                .offset(y: -12)

            VStack(spacing: 10) {
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(ledColor)
                            .frame(width: 7, height: 7)
                            .shadow(color: ledColor, radius: 5)
                        Text(vm.seiren.isConnected
                             ? (vm.seiren.isHardwareMuted ? "RAZER SEIREN V3 MINI // MUTED" : "RAZER SEIREN V3 MINI // LIVE")
                             : "RAZER SEIREN V3 MINI // DISCONNECTED")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ledColor)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        badge(vm.seiren.sampleRateHz == 96_000 ? "96kHz STUDIO" : "\(vm.seiren.sampleRateHz / 1000)kHz", color: RazerTheme.cyberCyan)
                        badge("GAIN \(vm.seiren.gainPercent)%", color: RazerTheme.acidGreen)
                        badge(vm.seiren.firmwareVersion, color: .white.opacity(0.8))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

                // Stylized Seiren V3 Mini pill-shaped condenser mic silhouette
                VStack(spacing: 4) {
                    // Capacitive Tap-to-Mute top LED ring
                    Capsule()
                        .fill(ledColor)
                        .frame(width: 40, height: 4)
                        .shadow(color: ledColor, radius: 8)

                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.18), Color(white: 0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 76)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                        )
                        .overlay(
                            VStack(spacing: 5) {
                                ForEach(0..<4, id: \.self) { _ in
                                    Capsule()
                                        .fill(Color.white.opacity(0.14))
                                        .frame(width: 30, height: 2)
                                }
                                Circle()
                                    .fill(ledColor)
                                    .frame(width: 5, height: 5)
                                    .shadow(color: ledColor, radius: 4)
                                    .padding(.top, 6)
                            }
                        )
                }
                .padding(.bottom, 12)
            }
        }
        .frame(height: 152)
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(color.opacity(0.12), in: Capsule())
            .overlay(Capsule().strokeBorder(color.opacity(0.3), lineWidth: 0.7))
    }

    private func infoTile(_ label: String, _ value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 9.5)).foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .foregroundStyle(accent)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
