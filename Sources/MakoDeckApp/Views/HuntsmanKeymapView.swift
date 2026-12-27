import SwiftUI
import AppKit
import MakoCore

private enum RemapCategoryTab: String, CaseIterable, Identifiable {
    case keyboard = "快捷键 / 录制"
    case media = "多媒体与系统"
    case mouse = "鼠标与滚轮"
    case razer = "雷蛇特技"
    case analog = "光轴行程 / RT"
    case disable = "禁用"

    var id: String { rawValue }
}

private struct MacShortcutPreset: Identifiable {
    let id: String
    let title: String
    let badge: String
    let modifiers: HuntsmanModifiers
    let hidKey: UInt8

    static let all: [MacShortcutPreset] = [
        .init(id: "shot_area", title: "区域截屏", badge: "⇧⌘4", modifiers: [.leftGUI, .leftShift], hidKey: 0x21),
        .init(id: "shot_full", title: "全屏截屏", badge: "⇧⌘3", modifiers: [.leftGUI, .leftShift], hidKey: 0x20),
        .init(id: "spotlight", title: "聚焦搜索", badge: "⌘Space", modifiers: [.leftGUI], hidKey: 0x2C),
        .init(id: "lock", title: "立即锁屏", badge: "⌃⌘Q", modifiers: [.leftCtrl, .leftGUI], hidKey: 0x14),
        .init(id: "app_switch", title: "切换应用", badge: "⌘Tab", modifiers: [.leftGUI], hidKey: 0x2B),
        .init(id: "space_left", title: "左切桌面", badge: "⌃←", modifiers: [.leftCtrl], hidKey: 0x50),
        .init(id: "space_right", title: "右切桌面", badge: "⌃→", modifiers: [.leftCtrl], hidKey: 0x4F),
        .init(id: "copy", title: "复制", badge: "⌘C", modifiers: [.leftGUI], hidKey: 0x06),
        .init(id: "paste", title: "粘贴", badge: "⌘V", modifiers: [.leftGUI], hidKey: 0x19),
        .init(id: "close_tab", title: "关闭标签", badge: "⌘W", modifiers: [.leftGUI], hidKey: 0x1A),
        .init(id: "mission", title: "调度中心", badge: "⌃↑", modifiers: [.leftCtrl], hidKey: 0x52),
        .init(id: "emoji", title: "表情符号", badge: "⌃⌘Space", modifiers: [.leftCtrl, .leftGUI], hidKey: 0x2C)
    ]
}

/// Converts macOS Carbon/AppKit virtual keyCode (kVK_*) to USB HID Usage Page 0x07 code.
private enum MacKeyCodeToHID {
    static let map: [UInt16: UInt8] = [
        // Letters
        0x00: 0x04, // A
        0x0B: 0x05, // B
        0x08: 0x06, // C
        0x02: 0x07, // D
        0x0E: 0x08, // E
        0x03: 0x09, // F
        0x05: 0x0A, // G
        0x04: 0x0B, // H
        0x22: 0x0C, // I
        0x26: 0x0D, // J
        0x28: 0x0E, // K
        0x25: 0x0F, // L
        0x2E: 0x10, // M
        0x2D: 0x11, // N
        0x1F: 0x12, // O
        0x23: 0x13, // P
        0x0C: 0x14, // Q
        0x0F: 0x15, // R
        0x01: 0x16, // S
        0x11: 0x17, // T
        0x20: 0x18, // U
        0x09: 0x19, // V
        0x0D: 0x1A, // W
        0x07: 0x1B, // X
        0x10: 0x1C, // Y
        0x06: 0x1D, // Z
        // Numbers & Symbols
        0x12: 0x1E, // 1
        0x13: 0x1F, // 2
        0x14: 0x20, // 3
        0x15: 0x21, // 4
        0x17: 0x22, // 5
        0x16: 0x23, // 6
        0x1A: 0x24, // 7
        0x1C: 0x25, // 8
        0x19: 0x26, // 9
        0x1D: 0x27, // 0
        0x1B: 0x2D, // -
        0x18: 0x2E, // =
        0x21: 0x2F, // [
        0x1E: 0x30, // ]
        0x2A: 0x31, // \
        0x29: 0x33, // ;
        0x27: 0x34, // '
        0x32: 0x35, // `
        0x2B: 0x36, // ,
        0x2F: 0x37, // .
        0x2C: 0x38, // /
        // Control & Navigation
        0x24: 0x28, // Return
        0x35: 0x29, // Escape
        0x33: 0x2A, // Backspace
        0x30: 0x2B, // Tab
        0x31: 0x2C, // Space
        0x39: 0x39, // CapsLock
        0x72: 0x49, // Insert/Help
        0x73: 0x4A, // Home
        0x74: 0x4B, // PageUp
        0x75: 0x4C, // ForwardDelete
        0x77: 0x4D, // End
        0x79: 0x4E, // PageDown
        0x7C: 0x4F, // Right
        0x7B: 0x50, // Left
        0x7D: 0x51, // Down
        0x7E: 0x52, // Up
        // Function Keys
        0x7A: 0x3A, // F1
        0x78: 0x3B, // F2
        0x63: 0x3C, // F3
        0x76: 0x3D, // F4
        0x60: 0x3E, // F5
        0x61: 0x3F, // F6
        0x62: 0x40, // F7
        0x64: 0x41, // F8
        0x65: 0x42, // F9
        0x6D: 0x43, // F10
        0x67: 0x44, // F11
        0x6F: 0x45, // F12
        0x69: 0x68, // F13
        0x6B: 0x69, // F14
        0x71: 0x6A, // F15
        0x6A: 0x6B, // F16
        0x40: 0x6C, // F17
        0x4F: 0x6D, // F18
        0x50: 0x6E, // F19
        0x5A: 0x6F  // F20
    ]

