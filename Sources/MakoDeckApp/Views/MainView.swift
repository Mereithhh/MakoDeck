import SwiftUI
import MakoCore

struct MainView: View {
    @ObservedObject var vm: MakoViewModel

    var body: some View {
        ZStack {
            RazerTheme.bgVoid.ignoresSafeArea()

            HStack(spacing: 0) {
                sidebar
                Divider().overlay(Color.white.opacity(0.06))
                contentArea
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let banner = vm.statusBanner {
                toastView(text: banner, isError: false)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let err = vm.lastError {
                toastView(text: err, isError: true)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: vm.statusBanner)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: vm.lastError)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Brand Header
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(RazerTheme.acidGreen.opacity(0.14))
                            .frame(width: 36, height: 36)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(RazerTheme.acidGreen.opacity(0.55), lineWidth: 1.2)
                            )
                        Image(systemName: "bolt.shield.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(RazerTheme.acidGreen)
                            .shadow(color: RazerTheme.acidGreen.opacity(0.7), radius: 6)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("MAKODECK")
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .tracking(1.4)
                        Text("OPEN RAZER HUB · NO LOGIN")
                            .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                            .foregroundStyle(RazerTheme.acidGreen)
                    }
                }
                Rectangle()
                    .fill(RazerTheme.chromaGradient)
                    .frame(height: 2)
                    .clipShape(Capsule())
                    .padding(.top, 3)
            }
            .padding(.top, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 12) {
                    // Section 0: Unified Chroma Sync
                    VStack(alignment: .leading, spacing: 3) {
                        sidebarGroupLabel("全桌面联动", online: vm.connectedRGBCount > 0)
                        navButton(
                            .chromaSync,
                            trailingBadge: "\(vm.connectedRGBCount) RGB",
                            trailingColor: RazerTheme.acidGreen
                        )
                    }

                    // Section 1: Razer Mako X Speaker
                    VStack(alignment: .leading, spacing: 3) {
                        sidebarGroupLabel("MAKO X · 音箱", online: vm.snapshot.isConnected)
                        ForEach(MakoNavTab.makoSpeakerTabs) { tab in
                            navButton(tab)
                        }
                    }

                    // Section 2: Peripherals (Keyboard, Mouse, Mic)
                    VStack(alignment: .leading, spacing: 3) {
                        sidebarGroupLabel("雷蛇外设", online: vm.huntsman.isConnected || vm.basilisk.isConnected || vm.seiren.isConnected)
                        navButton(
                            .huntsmanKeyboard,
                            trailingBadge: vm.huntsman.isConnected ? "\(vm.huntsman.pollingRateHz >= 1000 ? "\(vm.huntsman.pollingRateHz / 1000)K" : "\(vm.huntsman.pollingRateHz)")" : nil,
                            trailingColor: RazerTheme.cyberCyan
                        )
                        navButton(
                            .basiliskMouse,
                            trailingBadge: vm.basilisk.isConnected ? "\(vm.basilisk.batteryPercent)%" : nil,
                            trailingColor: vm.basilisk.batteryPercent > 25 ? RazerTheme.acidGreen : RazerTheme.dangerRed
                        )
                        navButton(
                            .seirenMic,
                            trailingBadge: vm.seiren.isConnected ? (vm.seiren.isHardwareMuted ? "MUTED" : "LIVE") : nil,
                            trailingColor: vm.seiren.isHardwareMuted ? RazerTheme.dangerRed : RazerTheme.acidGreen
                        )
                    }

                    // Section 3: Extensible Hub & Inspector
                    VStack(alignment: .leading, spacing: 3) {
                        sidebarGroupLabel("扩展与调试", online: !vm.discoveredDevices.isEmpty)
                        navButton(
                            .deviceHub,
                            trailingBadge: vm.discoveredDevices.isEmpty ? nil : "\(vm.discoveredDevices.count)",
                            trailingColor: RazerTheme.cyberCyan
                        )
                        navButton(.inspector)
                    }
                }
            }

            // Live Telemetry Footer Card
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(currentDeviceOnline ? RazerTheme.acidGreen : RazerTheme.dangerRed)
                        .frame(width: 7, height: 7)
                    Text(currentDeviceTitle)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(currentDeviceOnline ? .white : .secondary)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        Task { await vm.refreshAll() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(RazerTheme.acidGreen)
                    }
                    .buttonStyle(.plain)
                    .help("刷新全部雷蛇设备")
                }

                Divider().overlay(Color.white.opacity(0.08))

                telemetryRow("VID:PID", currentDeviceVidPid)
                telemetryRow("固件版本", currentDeviceFW)
                telemetryRow("序列号", currentDeviceSN)
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(RazerTheme.bgCard)
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(RazerTheme.borderSubtle, lineWidth: 1))
            )
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 14)
        .frame(width: 242)
        .background(RazerTheme.bgSidebar)
    }

    private var currentDeviceOnline: Bool {
        switch vm.selectedTab {
        case .seirenMic: return vm.seiren.isConnected
        case .basiliskMouse: return vm.basilisk.isConnected
        case .huntsmanKeyboard: return vm.huntsman.isConnected
        default: return vm.snapshot.isConnected
        }
    }

    private var currentDeviceTitle: String {
        switch vm.selectedTab {
        case .seirenMic: return "Seiren V3 Mini"
        case .basiliskMouse: return "Basilisk V3 Pro 35K"
        case .huntsmanKeyboard: return "Huntsman V3 Pro 8K"
        default: return "Razer Mako X"
        }
    }

    private var currentDeviceVidPid: String {
        switch vm.selectedTab {
        case .seirenMic: return "1532:056A"
        case .basiliskMouse: return String(format: "1532:%04X", vm.basilisk.activeProductID)
        case .huntsmanKeyboard: return "1532:02D0"
        default: return "1532:05AD"
        }
    }

    private var currentDeviceFW: String {
        switch vm.selectedTab {
        case .seirenMic: return vm.seiren.firmwareVersion
        case .basiliskMouse: return vm.basilisk.firmwareVersion
        case .huntsmanKeyboard: return vm.huntsman.firmwareVersion
        default: return vm.snapshot.firmwareVersion
        }
    }

    private var currentDeviceSN: String {
        switch vm.selectedTab {
        case .seirenMic: return vm.seiren.serialNumber
        case .basiliskMouse: return vm.basilisk.serialNumber
        case .huntsmanKeyboard: return vm.huntsman.serialNumber
        default: return vm.snapshot.serialNumber
        }
    }

    private func sidebarGroupLabel(_ title: String, online: Bool) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(online ? RazerTheme.acidGreen : Color.white.opacity(0.22))
                .frame(width: 5, height: 5)
            Text(title)
                .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                .foregroundStyle(.white.opacity(0.45))
                .tracking(0.6)
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 1)
    }

    private func navButton(_ tab: MakoNavTab, trailingBadge: String? = nil, trailingColor: Color = RazerTheme.acidGreen) -> some View {
        SidebarNavRow(
            tab: tab,
            isSelected: vm.selectedTab == tab,
            trailingBadge: trailingBadge,
            trailingColor: trailingColor
        ) {
            vm.selectedTab = tab
        }
    }

    private func telemetryRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 9.5)).foregroundStyle(.secondary)
            Spacer()
            Text(v).font(.system(size: 9.5, weight: .semibold, design: .monospaced)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
        }
    }

    private var contentArea: some View {
        ScrollView {
            VStack(spacing: 16) {
                if MakoNavTab.makoSpeakerTabs.contains(vm.selectedTab) {
                    MakoSpeakerStageView(
                        previewZones: vm.previewZones,
                        brightness: Double(vm.snapshot.chroma.brightness) / 255.0,
                        isConnected: vm.snapshot.isConnected,
                        audioSource: vm.snapshot.audioSource,
                        autoSleepEnabled: vm.snapshot.autoSleepEnabled,
                        powerStatus: vm.snapshot.powerStatus
                    )
                }

                switch vm.selectedTab {
                case .chromaSync:
                    ChromaSyncView(vm: vm)
                case .dashboard:
                    DashboardView(vm: vm)
                case .chroma:
                    ChromaView(vm: vm)
                case .equalizer:
                    EqualizerView(vm: vm)
                case .power:
                    PowerView(vm: vm)
                case .seirenMic:
                    SeirenMicView(vm: vm)
                case .basiliskMouse:
                    BasiliskMouseView(vm: vm)
                case .huntsmanKeyboard:
                    HuntsmanKeyboardView(vm: vm)
                case .deviceHub:
                    DeviceHubView(vm: vm)
                case .inspector:
                    InspectorView(vm: vm)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 26)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func toastView(text: String, isError: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .foregroundStyle(isError ? RazerTheme.dangerRed : RazerTheme.acidGreen)
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(RazerTheme.bgCardElevated)
                .overlay(Capsule().strokeBorder(isError ? RazerTheme.dangerRed.opacity(0.6) : RazerTheme.acidGreen.opacity(0.55), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 12, y: 4)
        )
        .padding(18)
    }
}

private struct SidebarNavRow: View {
    let tab: MakoNavTab
    let isSelected: Bool
    let trailingBadge: String?
    let trailingColor: Color
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: tab.icon)
                    .font(.system(size: 12.5, weight: .semibold))
                    .frame(width: 18)
                Text(tab.rawValue)
                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let badge = trailingBadge {
                    Text(badge)
                        .font(.system(size: 8.5, weight: .black, design: .monospaced))
                        .foregroundStyle(trailingColor)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(trailingColor.opacity(0.14), in: Capsule())
                }
                if isSelected {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(RazerTheme.acidGreen)
                        .frame(width: 3, height: 14)
                        .shadow(color: RazerTheme.acidGreen, radius: 4)
                }
            }
            .foregroundStyle(
                isSelected
                    ? RazerTheme.acidGreen
                    : (isHovering ? Color.white : Color.white.opacity(0.74))
            )
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        isSelected
                            ? RazerTheme.acidGreen.opacity(isHovering ? 0.17 : 0.12)
                            : (isHovering ? Color.white.opacity(0.07) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(
                                isSelected
                                    ? RazerTheme.acidGreen.opacity(isHovering ? 0.45 : 0.25)
                                    : (isHovering ? RazerTheme.acidGreen.opacity(0.28) : Color.clear),
                                lineWidth: 1
                            )
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .animation(.easeOut(duration: 0.14), value: isHovering)
            .animation(.easeOut(duration: 0.14), value: isSelected)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
            if hovering {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
    }
}
