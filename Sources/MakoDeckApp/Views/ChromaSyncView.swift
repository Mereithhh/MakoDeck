import SwiftUI
import MakoCore

struct ChromaSyncView: View {
    @Bindable var vm: MakoViewModel

    var body: some View {
        let isAllLit = vm.syncMasterBrightness > 0 && vm.syncEffect != .off
        let spatialColors = vm.deskLayout.slotOrder.map { vm.previewColor(for: $0) }

        VStack(alignment: .leading, spacing: UI.Space.lg) {
            // 1. Clean Editorial Page Header
            ShadcnPageHeader(
                title: "全桌面 Chroma 同步",
                subtitle: "按桌面实际物理摆放统一调度音箱、键盘、鼠标与鼠标垫的灯光与流向",
                statusText: "\(vm.connectedRGBCount)/4 RGB 在线",
                statusOnline: vm.connectedRGBCount > 0,
                accentStripColors: isAllLit ? spatialColors : nil
            ) {
                Button("立即同步") {
                    vm.syncAllNow()
                }
                .buttonStyle(ShadcnButtonStyle(variant: .outline, size: .md))

                Button(isAllLit ? "全部熄灯" : "全部点亮") {
                    vm.toggleAllDeskLights()
                }
                .buttonStyle(ShadcnButtonStyle(variant: isAllLit ? .secondary : .primary, size: .md))
            }

            // 2. Spatial Desk Topology Card
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "桌面空间摆放",
                        description: "多色渐变与空间流光会按从左到右的真实坐标连续过渡"
                    ) {
                        ShadcnTabs(
                            tabs: DeskWaveDirection.allCases,
                            selection: Binding(
                                get: { vm.deskLayout.waveDirection },
                                set: { vm.setDeskWaveDirection($0) }
                            ),
                            title: { $0.shortName },
                            fullWidth: false
                        )
                    }

                    // Preset selector + non-RGB mic note
                    HStack(spacing: UI.Space.sm) {
                        ForEach([DeskLayoutPreset.rightHanded, .leftHanded, .speakersCenter]) { preset in
                            Button(preset.displayName) {
                                vm.applyDeskLayoutPreset(preset)
                            }
                            .buttonStyle(ShadcnButtonStyle(
                                variant: vm.deskLayout.preset == preset ? .selected : .outline,
                                size: .sm
                            ))
                        }
                        Spacer()
                        if vm.seiren.isConnected {
                            Text("Seiren V3 Mini 仅含静音状态灯，不参与 RGB 同步")
                                .font(UI.FontToken.micro)
                                .foregroundStyle(UI.ColorToken.subtleForeground)
                        }
                    }

                    // 4 Physical Desk Slots
                    HStack(spacing: UI.Space.sm) {
                        ForEach(Array(vm.deskLayout.slotOrder.enumerated()), id: \.element.id) { idx, slot in
                            spatialSlotCard(
                                slot: slot,
                                index: idx,
                                total: vm.deskLayout.slotOrder.count,
                                color: vm.previewColor(for: slot)
                            )
                        }
                    }
                }
            }

            // 3. Master Sync Control Card
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnCardHeader(
                        "同步控制",
                        description: "勾选参与联动的设备，统一调节全局亮度、光效与色彩"
                    ) {
                        ShadcnBadge(vm.syncEffect.displayName, icon: vm.syncEffect.icon, variant: .primary)
                    }

                    // 2x2 Device Participation Grid
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: UI.Space.md), GridItem(.flexible(), spacing: UI.Space.md)], spacing: UI.Space.sm) {
                        deviceParticipationRow(
                            title: "Mako X 桌面音箱",
                            subtitle: vm.snapshot.isConnected ? "左 5 + 右 5 空间分区" : "离线",
                            icon: "hifispeaker.2.fill",
                            online: vm.snapshot.isConnected,
                            isOn: Binding(
                                get: { vm.syncIncludeMako },
                                set: { vm.setSyncParticipation(mako: $0) }
                            )
                        )
                        deviceParticipationRow(
                            title: "Huntsman V3 Pro 键盘",
                            subtitle: vm.huntsman.isConnected ? "全键背光 · 方向同步" : "离线",
                            icon: "keyboard.fill",
                            online: vm.huntsman.isConnected,
                            isOn: Binding(
                                get: { vm.syncIncludeHuntsman },
                                set: { vm.setSyncParticipation(huntsman: $0) }
                            )
                        )
                        deviceParticipationRow(
                            title: "Basilisk V3 Pro 鼠标",
                            subtitle: vm.basilisk.isConnected ? (vm.basilisk.isWirelessDongle ? "2.4G 无线 · 三区联动" : "有线 · 三区联动") : "离线",
                            icon: "computermouse.fill",
                            online: vm.basilisk.isConnected,
                            isOn: Binding(
                                get: { vm.syncIncludeBasilisk },
                                set: { vm.setSyncParticipation(basilisk: $0) }
                            )
                        )
                        deviceParticipationRow(
                            title: "Firefly V2 Pro 鼠标垫",
                            subtitle: vm.firefly.isConnected ? "17 颗 LED 空间同相" : "离线",
                            icon: "rectangle.inset.filled",
                            online: vm.firefly.isConnected,
                            isOn: Binding(
                                get: { vm.syncIncludeFirefly },
                                set: { vm.setSyncParticipation(firefly: $0) }
                            )
                        )
                    }

                    ShadcnToggleRow(
                        title: "启动、唤醒与重连时自动恢复灯光",
                        description: "保存当前主题、配色与亮度，开机登录、休眠唤醒及拔插 USB 时自动静默同步",
                        isOn: $vm.autoSyncOnLaunchAndWake
                    )

                    ShadcnSeparator()

                    // Custom Smooth Brightness Slider
                    ShadcnSliderField(
                        label: "全局亮度",
                        valueText: "\(Int(round(Double(vm.syncMasterBrightness) / 255.0 * 100)))%",
                        value: Binding(
                            get: { Double(vm.syncMasterBrightness) },
                            set: { vm.setUnifiedBrightness(UInt8(round($0))) }
                        ),
                        range: 0...255
                    )

                    // Unified Effects Grid (Clean shadcn selectable options)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.sm), count: 3), spacing: UI.Space.sm) {
                        ForEach(UnifiedChromaEffect.allCases) { fx in
                            ShadcnOptionButton(
                                title: fx.displayName,
                                icon: fx.icon,
                                isSelected: vm.syncEffect == fx
                            ) {
                                vm.applyUnifiedEffect(fx)
                            }
                        }
                    }

                    if vm.syncEffect == .static || vm.syncEffect == .breathing {
                        ShadcnSeparator()
                        ShadcnColorBar(
                            primaryLabel: "主色",
                            primaryColor: Binding(
                                get: { vm.syncPrimaryColor.swiftUIColor },
                                set: {
                                    vm.syncPrimaryColor = MakoRGB(swiftUIColor: $0)
                                    vm.applyUnifiedColorUpdateThrottled()
                                }
                            ),
                            showDualControls: vm.syncEffect == .breathing,
                            randomToggle: Binding(
                                get: { vm.syncBreathingRandom },
                                set: {
                                    vm.syncBreathingRandom = $0
                                    vm.applyUnifiedEffect(.breathing)
                                }
                            ),
                            secondaryColor: Binding(
                                get: { vm.syncSecondaryColor.swiftUIColor },
                                set: {
                                    vm.syncSecondaryColor = MakoRGB(swiftUIColor: $0)
                                    vm.applyUnifiedColorUpdateThrottled()
                                }
                            ),
                            onSwatchSelected: { swatch in
                                vm.syncPrimaryColor = swatch
                                vm.applyUnifiedEffect(vm.syncEffect)
                            }
                        )
                    }
                }
            }

            // 4. Full-Desk Curated Themes
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "桌面氛围主题",
                        description: "一键套用预设亮度、光效与空间渐变配色"
                    )

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: UI.Space.md), count: 3), spacing: UI.Space.md) {
                        ForEach(FullDeskTheme.presets) { theme in
                            ThemePresetTile(theme: theme) {
                                vm.applyFullDeskTheme(theme)
                            }
                        }
                    }
                }
            }
        }
    }

    private func spatialSlotCard(slot: DeskSpatialSlot, index: Int, total: Int, color: Color) -> some View {
        let online: Bool = {
            switch slot {
            case .makoLeft, .makoRight: return vm.snapshot.isConnected
            case .huntsman: return vm.huntsman.isConnected
            case .fireflyAndMouse: return vm.firefly.isConnected || vm.basilisk.isConnected
            }
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: slot.symbolName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(online ? UI.ColorToken.foreground : UI.ColorToken.subtleForeground)
                Text(slot.title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(online ? UI.ColorToken.foreground : UI.ColorToken.subtleForeground)
                    .lineLimit(1)
                Spacer(minLength: 2)
                HStack(spacing: 3) {
                    moveChevron("chevron.left", enabled: index > 0) {
                        vm.moveDeskSlot(slot, offset: -1)
                    }
                    moveChevron("chevron.right", enabled: index < total - 1) {
                        vm.moveDeskSlot(slot, offset: 1)
                    }
                }
            }

            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(online ? color : UI.ColorToken.secondary)
                .frame(height: 3)

            HStack {
                Text("#\(index + 1)")
                    .font(UI.FontToken.monoSmall)
                    .foregroundStyle(UI.ColorToken.subtleForeground)
                Spacer()
                Text(slot.shortLabel)
                    .font(UI.FontToken.monoSmall)
                    .foregroundStyle(UI.ColorToken.mutedForeground)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .fill(UI.ColorToken.muted)
        )
        .overlay(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .strokeBorder(UI.ColorToken.border, lineWidth: 1)
        )
    }

    private func moveChevron(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(enabled ? UI.ColorToken.mutedForeground : UI.ColorToken.subtleForeground.opacity(0.3))
                .frame(width: 18, height: 18)
                .background(UI.ColorToken.secondary.opacity(enabled ? 0.7 : 0.25), in: RoundedRectangle(cornerRadius: UI.Radius.xs))
                .pointerCursor()
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func deviceParticipationRow(title: String, subtitle: String, icon: String, online: Bool, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(online && isOn.wrappedValue ? UI.ColorToken.primary : UI.ColorToken.subtleForeground)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1.5) {
                Text(title)
                    .font(UI.FontToken.label)
                    .foregroundStyle(UI.ColorToken.foreground)
                    .lineLimit(1)
                Text(subtitle)
                    .font(UI.FontToken.micro)
                    .foregroundStyle(online ? UI.ColorToken.mutedForeground : UI.ColorToken.destructive)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            ShadcnSwitch(isOn: isOn, compact: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .fill(UI.ColorToken.muted)
        )
        .overlay(
            RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                .strokeBorder(UI.ColorToken.border, lineWidth: 1)
        )
    }
}

private struct ThemePresetTile: View {
    let theme: FullDeskTheme
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(theme.name)
                        .font(UI.FontToken.label)
                        .foregroundStyle(UI.ColorToken.foreground)
                        .lineLimit(1)
                    Spacer()
                    Text("\(Int(round(Double(theme.brightness) / 255.0 * 100)))%")
                        .font(UI.FontToken.monoSmall)
                        .foregroundStyle(UI.ColorToken.subtleForeground)
                }
                Text(theme.subtitle)
                    .font(UI.FontToken.micro)
                    .foregroundStyle(UI.ColorToken.mutedForeground)
                    .lineLimit(1)

                LinearGradient(
                    colors: theme.brightness == 0
                        ? [UI.ColorToken.secondary, UI.ColorToken.secondary]
                        : theme.makoZones.map(\.swiftUIColor),
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 3.5)
                .clipShape(Capsule())
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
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