    static func modifiers(from flags: NSEvent.ModifierFlags) -> HuntsmanModifiers {
        var result: HuntsmanModifiers = []
        if flags.contains(.control) { result.insert(.leftCtrl) }
        if flags.contains(.option)  { result.insert(.leftAlt) }
        if flags.contains(.shift)   { result.insert(.leftShift) }
        if flags.contains(.command) { result.insert(.leftGUI) }
        return result
    }
}

struct HuntsmanKeymapView: View {
    var vm: MakoViewModel

    @State private var activeCategory: RemapCategoryTab = .keyboard
    @State private var draftModifiers: HuntsmanModifiers = []
    @State private var draftHIDKey: UInt8 = 0x04
    @State private var showManualKeyPicker: Bool = false
    @State private var keyFilterCategory: String = "字母"

    // Live keyboard shortcut recording (zero Accessibility permission — local NSEvent monitor)
    @State private var isRecordingShortcut: Bool = false
    @State private var keyMonitor: Any?

    // Per-key or All-keys Analog Optical tuning draft
    @State private var draftActuationMm: Double = 2.0
    @State private var draftRTEnabled: Bool = false
    @State private var draftRTUpMm: Double = 0.3
    @State private var draftRTDownMm: Double = 0.3
    @State private var analogApplyToAll: Bool = false

    private let hidCategories = ["字母", "数字与符号", "控制与编辑", "功能键"]

    private var selectedMeta: HuntsmanPhysicalKey {
        HuntsmanTKLKeyCatalog.key(for: vm.huntsmanSelectedKeyId)
            ?? HuntsmanPhysicalKey(keyId: vm.huntsmanSelectedKeyId, label: "#\(vm.huntsmanSelectedKeyId)", defaultAction: .disabled, isAnalogOptical: false)
    }

    private var selectedLiveAction: HuntsmanKeyAction {
        vm.huntsmanKeyMap[vm.huntsmanSelectedKeyId] ?? selectedMeta.defaultAction
    }

    private var isMediaButtonSelected: Bool { [205, 202, 201].contains(vm.huntsmanSelectedKeyId) }
    private var isDedicatedButtonSelected: Bool { [214, 215, 216].contains(vm.huntsmanSelectedKeyId) }
    private var isDialSelected: Bool { [204, 206, 200].contains(vm.huntsmanSelectedKeyId) }

    var body: some View {
        VStack(spacing: 12) {
            // Driver Mode Warning Banner (only shown if keyboard is stuck in Synapse Driver Mode)
            if !vm.huntsman.deviceMode.isOnboardHardware {
                driverModeWarningBanner
            }

            // 1. Unified 1:1 Physical TKL Chassis (Top-Right 2 Buttons + Dial integrated right above Nav cluster!)
            physicalKeyboardChassis

            // 2. Directly Below — Fixed In-Screen Deep Remap & Live Recorder Inspector (Zero back-and-forth scrolling!)
            deepRemapInspector
        }
        .onAppear {
            if vm.huntsmanKeyMap.isEmpty && vm.huntsman.isConnected {
                Task { await vm.refreshHuntsmanKeymap() }
            }
            syncDraftsFromSelection()
        }
        .onDisappear {
            stopShortcutRecording()
        }
        .onChange(of: vm.huntsmanSelectedKeyId) { _, _ in
            stopShortcutRecording()
            syncDraftsFromSelection()
        }
        .onChange(of: vm.huntsmanSelectedAnalogTuning) { _, tuning in
            if let tuning {
                draftActuationMm = tuning.actuationMm
                draftRTEnabled = tuning.rapidTriggerEnabled
                draftRTUpMm = tuning.rapidTriggerUpMm
                draftRTDownMm = tuning.rapidTriggerDownMm
            }
        }
    }

