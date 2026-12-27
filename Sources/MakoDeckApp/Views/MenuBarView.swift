import SwiftUI
import AppKit
import MakoCore

struct MenuBarView: View {
    var vm: MakoViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.md) {
            // Header
            HStack(spacing: 8) {
                Circle()
                    .fill(vm.discoveredDevices.isEmpty ? UI.ColorToken.destructive : UI.ColorToken.primary)
                    .frame(width: 7, height: 7)
                Text("MakoDeck")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(UI.ColorToken.foreground)
                Spacer()
                ShadcnBadge("\(vm.discoveredDevices.count) 台在线", variant: .primary)
            }

            ShadcnSeparator()

            // 1. Unified Chroma Sync
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("全桌面 Chroma 同步")
                        .font(UI.FontToken.micro)
                        .foregroundStyle(UI.ColorToken.subtleForeground)
                    Spacer()
                    Text("\(Int(round(Double(vm.syncMasterBrightness) / 255.0 * 100)))%")
                        .font(UI.FontToken.monoSmall)
                        .foregroundStyle(UI.ColorToken.mutedForeground)
                }

                HStack(spacing: 6) {
                    let isAllLit = vm.syncMasterBrightness > 0 && vm.syncEffect != .off
                    Button(isAllLit ? "全熄灯" : "全点亮") {
                        vm.toggleAllDeskLights()
                    }
                    .buttonStyle(ShadcnButtonStyle(variant: isAllLit ? .outline : .primary, size: .sm, fullWidth: true))

                    Button("酸绿脉冲") {
                        vm.applyUnifiedEffect(.razerPulse)
                    }
                    .buttonStyle(ShadcnButtonStyle(variant: vm.syncEffect == .razerPulse ? .selected : .outline, size: .sm, fullWidth: true))

                    Button("全光谱") {
                        vm.applyUnifiedEffect(.spectrum)
                    }
                    .buttonStyle(ShadcnButtonStyle(variant: vm.syncEffect == .spectrum ? .selected : .outline, size: .sm, fullWidth: true))
                }
            }

            ShadcnSeparator()

            // 2. Peripherals Quick Controls
            VStack(spacing: 6) {
                if vm.basilisk.isConnected || vm.huntsman.isConnected {
                    HStack(spacing: 6) {
                        if vm.basilisk.isConnected {
                            Button {
                                vm.setBasiliskScrollMode(vm.basilisk.scrollMode == .tactile ? .freeSpin : .tactile)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "computermouse.fill").font(.system(size: 10))
                                    Text("\(vm.basilisk.scrollMode.shortName) · \(vm.basilisk.batteryPercent)%")
                                }
                            }
                            .buttonStyle(ShadcnButtonStyle(variant: vm.basilisk.scrollMode == .freeSpin ? .selected : .outline, size: .sm, fullWidth: true))
                        }

                        if vm.huntsman.isConnected {
                            Button {
                                vm.setHuntsmanPollingRate(vm.huntsman.pollingRateHz == 8000 ? 1000 : 8000)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "keyboard.fill").font(.system(size: 10))
                                    Text(vm.huntsman.pollingRateHz == 8000 ? "8KHz" : "\(vm.huntsman.pollingRateHz)Hz")
                                }
                            }
                            .buttonStyle(ShadcnButtonStyle(variant: vm.huntsman.pollingRateHz == 8000 ? .selected : .outline, size: .sm, fullWidth: true))
                        }
                    }
                }

                if vm.firefly.isConnected {
                    let matLit = vm.firefly.brightness > 0 && (vm.firefly.isCustomFrameActive || vm.firefly.chromaEffect != .off)
                    HStack(spacing: 6) {
                        Button {
                            vm.toggleFireflyLightingQuick()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "rectangle.inset.filled").font(.system(size: 10))
                                Text(matLit ? "鼠标垫 · \(vm.firefly.brightnessPercent)%" : "鼠标垫已熄灯")
                            }
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: matLit ? .selected : .outline, size: .sm, fullWidth: true))

                        Button("波浪") {
                            vm.setFireflyChromaEffect(.wave)
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: !vm.firefly.isCustomFrameActive && vm.firefly.chromaEffect == .wave ? .selected : .outline, size: .sm))
                    }
                }

                if vm.seiren.isConnected {
                    HStack(spacing: 6) {
                        Button {
                            vm.toggleSeirenHardwareMute()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: vm.seiren.isHardwareMuted ? "mic.slash.fill" : "mic.fill").font(.system(size: 10))
                                Text(vm.seiren.isHardwareMuted ? "麦克风已静音" : "麦克风收音中")
                            }
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: vm.seiren.isHardwareMuted ? .destructive : .selected, size: .sm, fullWidth: true))

                        Button(vm.seiren.sampleRateHz == 96_000 ? "96kHz" : "48kHz") {
                            vm.setSeirenSampleRate(vm.seiren.sampleRateHz == 96_000 ? 48_000 : 96_000)
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: vm.seiren.sampleRateHz == 96_000 ? .selected : .outline, size: .sm))
                    }
                }
            }

            ShadcnSeparator()

            // 3. Mako X Speaker & Mac Volume
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    ForEach(MakoAudioSource.allCases) { src in
                        Button(src.shortName) {
                            vm.setAudioSource(src)
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: vm.snapshot.audioSource == src ? .selected : .outline, size: .sm, fullWidth: true))
                    }
                    Button(vm.snapshot.autoSleepEnabled ? "休眠开" : "防休眠") {
                        vm.setAutoSleep(enabled: !vm.snapshot.autoSleepEnabled)
                    }
                    .buttonStyle(ShadcnButtonStyle(variant: !vm.snapshot.autoSleepEnabled ? .selected : .outline, size: .sm))
                }

                HStack(spacing: 10) {
                    Button {
                        vm.toggleMacMute()
                    } label: {
                        Image(systemName: vm.macMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(vm.macMuted ? UI.ColorToken.destructive : UI.ColorToken.mutedForeground)
                            .pointerCursor()
                    }
                    .buttonStyle(.plain)

                    ShadcnSlider(value: Binding(get: { vm.macVolume }, set: { vm.updateMacVolume($0) }), range: 0...1)

                    Button("Mako") {
                        vm.switchMacOutputToMako()
                    }
                    .buttonStyle(ShadcnButtonStyle(variant: .ghost, size: .sm))
                }
            }

            ShadcnSeparator()

            // Footer actions
            HStack {
                Button {
                    openWindow(id: "main")
                    NSApplication.shared.activate(ignoringOtherApps: true)
                } label: {
                    Label("打开控制中心", systemImage: "macwindow")
                }
                .buttonStyle(ShadcnButtonStyle(variant: .secondary, size: .sm))

                Spacer()

                Button("退出") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(ShadcnButtonStyle(variant: .ghost, size: .sm))
            }
        }
        .padding(14)
        .frame(width: 320)
        .background(UI.ColorToken.background)
    }
}
