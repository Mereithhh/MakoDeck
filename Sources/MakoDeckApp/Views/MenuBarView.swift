import SwiftUI
import AppKit
import MakoCore

struct MenuBarView: View {
    @ObservedObject var vm: MakoViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(vm.discoveredDevices.isEmpty ? RazerTheme.dangerRed : RazerTheme.acidGreen)
                        .frame(width: 8, height: 8)
                        .shadow(color: RazerTheme.acidGreen, radius: 4)
                    Text("MAKODECK")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .tracking(1)
                }
                Spacer()
                Text("\(vm.discoveredDevices.count) 台雷蛇设备在线")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(RazerTheme.acidGreen)
            }

            Rectangle()
                .fill(RazerTheme.chromaGradient)
                .frame(height: 1.5)
                .clipShape(Capsule())

            // 1. Full-Desk Chroma RGB Quick Sync
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("全桌面 CHROMA SYNC (\(vm.connectedRGBCount) RGB)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(round(Double(vm.syncMasterBrightness) / 255.0 * 100)))%")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(RazerTheme.acidGreen)
                }

                HStack(spacing: 6) {
                    Button(vm.syncMasterBrightness > 0 && vm.syncEffect != .off ? "全熄灯" : "全点亮") {
                        vm.toggleAllDeskLights()
                    }
                    .buttonStyle(RazerPillButtonStyle(isActive: vm.syncMasterBrightness > 0 && vm.syncEffect != .off))
                    .frame(maxWidth: .infinity)

                    Button("酸绿脉冲") {
                        vm.applyUnifiedEffect(.razerPulse)
                    }
                    .buttonStyle(RazerPillButtonStyle(isActive: vm.syncEffect == .razerPulse))
                    .frame(maxWidth: .infinity)

                    Button("全光谱") {
                        vm.applyUnifiedEffect(.spectrum)
                    }
                    .buttonStyle(RazerPillButtonStyle(isActive: vm.syncEffect == .spectrum, accent: RazerTheme.cyberCyan))
                    .frame(maxWidth: .infinity)
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            // 2. Keyboard + Mouse Quick Controls
            if vm.basilisk.isConnected || vm.huntsman.isConnected {
                HStack(spacing: 8) {
                    if vm.basilisk.isConnected {
                        Button {
                            vm.setBasiliskScrollMode(vm.basilisk.scrollMode == .tactile ? .freeSpin : .tactile)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "computermouse.fill")
                                Text("滚轮:\(vm.basilisk.scrollMode.shortName) · \(vm.basilisk.batteryPercent)%")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: vm.basilisk.scrollMode == .freeSpin, accent: RazerTheme.cyberCyan))
                    }

                    if vm.huntsman.isConnected {
                        Button {
                            vm.setHuntsmanPollingRate(vm.huntsman.pollingRateHz == 8000 ? 1000 : 8000)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "keyboard.fill")
                                Text(vm.huntsman.pollingRateHz == 8000 ? "键盘 8KHz" : "切 8KHz")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: vm.huntsman.pollingRateHz == 8000))
                    }
                }
            }

            // 3. Seiren V3 Mini Mic Mute + Sample Rate
            if vm.seiren.isConnected {
                HStack(spacing: 8) {
                    Button {
                        vm.toggleSeirenHardwareMute()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: vm.seiren.isHardwareMuted ? "mic.slash.fill" : "mic.fill")
                            Text(vm.seiren.isHardwareMuted ? "麦克风已静音" : "麦克风收音中")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(RazerPillButtonStyle(
                        isActive: true,
                        accent: vm.seiren.isHardwareMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen
                    ))

                    Button(vm.seiren.sampleRateHz == 96_000 ? "96kHz" : "切 96kHz") {
                        vm.setSeirenSampleRate(vm.seiren.sampleRateHz == 96_000 ? 48_000 : 96_000)
                    }
                    .buttonStyle(RazerPillButtonStyle(isActive: vm.seiren.sampleRateHz == 96_000, accent: RazerTheme.cyberCyan))
                }
            }

            // 4. Mako X Speaker Source + Anti-Sleep + Mac Volume
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(MakoAudioSource.allCases) { src in
                        Button(src.shortName) {
                            vm.setAudioSource(src)
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: vm.snapshot.audioSource == src))
                        .frame(maxWidth: .infinity)
                    }
                    Button(vm.snapshot.autoSleepEnabled ? "休眠开" : "防休眠") {
                        vm.setAutoSleep(enabled: !vm.snapshot.autoSleepEnabled)
                    }
                    .buttonStyle(RazerPillButtonStyle(isActive: !vm.snapshot.autoSleepEnabled))
                }

                HStack(spacing: 8) {
                    Button {
                        vm.toggleMacMute()
                    } label: {
                        Image(systemName: vm.macMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .foregroundStyle(vm.macMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen)
                    }
                    .buttonStyle(.plain)

                    Slider(value: Binding(get: { vm.macVolume }, set: { vm.updateMacVolume($0) }), in: 0...1)
                        .tint(RazerTheme.acidGreen)

                    Button("切 Mako") {
                        vm.switchMacOutputToMako()
                    }
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(RazerTheme.acidGreen)
                    .buttonStyle(.plain)
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                Button {
                    openWindow(id: "main")
                    NSApplication.shared.activate(ignoringOtherApps: true)
                } label: {
                    Label("打开主控制中心", systemImage: "macwindow")
                        .font(.system(size: 12, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(RazerTheme.acidGreen)

                Spacer()

                Button("退出") {
                    NSApplication.shared.terminate(nil)
                }
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(width: 326)
        .background(RazerTheme.bgVoid)
    }
}