    // MARK: - Driver Mode Alert Banner

    private var driverModeWarningBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(RazerTheme.warningAmber)
            VStack(alignment: .leading, spacing: 2) {
                Text("键盘当前处于 Synapse 驱动劫持模式 (Driver Mode)")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(.white)
                Text("该模式下滚轮会被强行当作鼠标滚轮。切回板载硬件模式后，滚轮音量与所有改键即刻原生生效。")
                    .font(.system(size: 11))
                    .foregroundStyle(RazerTheme.warningAmber)
            }
            Spacer()
            Button("一键切回板载硬件模式") {
                vm.setHuntsmanDeviceMode(.normal)
            }
            .buttonStyle(RazerPillButtonStyle(isActive: true, accent: RazerTheme.acidGreen))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(RazerTheme.warningAmber.opacity(0.10))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(RazerTheme.warningAmber.opacity(0.45), lineWidth: 1))
        )
    }

    // MARK: - 1. 1:1 Physical TKL Keyboard Chassis with Top-Right Dial & 2 Physical Buttons

    private var physicalKeyboardChassis: some View {
        let unitW: CGFloat = 33
        let gap: CGFloat = 3.5

        return RazerCard(padding: 13) {
            VStack(alignment: .leading, spacing: 10) {
                // Compact Top Toolbar: Layer + Quick Dial Mode + Sync
                HStack(spacing: 8) {
                    ForEach(HuntsmanKeyLayer.allCases) { layer in
                        Button(layer == .normal ? "默认层" : "Fn 组合层") {
                            vm.setHuntsmanKeyLayer(layer)
                        }
                        .buttonStyle(RazerPillButtonStyle(
                            isActive: vm.huntsmanKeyLayer == layer,
                            accent: layer == .normal ? RazerTheme.acidGreen : RazerTheme.cyberCyan
                        ))
                    }

                    Divider().frame(height: 16).overlay(Color.white.opacity(0.12))

                    // Quick Dial Presets inline
                    let dialIsVol = vm.huntsmanKeyMap[204] == .mediaKey(usage: HuntsmanMediaUsage.volumeUp.rawValue)
                        && vm.huntsmanKeyMap[206] == .mediaKey(usage: HuntsmanMediaUsage.volumeDown.rawValue)
                    Text("滚轮:")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    dialQuickPill("音量", active: dialIsVol) {
                        vm.applyHuntsmanDialPreset(
                            up: .mediaKey(usage: HuntsmanMediaUsage.volumeUp.rawValue),
                            down: .mediaKey(usage: HuntsmanMediaUsage.volumeDown.rawValue),
                            click: .mediaKey(usage: HuntsmanMediaUsage.muteVolume.rawValue),
                            name: "音量控制"
                        )
                    }
                    dialQuickPill("亮度", active: vm.huntsmanKeyMap[204] == .mediaKey(usage: HuntsmanMediaUsage.brightnessUp.rawValue)) {
                        vm.applyHuntsmanDialPreset(
                            up: .mediaKey(usage: HuntsmanMediaUsage.brightnessUp.rawValue),
                            down: .mediaKey(usage: HuntsmanMediaUsage.brightnessDown.rawValue),
                            click: .mediaKey(usage: HuntsmanMediaUsage.playPause.rawValue),
                            name: "屏幕亮度"
                        )
                    }
                    dialQuickPill("切歌", active: vm.huntsmanKeyMap[204] == .mediaKey(usage: HuntsmanMediaUsage.nextTrack.rawValue)) {
                        vm.applyHuntsmanDialPreset(
                            up: .mediaKey(usage: HuntsmanMediaUsage.nextTrack.rawValue),
                            down: .mediaKey(usage: HuntsmanMediaUsage.previousTrack.rawValue),
                            click: .mediaKey(usage: HuntsmanMediaUsage.playPause.rawValue),
                            name: "切歌控制"
                        )
                    }
                    dialQuickPill("滚动", active: vm.huntsmanKeyMap[204] == .mouseButton(buttonId: HuntsmanMouseAction.scrollUp.rawValue)) {
                        vm.applyHuntsmanDialPreset(
                            up: .mouseButton(buttonId: HuntsmanMouseAction.scrollUp.rawValue),
                            down: .mouseButton(buttonId: HuntsmanMouseAction.scrollDown.rawValue),
                            click: .mouseButton(buttonId: HuntsmanMouseAction.middleClick.rawValue),
                            name: "页面滚动"
                        )
                    }

                    Spacer()

                    Button {
                        Task { await vm.refreshHuntsmanKeymap() }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 10.5, weight: .bold))
                            Text(vm.huntsmanKeymapLoading ? "读取中" : "同步")
                        }
                    }
                    .buttonStyle(RazerPillButtonStyle(isActive: false))
                    .disabled(vm.huntsmanKeymapLoading)
                }

                // 1:1 Physical Keyboard Chassis (Top Bezel with Top-Right Buttons + Dial aligned over Nav Cluster!)
                ScrollView(.horizontal, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 8) {
                        // Top Bezel Row: Branding on left + 1:1 Top-Right Physical Cluster aligned directly above PrtSc/ScrLk/Pause!
                        HStack(alignment: .center, spacing: 12) {
                            HStack(spacing: 8) {
                                Text("CLICK ANY KEY, BUTTON OR DIAL TO REMAP")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.38))
                                    .tracking(0.6)
                                Spacer()
                                HStack(spacing: 10) {
                                    legendDot(RazerTheme.acidGreen, "当前选中")
                                    legendDot(RazerTheme.warningAmber, "已改键")
                                }
                            }
                            .frame(width: 545)

                            // Physical Top-Right Cluster: [Button 1: Media] [Button 2: Dedicated] [Digital Dial ↑ / ● / ↓]
                            topRightPhysicalCluster
                        }

                        // TKL 87-Key Matrix
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: gap) {
                                ForEach(Array(HuntsmanTKLKeyCatalog.mainRows.enumerated()), id: \.offset) { rowIdx, row in
                                    HStack(spacing: gap) {
                                        ForEach(row) { key in
                                            TKLKeycapButton(
                                                key: key,
                                                unitWidth: unitW,
                                                gap: gap,
                                                isSelected: vm.huntsmanSelectedKeyId == key.id,
                                                liveAction: vm.huntsmanKeyMap[key.id]
                                            ) {
                                                vm.selectHuntsmanKey(key.id)
                                            }
                                            if rowIdx == 0 && (key.id == 110 || key.id == 115 || key.id == 119) {
                                                Spacer().frame(width: key.id == 110 ? 15 : 9)
                                            }
                                        }
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: gap) {
                                ForEach(Array(HuntsmanTKLKeyCatalog.navRows.enumerated()), id: \.offset) { _, row in
                                    HStack(spacing: gap) {
                                        ForEach(0..<row.count, id: \.self) { colIdx in
                                            if let key = row[colIdx] {
                                                TKLKeycapButton(
                                                    key: key,
                                                    unitWidth: unitW,
                                                    gap: gap,
                                                    isSelected: vm.huntsmanSelectedKeyId == key.id,
                                                    liveAction: vm.huntsmanKeyMap[key.id]
                                                ) {
                                                    vm.selectHuntsmanKey(key.id)
                                                }
                                            } else {
                                                Color.clear.frame(width: unitW, height: 32)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(red: 0.045, green: 0.052, blue: 0.07))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
                    )
                }
            }
        }
    }

    private var topRightPhysicalCluster: some View {
        let mediaAct = vm.huntsmanKeyMap[205] ?? .mediaKey(usage: HuntsmanMediaUsage.playPause.rawValue)
        let btn2Act = vm.huntsmanKeyMap[214] ?? .razerSpecial(code: 0xF5)

        return HStack(spacing: 6) {
            // Physical Button 1: Dedicated Media Button (1x / 2x / 3x click inside editor)
            Button {
                vm.selectHuntsmanKey(isMediaButtonSelected ? vm.huntsmanSelectedKeyId : 205)
            } label: {
                VStack(spacing: 1) {
                    Image(systemName: "playpause.fill")
                        .font(.system(size: 8.5, weight: .bold))
                    Text(mediaAct.shortBadge)
                        .font(.system(size: 7.5, weight: .black, design: .monospaced))
                        .lineLimit(1)
                }
                .foregroundStyle(isMediaButtonSelected ? Color.black : RazerTheme.cyberCyan)
                .frame(width: 40, height: 30)
                .razerInteractiveTile(accent: RazerTheme.cyberCyan, isSelected: isMediaButtonSelected, cornerRadius: 8)
            }
            .buttonStyle(.plain)
            .help("右上按钮 1 · 媒体控制键（支持单击/双击/三击分别定制）")

            // Physical Button 2: Dedicated Control Button (214/215/216)
            Button {
                vm.selectHuntsmanKey(isDedicatedButtonSelected ? vm.huntsmanSelectedKeyId : 214)
            } label: {
                VStack(spacing: 1) {
                    Image(systemName: "square.grid.2x2.fill")
                        .font(.system(size: 8.5, weight: .bold))
                    Text(btn2Act.shortBadge)
                        .font(.system(size: 7.5, weight: .black, design: .monospaced))
                        .lineLimit(1)
                }
                .foregroundStyle(isDedicatedButtonSelected ? Color.black : RazerTheme.cyberCyan)
                .frame(width: 40, height: 30)
                .razerInteractiveTile(accent: RazerTheme.cyberCyan, isSelected: isDedicatedButtonSelected, cornerRadius: 8)
            }
            .buttonStyle(.plain)
            .help("右上按钮 2 · 专用功能键")

            // Physical Digital Dial (Knurled Wheel: ↑ Up / ● Click / ↓ Down)
            HStack(spacing: 2) {
                dialSegment(keyId: 204, icon: "arrow.up", fallback: "VOL+")
                dialSegment(keyId: 200, icon: "circle.fill", fallback: "MUTE")
                dialSegment(keyId: 206, icon: "arrow.down", fallback: "VOL-")
            }
            .padding(2)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(isDialSelected ? RazerTheme.acidGreen.opacity(0.6) : Color.white.opacity(0.14), lineWidth: 1))
            )
            .help("右上数字滚轮（分别点击 上旋 / 按压 / 下旋 独立定制）")
        }
    }

    private func dialSegment(keyId: UInt8, icon: String, fallback: String) -> some View {
        let selected = vm.huntsmanSelectedKeyId == keyId
        let badge = vm.huntsmanKeyMap[keyId]?.shortBadge ?? fallback
        return Button {
            vm.selectHuntsmanKey(keyId)
        } label: {
            VStack(spacing: 1) {
                Image(systemName: icon)
                    .font(.system(size: keyId == 200 ? 6 : 8, weight: .black))
                Text(badge)
                    .font(.system(size: 7, weight: .black, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundStyle(selected ? Color.black : RazerTheme.acidGreen)
            .frame(width: 34, height: 26)
            .razerInteractiveTile(accent: RazerTheme.acidGreen, isSelected: selected, cornerRadius: 6)
        }
        .buttonStyle(.plain)
    }

    private func dialQuickPill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(active ? Color.black : Color.white.opacity(0.82))
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .razerInteractiveTile(accent: RazerTheme.acidGreen, isSelected: active, cornerRadius: 7)
            .buttonStyle(.plain)
    }

    private func legendDot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label).font(.system(size: 9.5)).foregroundStyle(.secondary)
        }
    }

    // MARK: - 2. Compact In-Screen Deep Remap & Live Recorder Inspector

    private var deepRemapInspector: some View {
        RazerCard(accentGlow: true, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                // Header Row: Selected Key + Sub-Action Selector (for Multi-click Media Button / Dedicated Button / Dial) + Reset
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text(selectedMeta.detailName)
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text("→ \(selectedLiveAction.displayName)")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(RazerTheme.acidGreen)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(RazerTheme.acidGreen.opacity(0.12), in: Capsule())
                        }
                    }

                    Spacer()

                    // Contextual Sub-Slot Switcher when top-right Media/Dedicated/Dial is selected!
                    if isMediaButtonSelected {
                        HStack(spacing: 4) {
                            subSlotPill("单击", keyId: 205)
                            subSlotPill("双击", keyId: 202)
                            subSlotPill("三击", keyId: 201)
                        }
                    } else if isDedicatedButtonSelected {
                        HStack(spacing: 4) {
                            subSlotPill("槽位 214", keyId: 214)
                            subSlotPill("槽位 215", keyId: 215)
                            subSlotPill("槽位 216", keyId: 216)
                        }
                    } else if isDialSelected {
                        HStack(spacing: 4) {
                            subSlotPill("↑ 上旋", keyId: 204)
                            subSlotPill("● 按压", keyId: 200)
                            subSlotPill("↓ 下旋", keyId: 206)
                        }
                    }

                    Button("恢复默认") {
                        vm.resetHuntsmanKeyToDefault(selectedMeta.id)
                    }
                    .buttonStyle(RazerPillButtonStyle(isActive: false))
                }

                // Category Tabs (only show Analog Optical tab for analog keys)
                let visibleTabs: [RemapCategoryTab] = selectedMeta.isAnalogOptical
                    ? RemapCategoryTab.allCases
                    : RemapCategoryTab.allCases.filter { $0 != .analog }

                HStack(spacing: 6) {
                    ForEach(visibleTabs) { tab in
                        Button(tab.rawValue) {
                            activeCategory = tab
                        }
                        .buttonStyle(RazerPillButtonStyle(
                            isActive: activeCategory == tab,
                            accent: tab == .disable ? RazerTheme.dangerRed : (tab == .analog ? RazerTheme.cyberCyan : RazerTheme.acidGreen)
                        ))
                    }
                }

                // Editor Body
                switch activeCategory {
                case .keyboard:
                    keyboardRecorderEditor
                case .media:
                    mediaAndSystemEditor
                case .mouse:
                    mouseActionEditor
                case .razer:
                    razerSpecialEditor
                case .analog:
                    analogOpticalEditor
                case .disable:
                    disableKeyEditor
                }
            }
        }
    }

    private func subSlotPill(_ title: String, keyId: UInt8) -> some View {
        let active = vm.huntsmanSelectedKeyId == keyId
        return Button(title) {
            vm.selectHuntsmanKey(keyId)
        }
        .font(.system(size: 10.5, weight: .bold))
        .foregroundStyle(active ? Color.black : Color.white.opacity(0.8))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .razerInteractiveTile(accent: RazerTheme.cyberCyan, isSelected: active, cornerRadius: 7)
        .buttonStyle(.plain)
    }

    // MARK: - Live Shortcut Recorder + Curated Mac Presets + Optional Manual Key Picker

    private var keyboardRecorderEditor: some View {
        let previewAction = HuntsmanKeyAction.keyCode(modifiers: draftModifiers, hidKey: draftHIDKey)

        return VStack(alignment: .leading, spacing: 10) {
            // Live Press-to-Record Bar
            HStack(spacing: 10) {
                Button {
                    if isRecordingShortcut {
                        stopShortcutRecording()
                    } else {
                        startShortcutRecording()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(isRecordingShortcut ? RazerTheme.dangerRed : RazerTheme.cyberCyan)
                            .frame(width: 8, height: 8)
                            .shadow(color: isRecordingShortcut ? RazerTheme.dangerRed : RazerTheme.cyberCyan, radius: 5)
                        Text(isRecordingShortcut
                             ? "正在监听键盘… 请直接按下目标快捷键（按 Esc 取消）"
                             : "点击此处，直接按键盘录制快捷键")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(isRecordingShortcut ? RazerTheme.cyberCyan : .white)
                        Spacer()
                        Text(previewAction.displayName)
                            .font(.system(size: 12.5, weight: .black, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(RazerTheme.acidGreen.opacity(0.14), in: Capsule())
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .razerInteractiveTile(
                        accent: isRecordingShortcut ? RazerTheme.cyberCyan : RazerTheme.acidGreen,
                        isSelected: false,
                        cornerRadius: 10
                    )
                }
                .buttonStyle(.plain)

                Button("写入：\(previewAction.displayName)") {
                    stopShortcutRecording()
                    vm.assignHuntsmanKey(keyId: selectedMeta.id, action: previewAction)
                }
                .buttonStyle(RazerPillButtonStyle(isActive: true, accent: RazerTheme.acidGreen))

                Button(showManualKeyPicker ? "收起键表" : "手动选键") {
                    showManualKeyPicker.toggle()
                }
                .buttonStyle(RazerPillButtonStyle(isActive: showManualKeyPicker, accent: RazerTheme.cyberCyan))
            }

            // Curated macOS High-Frequency Shortcut Grid (1-click write)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(MacShortcutPreset.all) { preset in
                    let act = HuntsmanKeyAction.keyCode(modifiers: preset.modifiers, hidKey: preset.hidKey)
                    let isCurrent = selectedLiveAction == act
                    Button {
                        stopShortcutRecording()
                        draftModifiers = preset.modifiers
                        draftHIDKey = preset.hidKey
                        vm.assignHuntsmanKey(keyId: selectedMeta.id, action: act)
                    } label: {
                        VStack(spacing: 2) {
                            Text(preset.title)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(isCurrent ? Color.black : .white)
                            Text(preset.badge)
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(isCurrent ? Color.black.opacity(0.75) : RazerTheme.cyberCyan)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .razerInteractiveTile(accent: RazerTheme.acidGreen, isSelected: isCurrent, cornerRadius: 8)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Expandable Manual Modifiers + Full HID Key Picker
            if showManualKeyPicker {
                Divider().overlay(Color.white.opacity(0.08))
                HStack(spacing: 6) {
                    Text("修饰键：").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    modifierToggle("⌃ Ctrl", .leftCtrl)
                    modifierToggle("⌥ Option", .leftAlt)
                    modifierToggle("⇧ Shift", .leftShift)
                    modifierToggle("⌘ Command", .leftGUI)
                    Spacer()
                    ForEach(hidCategories, id: \.self) { cat in
                        Button(cat) { keyFilterCategory = cat }
                            .buttonStyle(RazerPillButtonStyle(isActive: keyFilterCategory == cat, accent: RazerTheme.cyberCyan))
                    }
                }

                let filtered = HuntsmanHIDKeyCatalog.allKeys.filter { $0.category == keyFilterCategory }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 12), spacing: 5) {
                    ForEach(filtered) { opt in
                        let active = draftHIDKey == opt.id
                        Button(opt.shortLabel) { draftHIDKey = opt.id }
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(active ? Color.black : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .razerInteractiveTile(accent: RazerTheme.acidGreen, isSelected: active, cornerRadius: 7)
                            .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func modifierToggle(_ label: String, _ flag: HuntsmanModifiers) -> some View {
        let on = draftModifiers.contains(flag)
        return Button(label) {
            if on { draftModifiers.remove(flag) } else { draftModifiers.insert(flag) }
        }
        .buttonStyle(RazerPillButtonStyle(isActive: on, accent: RazerTheme.cyberCyan))
    }

    private var mediaAndSystemEditor: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 4), spacing: 7) {
            ForEach(HuntsmanMediaUsage.allCases) { media in
                let act = HuntsmanKeyAction.mediaKey(usage: media.rawValue)
                Button(media.displayName) {
                    vm.assignHuntsmanKey(keyId: selectedMeta.id, action: act)
                }
                .buttonStyle(RazerPillButtonStyle(isActive: selectedLiveAction == act))
            }
            let sleepAct = HuntsmanKeyAction.systemPower(code: 130)
            Button("系统休眠 (Sleep)") {
                vm.assignHuntsmanKey(keyId: selectedMeta.id, action: sleepAct)
            }
            .buttonStyle(RazerPillButtonStyle(isActive: selectedLiveAction == sleepAct, accent: RazerTheme.warningAmber))
        }
    }

    private var mouseActionEditor: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 5), spacing: 7) {
            ForEach(HuntsmanMouseAction.allCases) { m in
                let act = HuntsmanKeyAction.mouseButton(buttonId: m.rawValue)
                Button(m.displayName) {
                    vm.assignHuntsmanKey(keyId: selectedMeta.id, action: act)
                }
                .buttonStyle(RazerPillButtonStyle(isActive: selectedLiveAction == act, accent: RazerTheme.cyberCyan))
            }
            Button("鼠标左键双击") {
                vm.assignHuntsmanKey(keyId: selectedMeta.id, action: .doubleClick)
            }
            .buttonStyle(RazerPillButtonStyle(isActive: selectedLiveAction == .doubleClick, accent: RazerTheme.cyberCyan))
        }
    }

    private var razerSpecialEditor: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 4), spacing: 7) {
            ForEach(HuntsmanRazerSpecial.allCases) { sp in
                let act = HuntsmanKeyAction.razerSpecial(code: sp.rawValue)
                Button(sp.displayName) {
                    vm.assignHuntsmanKey(keyId: selectedMeta.id, action: act)
                }
                .buttonStyle(RazerPillButtonStyle(isActive: selectedLiveAction == act))
            }
        }
    }

    private var disableKeyEditor: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("硬件级屏蔽此按键（防误触）")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(.white)
                Text("禁用后该按键在当前层不会向 macOS 发送任何 HID 信号。")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("写入禁用 (OFF)") {
                vm.assignHuntsmanKey(keyId: selectedMeta.id, action: .disabled)
            }
            .buttonStyle(RazerPillButtonStyle(isActive: selectedLiveAction == .disabled, accent: RazerTheme.dangerRed))
        }
        .padding(10)
        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10))
    }

    private var analogOpticalEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                // Target scope toggle: Single Key vs Whole Keyboard (keyId 255)
                Button("仅当前键 (\(selectedMeta.label))") { analogApplyToAll = false }
                    .buttonStyle(RazerPillButtonStyle(isActive: !analogApplyToAll, accent: RazerTheme.cyberCyan))
                Button("全键盘同步生效") { analogApplyToAll = true }
                    .buttonStyle(RazerPillButtonStyle(isActive: analogApplyToAll, accent: RazerTheme.acidGreen))

                Divider().frame(height: 16).overlay(Color.white.opacity(0.12))

                // Quick Optical Presets
                Button("1.2mm 电竞 + RT") {
                    draftActuationMm = 1.2
                    draftRTEnabled = true
                    draftRTUpMm = 0.2
                    draftRTDownMm = 0.2
                }
                .buttonStyle(RazerPillButtonStyle(isActive: false))

                Button("2.0mm 办公防误触") {
                    draftActuationMm = 2.0
                    draftRTEnabled = false
                }
                .buttonStyle(RazerPillButtonStyle(isActive: false))

                Spacer()

                Button(analogApplyToAll ? "写入全键盘光轴" : "写入此键光轴") {
                    vm.saveHuntsmanAnalogTuning(
                        HuntsmanAnalogKeyTuning(
                            keyId: selectedMeta.id,
                            actuationMm: draftActuationMm,
                            rapidTriggerEnabled: draftRTEnabled,
                            rapidTriggerUpMm: draftRTUpMm,
                            rapidTriggerDownMm: draftRTDownMm
                        ),
                        applyToAll: analogApplyToAll
                    )
                }
                .buttonStyle(RazerPillButtonStyle(isActive: true, accent: RazerTheme.acidGreen))
            }

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("触发行程 (Actuation Point)")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%.1f mm", draftActuationMm))
                            .font(.system(size: 12.5, weight: .black, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                    }
                    Slider(value: $draftActuationMm, in: 0.1...4.0, step: 0.1)
                        .tint(RazerTheme.acidGreen)
                }
                .padding(10)
                .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("Rapid Trigger 快速触发")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Toggle("", isOn: $draftRTEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .tint(RazerTheme.cyberCyan)
                    }
                    HStack(spacing: 8) {
                        Text("灵敏度").font(.system(size: 10.5)).foregroundStyle(.secondary)
                        Slider(value: $draftRTUpMm, in: 0.1...1.0, step: 0.1)
                            .tint(RazerTheme.cyberCyan)
                            .disabled(!draftRTEnabled)
                            .onChange(of: draftRTUpMm) { _, v in draftRTDownMm = v }
                        Text(String(format: "%.1fmm", draftRTUpMm))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(draftRTEnabled ? RazerTheme.cyberCyan : .secondary)
                            .frame(width: 40, alignment: .trailing)
                    }
                }
                .padding(10)
                .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    // MARK: - Local Shortcut Recorder Lifecycle

    private func startShortcutRecording() {
        stopShortcutRecording()
        isRecordingShortcut = true
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let mods = MacKeyCodeToHID.modifiers(from: event.modifierFlags)
            // Plain Escape cancels recording
            if event.keyCode == 0x35 && mods.isEmpty {
                stopShortcutRecording()
                return nil
            }
            if let hid = MacKeyCodeToHID.map[event.keyCode] {
                draftModifiers = mods
                draftHIDKey = hid
                stopShortcutRecording()
                return nil
            }
            return event
        }
    }

    private func stopShortcutRecording() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
        isRecordingShortcut = false
    }

    private func syncDraftsFromSelection() {
        switch selectedLiveAction {
        case .keyCode(let mods, let hidKey):
            if activeCategory != .analog { activeCategory = .keyboard }
            draftModifiers = mods
            if hidKey != 0 { draftHIDKey = hidKey }
        case .mediaKey, .systemPower:
            activeCategory = .media
        case .mouseButton, .doubleClick:
            activeCategory = .mouse
        case .razerSpecial:
            activeCategory = .razer
        case .disabled:
            activeCategory = .disable
        case .raw:
            break
        }
        if !selectedMeta.isAnalogOptical && activeCategory == .analog {
            activeCategory = .keyboard
        }
        if let tuning = vm.huntsmanSelectedAnalogTuning, tuning.keyId == vm.huntsmanSelectedKeyId {
            draftActuationMm = tuning.actuationMm
            draftRTEnabled = tuning.rapidTriggerEnabled
            draftRTUpMm = tuning.rapidTriggerUpMm
            draftRTDownMm = tuning.rapidTriggerDownMm
        }
    }
}

