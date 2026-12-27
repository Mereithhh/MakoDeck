import SwiftUI
import MakoCore

struct MainView: View {
    var vm: MakoViewModel

    var body: some View {
        ZStack {
            UI.ColorToken.background.ignoresSafeArea()

            HStack(spacing: 0) {
                sidebar
                ShadcnSeparator(vertical: true)
                contentArea
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let banner = vm.statusBanner {
                ShadcnToast(text: banner, isError: false)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let err = vm.lastError {
                ShadcnToast(text: err, isError: true)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.18), value: vm.statusBanner)
        .animation(.easeOut(duration: 0.18), value: vm.lastError)
        .onAppear { vm.isMainWindowVisible = true }
        .onDisappear { vm.isMainWindowVisible = false }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didMiniaturizeNotification)) { _ in
            vm.isMainWindowVisible = false
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didDeminiaturizeNotification)) { _ in
            vm.isMainWindowVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didHideNotification)) { _ in
            vm.isMainWindowVisible = false
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didUnhideNotification)) { _ in
            vm.isMainWindowVisible = true
        }
    }

    // MARK: - shadcn/ui Dashboard Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            // Minimal Brand Mark (Traffic-light safe padding)
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                        .fill(UI.ColorToken.primary)
                        .frame(width: 28, height: 28)
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(UI.ColorToken.primaryForeground)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("MakoDeck")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(UI.ColorToken.foreground)
                    Text("Razer Hub · macOS")
                        .font(.system(size: 10.5))
                        .foregroundStyle(UI.ColorToken.subtleForeground)
                }
                Spacer()
            }
            .padding(.horizontal, 6)
            .padding(.top, 28)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: UI.Space.lg) {
                    ShadcnSidebarSection(title: "灯光同步") {
                        ShadcnSidebarItem(
                            title: MakoNavTab.chromaSync.rawValue,
                            icon: MakoNavTab.chromaSync.icon,
                            isSelected: vm.selectedTab == .chromaSync,
                            badgeText: "\(vm.connectedRGBCount)/4",
                            badgeAccent: UI.ColorToken.primary
                        ) {
                            vm.selectedTab = .chromaSync
                        }
                    }

                    ShadcnSidebarSection(title: "硬件设备") {
                        ShadcnSidebarItem(
                            title: MakoNavTab.makoSpeaker.rawValue,
                            icon: MakoNavTab.makoSpeaker.icon,
                            isSelected: vm.selectedTab == .makoSpeaker,
                            badgeText: vm.snapshot.isConnected ? vm.snapshot.audioSource.shortName : nil,
                            badgeAccent: vm.snapshot.autoSleepEnabled ? UI.ColorToken.warning : UI.ColorToken.mutedForeground,
                            isOnlineDot: vm.snapshot.isConnected
                        ) {
                            vm.selectedTab = .makoSpeaker
                        }

                        ShadcnSidebarItem(
                            title: MakoNavTab.huntsmanKeyboard.rawValue,
                            icon: MakoNavTab.huntsmanKeyboard.icon,
                            isSelected: vm.selectedTab == .huntsmanKeyboard,
                            badgeText: vm.huntsman.isConnected ? (vm.huntsman.pollingRateHz >= 1000 ? "\(vm.huntsman.pollingRateHz / 1000)K" : "\(vm.huntsman.pollingRateHz)") : nil,
                            badgeAccent: vm.huntsman.pollingRateHz == 8000 ? UI.ColorToken.primary : UI.ColorToken.mutedForeground,
                            isOnlineDot: vm.huntsman.isConnected
                        ) {
                            vm.selectedTab = .huntsmanKeyboard
                        }

                        ShadcnSidebarItem(
                            title: MakoNavTab.basiliskMouse.rawValue,
                            icon: MakoNavTab.basiliskMouse.icon,
                            isSelected: vm.selectedTab == .basiliskMouse,
                            badgeText: vm.basilisk.isConnected ? "\(vm.basilisk.batteryPercent)%" : nil,
                            badgeAccent: vm.basilisk.batteryPercent > 25 ? UI.ColorToken.mutedForeground : UI.ColorToken.destructive,
                            isOnlineDot: vm.basilisk.isConnected
                        ) {
                            vm.selectedTab = .basiliskMouse
                        }

                        ShadcnSidebarItem(
                            title: MakoNavTab.fireflyMouseMat.rawValue,
                            icon: MakoNavTab.fireflyMouseMat.icon,
                            isSelected: vm.selectedTab == .fireflyMouseMat,
                            badgeText: vm.firefly.isConnected ? (vm.firefly.brightness > 0 && (vm.firefly.isCustomFrameActive || vm.firefly.chromaEffect != .off) ? "\(vm.firefly.brightnessPercent)%" : "OFF") : nil,
                            badgeAccent: UI.ColorToken.mutedForeground,
                            isOnlineDot: vm.firefly.isConnected
                        ) {
                            vm.selectedTab = .fireflyMouseMat
                        }

                        ShadcnSidebarItem(
                            title: MakoNavTab.seirenMic.rawValue,
                            icon: MakoNavTab.seirenMic.icon,
                            isSelected: vm.selectedTab == .seirenMic,
                            badgeText: vm.seiren.isConnected ? (vm.seiren.isHardwareMuted ? "静音" : "收音") : nil,
                            badgeAccent: vm.seiren.isHardwareMuted ? UI.ColorToken.destructive : UI.ColorToken.primary,
                            isOnlineDot: vm.seiren.isConnected
                        ) {
                            vm.selectedTab = .seirenMic
                        }
                    }

                    ShadcnSidebarSection(title: "系统与开发") {
                        ShadcnSidebarItem(
                            title: MakoNavTab.deviceHub.rawValue,
                            icon: MakoNavTab.deviceHub.icon,
                            isSelected: vm.selectedTab == .deviceHub,
                            badgeText: vm.availableFirmwareUpdateCount > 0
                                ? "\(vm.availableFirmwareUpdateCount) 更新"
                                : (vm.discoveredDevices.isEmpty ? nil : "\(vm.discoveredDevices.count)"),
                            badgeAccent: vm.availableFirmwareUpdateCount > 0 ? UI.ColorToken.warning : UI.ColorToken.mutedForeground
                        ) {
                            vm.selectedTab = .deviceHub
                        }

                        ShadcnSidebarItem(
                            title: MakoNavTab.inspector.rawValue,
                            icon: MakoNavTab.inspector.icon,
                            isSelected: vm.selectedTab == .inspector
                        ) {
                            vm.selectedTab = .inspector
                        }
                    }
                }
            }

            // Clean Context-Aware Sidebar Footer
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(currentFooterOnline ? UI.ColorToken.primary : UI.ColorToken.destructive)
                        .frame(width: 6, height: 6)
                    Text(currentFooterTitle)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(UI.ColorToken.foreground)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        Task { await vm.refreshAll() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(UI.ColorToken.mutedForeground)
                            .frame(width: 22, height: 22)
                            .background(UI.ColorToken.secondary.opacity(0.6), in: RoundedRectangle(cornerRadius: UI.Radius.xs))
                            .pointerCursor()
                    }
                    .buttonStyle(.plain)
                    .help("刷新全部雷蛇设备")
                }

                ShadcnSeparator()

                if isDeviceDetailTab {
                    footerRow("VID:PID", currentDeviceVidPid)
                    footerRow("固件", currentDeviceFW)
                    footerRow("序列号", currentDeviceSN)
                } else {
                    footerRow("在线外设", "\(vm.discoveredDevices.count) 台")
                    footerRow("RGB 联动", "\(vm.connectedRGBCount)/4 台")
                    footerRow("桌面流向", vm.deskLayout.waveDirection.shortName)
                }
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: UI.Radius.lg - 2, style: .continuous)
                    .fill(UI.ColorToken.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: UI.Radius.lg - 2, style: .continuous)
                    .strokeBorder(UI.ColorToken.border, lineWidth: 1)
            )
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 12)
        .frame(width: 228)
        .background(UI.ColorToken.sidebar)
    }

    private func footerRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 10.5))
                .foregroundStyle(UI.ColorToken.subtleForeground)
            Spacer()
            Text(v)
                .font(UI.FontToken.monoSmall)
                .foregroundStyle(UI.ColorToken.mutedForeground)
                .lineLimit(1)
        }
    }

    private var isDeviceDetailTab: Bool {
        switch vm.selectedTab {
        case .makoSpeaker, .huntsmanKeyboard, .basiliskMouse, .fireflyMouseMat, .seirenMic:
            return true
        case .chromaSync, .deviceHub, .inspector:
            return false
        }
    }

    private var currentFooterOnline: Bool {
        switch vm.selectedTab {
        case .seirenMic: return vm.seiren.isConnected
        case .basiliskMouse: return vm.basilisk.isConnected
        case .huntsmanKeyboard: return vm.huntsman.isConnected
        case .fireflyMouseMat: return vm.firefly.isConnected
        case .makoSpeaker: return vm.snapshot.isConnected
        default: return !vm.discoveredDevices.isEmpty
        }
    }

    private var currentFooterTitle: String {
        switch vm.selectedTab {
        case .seirenMic: return "Seiren V3 Mini"
        case .basiliskMouse: return "Basilisk V3 Pro"
        case .huntsmanKeyboard: return "Huntsman V3 Pro"
        case .fireflyMouseMat: return "Firefly V2 Pro"
        case .makoSpeaker: return "Mako X"
        default: return "桌面硬件概览"
        }
    }

    private var currentDeviceVidPid: String {
        switch vm.selectedTab {
        case .seirenMic: return "1532:056A"
        case .basiliskMouse: return String(format: "1532:%04X", vm.basilisk.activeProductID)
        case .huntsmanKeyboard: return "1532:02D0"
        case .fireflyMouseMat: return "1532:0C08"
        default: return "1532:05AD"
        }
    }

    private var currentDeviceFW: String {
        switch vm.selectedTab {
        case .seirenMic: return vm.seiren.firmwareVersion
        case .basiliskMouse: return vm.basilisk.firmwareVersion
        case .huntsmanKeyboard: return vm.huntsman.firmwareVersion
        case .fireflyMouseMat: return vm.firefly.firmwareVersion
        default: return vm.snapshot.firmwareVersion
        }
    }

    private var currentDeviceSN: String {
        switch vm.selectedTab {
        case .seirenMic: return vm.seiren.serialNumber
        case .basiliskMouse: return vm.basilisk.serialNumber
        case .huntsmanKeyboard: return vm.huntsman.serialNumber
        case .fireflyMouseMat: return vm.firefly.serialNumber
        default: return vm.snapshot.serialNumber
        }
    }

    // MARK: - Main Content Canvas

    private var contentArea: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UI.Space.lg) {
                switch vm.selectedTab {
                case .chromaSync:
                    ChromaSyncView(vm: vm)
                case .makoSpeaker:
                    MakoSpeakerView(vm: vm)
                case .seirenMic:
                    SeirenMicView(vm: vm)
                case .basiliskMouse:
                    BasiliskMouseView(vm: vm)
                case .huntsmanKeyboard:
                    HuntsmanKeyboardView(vm: vm)
                case .fireflyMouseMat:
                    FireflyMouseMatView(vm: vm)
                case .deviceHub:
                    DeviceHubView(vm: vm)
                case .inspector:
                    InspectorView(vm: vm)
                }
            }
            .padding(.horizontal, UI.Space.xxl)
            .padding(.top, UI.Space.xxl)
            .padding(.bottom, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
