import SwiftUI
import MakoCore

struct BasiliskMouseView: View {
    var vm: MakoViewModel

    private let quickDPIs = [400, 800, 1600, 3200, 6400]
    private let mouseEffects: [Razer25ChromaEffect] = [.off, .static, .breathing, .spectrum, .wave]

    var body: some View {
        let connSubtitle = vm.basilisk.isWirelessDongle ? "2.4GHz HyperSpeed 无线接收器" : "USB-C 有线直连"

        VStack(alignment: .leading, spacing: UI.Space.lg) {
            ShadcnPageHeader(
                title: "Razer Basilisk V3 Pro 35K",
                subtitle: "\(connSubtitle) · Focus Pro 35K 光学传感器 · 固件 \(vm.basilisk.firmwareVersion)",
                statusText: vm.basilisk.isConnected ? (vm.basilisk.isWirelessDongle ? "2.4G 在线" : "有线在线") : "离线",
                statusOnline: vm.basilisk.isConnected,
                stats: [
                    ShadcnHeaderStat("\(String(vm.basilisk.dpiX)) DPI", variant: .primary),
                    ShadcnHeaderStat("\(String(vm.basilisk.pollingRateHz))Hz", variant: .neutral),
                    ShadcnHeaderStat(
                        "\(vm.basilisk.batteryPercent)%",
                        icon: vm.basilisk.isCharging ? "battery.100.bolt" : "battery.100",
                        variant: vm.basilisk.batteryPercent > 25 ? .neutral : .destructive
                    )
                ]
            )

            // 1. DPI & Polling Rate Studio
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnCardHeader(
                        "光学传感器与 DPI",
                        description: "实时调节 100 – 35,000 DPI，同步写入鼠标 5 档板载内存"
                    ) {
                        Text("\(String(vm.basilisk.dpiX)) DPI")
                            .font(UI.FontToken.kpi)
                            .foregroundStyle(UI.ColorToken.primary)
                    }

                    // 5-Stage Selector
                    HStack(spacing: UI.Space.sm) {
                        ForEach(0..<vm.basilisk.dpiStages.count, id: \.self) { idx in
                            let stage = idx + 1
                            let val = vm.basilisk.dpiStages[idx]
                            let active = vm.basilisk.activeDPIStage == stage
                            Button {
                                vm.selectBasiliskDPIStage(stage)
                            } label: {
                                VStack(spacing: 2) {
                                    Text("档位 \(stage)")
                                        .font(UI.FontToken.micro)
                                        .foregroundStyle(active ? UI.ColorToken.primary : UI.ColorToken.subtleForeground)
                                    Text(String(val))
                                        .font(UI.FontToken.mono)
                                        .foregroundStyle(UI.ColorToken.foreground)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                            }
                            .buttonStyle(ShadcnButtonStyle(variant: active ? .selected : .outline, size: .sm, fullWidth: true))
                        }
                    }

                    // Smooth DPI Slider
                    ShadcnSliderField(
                        label: "微调",
                        valueText: String(vm.basilisk.dpiX),
                        value: Binding(
                            get: { Double(vm.basilisk.dpiX) },
                            set: { vm.setBasiliskDPI(Int(round($0 / 50.0) * 50.0)) }
                        ),
                        range: 100...16000,
                        labelWidth: 48
                    )

                    ShadcnSeparator()

                    HStack(spacing: UI.Space.sm) {
                        ForEach(quickDPIs, id: \.self) { dpi in
                            Button(String(dpi)) {
                                vm.setBasiliskDPI(dpi)
                            }
                            .buttonStyle(ShadcnButtonStyle(variant: vm.basilisk.dpiX == dpi ? .selected : .outline, size: .sm))
                        }

                        Spacer()

                        HStack(spacing: 6) {
                            Text("轮询率")
                                .font(UI.FontToken.caption)
                                .foregroundStyle(UI.ColorToken.mutedForeground)
                            ForEach([125, 500, 1000], id: \.self) { hz in
                                Button("\(String(hz))Hz") {
                                    vm.setBasiliskPollingRate(hz)
                                }
                                .buttonStyle(ShadcnButtonStyle(variant: vm.basilisk.pollingRateHz == hz ? .selected : .outline, size: .sm))
                            }
                        }
                    }
                }
            }

            // 2. HyperScroll Wheel + Wireless Power & Battery
            HStack(alignment: .top, spacing: UI.Space.lg) {
                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "HyperScroll 智能滚轮",
                            description: "切换段落滚轮与无极疾速滚轮"
                        )

                        ShadcnTabs(
                            tabs: BasiliskScrollMode.allCases,
                            selection: Binding(
                                get: { vm.basilisk.scrollMode },
                                set: { vm.setBasiliskScrollMode($0) }
                            ),
                            title: { $0.displayName }
                        )

                        ShadcnSeparator()

                        ShadcnToggleRow(
                            title: "Smart-Reel 自动切换",
                            description: "快速拨动滚轮时自动由段落切换为无极滚动",
                            isOn: Binding(
                                get: { vm.basilisk.smartReelEnabled },
                                set: { vm.setBasiliskSmartReel($0) }
                            )
                        )

                        ShadcnToggleRow(
                            title: "滚轮加速度",
                            description: "滚动越快，页面翻滚距离越大",
                            tint: UI.ColorToken.info,
                            isOn: Binding(
                                get: { vm.basilisk.scrollAccelEnabled },
                                set: { vm.setBasiliskScrollAccel($0) }
                            )
                        )
                    }
                }

                ShadcnCard(fillHeight: true) {
                    VStack(alignment: .leading, spacing: UI.Space.md) {
                        ShadcnCardHeader(
                            "电量与无线省电",
                            description: vm.basilisk.isWirelessDongle
                                ? (vm.basilisk.isCharging ? "2.4G 接收器在线 · 充电中" : "2.4GHz 无线供电 · 自动定时同步电量")
                                : "USB-C 有线供电与充电"
                        )

                        HStack(spacing: UI.Space.sm) {
                            Text("\(vm.basilisk.batteryPercent)%")
                                .font(UI.FontToken.kpi)
                                .foregroundStyle(vm.basilisk.batteryPercent > 25 ? UI.ColorToken.primary : UI.ColorToken.destructive)
                            if vm.basilisk.isCharging {
                                ShadcnBadge("充电中", icon: "bolt.fill", variant: .primary)
                            } else if vm.basilisk.isWirelessDongle {
                                ShadcnBadge("2.4G 无线", icon: "antenna.radiowaves.left.and.right", variant: .info)
                            }
                            Spacer()
                        }

                        ShadcnSeparator()

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("闲置休眠时长")
                                    .font(UI.FontToken.caption)
                                    .foregroundStyle(UI.ColorToken.mutedForeground)
                                Spacer()
                                Text("\(vm.basilisk.idleSleepSeconds / 60) 分钟")
                                    .font(UI.FontToken.monoSmall)
                                    .foregroundStyle(UI.ColorToken.foreground)
                            }
                            HStack(spacing: 6) {
                                ForEach([1, 3, 5, 10, 15], id: \.self) { m in
                                    Button("\(m)m") {
                                        vm.setBasiliskIdleSleep(minutes: m)
                                    }
                                    .buttonStyle(ShadcnButtonStyle(variant: vm.basilisk.idleSleepSeconds == m * 60 ? .selected : .outline, size: .sm, fullWidth: true))
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("低电量省电阈值")
                                    .font(UI.FontToken.caption)
                                    .foregroundStyle(UI.ColorToken.mutedForeground)
                                Spacer()
                                Text("\(vm.basilisk.lowBatteryThresholdPercent)%")
                                    .font(UI.FontToken.monoSmall)
                                    .foregroundStyle(UI.ColorToken.warning)
                            }
                            HStack(spacing: 6) {
                                ForEach([5, 15, 30, 50], id: \.self) { pct in
                                    Button("\(pct)%") {
                                        vm.setBasiliskLowBatteryWarning(percent: pct)
                                    }
                                    .buttonStyle(ShadcnButtonStyle(variant: abs(vm.basilisk.lowBatteryThresholdPercent - pct) <= 1 ? .selected : .outline, size: .sm, fullWidth: true))
                                }
                            }
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            // 3. 3-Region Chroma RGB
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "三区 Chroma RGB 灯效",
                        description: "独立调节滚轮、Logo 与 11 区底盘环光亮度及内置灯效"
                    )

                    HStack(spacing: UI.Space.sm) {
                        ForEach(mouseEffects) { fx in
                            ShadcnOptionButton(title: fx.displayName, isSelected: vm.basilisk.chromaEffect == fx) {
                                vm.setBasiliskChromaEffect(fx)
                            }
                        }
                    }

                    if vm.basilisk.chromaEffect == .static || vm.basilisk.chromaEffect == .breathing {
                        ShadcnSeparator()
                        ShadcnColorBar(
                            primaryLabel: "主色",
                            primaryColor: Binding(
                                get: { vm.basilisk.primaryColor.swiftUIColor },
                                set: { vm.setBasiliskChromaEffect(vm.basilisk.chromaEffect, color: MakoRGB(swiftUIColor: $0)) }
                            ),
                            onSwatchSelected: { swatch in
                                vm.setBasiliskChromaEffect(vm.basilisk.chromaEffect, color: swatch)
                            }
                        )
                    }

                    ShadcnSeparator()

                    ShadcnSliderField(
                        label: "底盘环光",
                        valueText: "\(Int(round(Double(vm.basilisk.brightnessUnderglow) / 255.0 * 100)))%",
                        value: Binding(get: { Double(vm.basilisk.brightnessUnderglow) }, set: { vm.setBasiliskRegionBrightness(region: 0x0A, value: UInt8(round($0))) }),
                        range: 0...255
                    )
                    ShadcnSliderField(
                        label: "滚轮灯效",
                        valueText: "\(Int(round(Double(vm.basilisk.brightnessScroll) / 255.0 * 100)))%",
                        value: Binding(get: { Double(vm.basilisk.brightnessScroll) }, set: { vm.setBasiliskRegionBrightness(region: 0x01, value: UInt8(round($0))) }),
                        range: 0...255
                    )
                    ShadcnSliderField(
                        label: "Logo 灯效",
                        valueText: "\(Int(round(Double(vm.basilisk.brightnessLogo) / 255.0 * 100)))%",
                        value: Binding(get: { Double(vm.basilisk.brightnessLogo) }, set: { vm.setBasiliskRegionBrightness(region: 0x04, value: UInt8(round($0))) }),
                        range: 0...255
                    )
                }
            }
        }
    }
}