// MARK: - Hover-Aware Keycap Component

private struct TKLKeycapButton: View {
    let key: HuntsmanPhysicalKey
    let unitWidth: CGFloat
    let gap: CGFloat
    let isSelected: Bool
    let liveAction: HuntsmanKeyAction?
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        let width = CGFloat(key.widthUnits) * unitWidth + CGFloat(max(0, key.widthUnits - 1)) * gap
        let isModified = liveAction != nil && liveAction != key.defaultAction

        Button(action: action) {
            VStack(spacing: 1) {
                Text(key.label)
                    .font(.system(size: key.label.count > 3 ? 8.2 : 9.8, weight: .bold, design: .rounded))
                    .foregroundStyle(isSelected ? Color.black : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                if let liveAction, isModified {
                    Text(liveAction.shortBadge)
                        .font(.system(size: 7.2, weight: .black, design: .monospaced))
                        .foregroundStyle(isSelected ? Color.black.opacity(0.8) : RazerTheme.warningAmber)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
            }
            .frame(width: width, height: 32)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(
                        isSelected
                            ? RazerTheme.acidGreen
                            : (isHovering
                                ? Color.white.opacity(0.14)
                                : (isModified ? RazerTheme.warningAmber.opacity(0.14) : RazerTheme.bgCardElevated))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(
                                isSelected
                                    ? RazerTheme.acidGreen
                                    : (isHovering
                                        ? RazerTheme.acidGreen.opacity(0.6)
                                        : (isModified ? RazerTheme.warningAmber.opacity(0.65) : Color.white.opacity(0.10))),
                                lineWidth: isSelected ? 1.4 : 0.9
                            )
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .animation(.easeOut(duration: 0.12), value: isSelected)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }
}
