import SwiftUI
import MakoCore

struct DeviceHubView: View {
    var vm: MakoViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            ShadcnPageHeader(
                title: "设备与固件中心",
                subtitle: "自动发现全部雷蛇外设 · 直连雷蛇官方云端清单校验固件版本",
                stats: headerStats
            ) {
                HStack(spacing: UI.Space.sm) {
                    Button(vm.isCheckingFirmware ? "检测中…" : "检查固件更新") {
                        Task { await vm.checkFirmwareUpdates(silent: false) }
                    }
                    .buttonStyle(ShadcnButtonStyle(variant: .outline, size: .md))
                    .disabled(vm.isCheckingFirmware)

                    Button("重新扫描 USB") {
                        Task { await vm.refreshAll() }
                    }
                    .buttonStyle(ShadcnButtonStyle(variant: .outline, size: .md))
                }
            }

            // Live Cloud Firmware Update Center Card
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "固件更新中心",
                        description: "实时比对 apps.razer.com 官方清单与 fwsdk.razersynapse.com macOS 通道 · 只读检测，绝不盲刷"
                    ) {
                        if let checkedAt = vm.lastFirmwareCheckAt {
                            Text("上次检测 \(Self.timeFormatter.string(from: checkedAt))")
                                .font(UI.FontToken.monoSmall)
                                .foregroundStyle(UI.ColorToken.subtleForeground)
                        }
                    }

                    if vm.orderedFirmwareStatuses.isEmpty {
                        HStack(spacing: UI.Space.sm) {
                            if vm.isCheckingFirmware {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(UI.ColorToken.mutedForeground)
                            }
                            Text(vm.isCheckingFirmware ? "正在向雷蛇官方服务器查询 5 台设备的最新固件…" : "正在读取本机设备固件版本，或点击右上角「检查固件更新」立即查询")
                                .font(UI.FontToken.caption)
                                .foregroundStyle(UI.ColorToken.mutedForeground)
                        }
                        .padding(.vertical, 12)
                    } else {
                        VStack(spacing: UI.Space.sm) {
                            ForEach(vm.orderedFirmwareStatuses) { status in
                                firmwareRow(status)
                            }
                        }
                    }

                    ShadcnAlert(
                        title: "macOS 与虚拟机刷写实测说明",
                        message: "雷蛇尚未开放这 5 台设备的 macOS FWSDK 通道。纯用户态 HID 更新器（如 Huntsman 键盘）已验证可直接在本机 VMware Fusion + Win11 ARM64 USB 直通升级；依赖 x64 内核驱动的更新器（如 Seiren V3 Mini 的 C-Media CMVC64.sys）需在 x86/x64 Windows 环境下升级。",
                        icon: "shield.lefthalf.filled",
                        tone: .info
                    )
                }
            }

            // Discovered Devices List Card
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "已连接的雷蛇外设",
                        description: "Vendor ID 0x1532 · 支持热插拔自动识别"
                    )

                    if vm.discoveredDevices.isEmpty {
                        Text("当前未检测到通过 USB 连接的雷蛇设备。")
                            .font(UI.FontToken.body)
                            .foregroundStyle(UI.ColorToken.mutedForeground)
                            .padding(.vertical, 20)
                    } else {
                        VStack(spacing: UI.Space.sm) {
                            ForEach(vm.discoveredDevices) { dev in
                                deviceRow(dev)
                            }
                        }
                    }
                }
            }

            // Extensible Plugin Architecture Card
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "可插拔驱动架构 (RazerDeviceDriver)",
                        description: "接入任意新雷蛇硬件仅需三步"
                    )

                    HStack(alignment: .top, spacing: UI.Space.md) {
                        stepCard("01", title: "新增驱动模块", desc: "在 Sources/MakoCore/Drivers/ 下实现 RazerDeviceDriver，复用 64B 或 90B 传输层。")
                        stepCard("02", title: "注册到插件表", desc: "在 RazerDriverRegistry.builtInDrivers 注册描述符，侧边栏与 Chroma 同步自动接管。")
                        stepCard("03", title: "免权限真机联调", desc: "在内置 HID 调试台直接发包验证协议，无需关闭 SIP 或额外系统权限。")
                    }
                }
            }
        }
    }

    private var headerStats: [ShadcnHeaderStat] {
        var items: [ShadcnHeaderStat] = [
            ShadcnHeaderStat("\(vm.discoveredDevices.count) 台在线", variant: .primary)
        ]
        if vm.availableFirmwareUpdateCount > 0 {
            items.append(ShadcnHeaderStat("\(vm.availableFirmwareUpdateCount) 台可升级固件", variant: .warning))
        } else if vm.lastFirmwareCheckAt != nil {
            items.append(ShadcnHeaderStat("固件状态已同步", variant: .neutral))
        } else {
            items.append(ShadcnHeaderStat("5 款内置驱动", variant: .neutral))
        }
        return items
    }

    private func firmwareRow(_ status: DeviceFirmwareStatus) -> some View {
        HStack(alignment: .center, spacing: UI.Space.md) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(status.deviceName)
                        .font(UI.FontToken.label)
                        .foregroundStyle(UI.ColorToken.foreground)
                    firmwareBadge(for: status)
                    if status.track != .nonePublished {
                        ShadcnBadge(status.track.label, variant: status.track == .macOSSDK ? .primary : .neutral)
                    }
                }

                HStack(spacing: 8) {
                    let liveVersion = liveCurrentVersion(for: status)
                    Text("当前 \(liveVersion)")
                        .font(UI.FontToken.monoSmall)
                        .foregroundStyle(UI.ColorToken.foreground)
                    if let latest = status.latestVersion {
                        Text("→ 官方最新 \(latest)")
                            .font(UI.FontToken.monoSmall)
                            .foregroundStyle(status.state.hasActionableUpdate ? UI.ColorToken.warning : UI.ColorToken.mutedForeground)
                    }
                    if let size = status.formattedSize {
                        Text("· \(size)")
                            .font(UI.FontToken.monoSmall)
                            .foregroundStyle(UI.ColorToken.subtleForeground)
                    }
                    if let date = status.formattedReleaseDate {
                        Text("· \(date)")
                            .font(UI.FontToken.monoSmall)
                            .foregroundStyle(UI.ColorToken.subtleForeground)
                    }
                }

                Text(rowDetailNote(for: status))
                    .font(UI.FontToken.caption)
                    .foregroundStyle(UI.ColorToken.mutedForeground)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: UI.Space.sm)

            if status.guideURL != nil {
                Button("官方更新页") {
                    vm.openFirmwareGuide(for: status)
                }
                .buttonStyle(ShadcnButtonStyle(
                    variant: status.state.hasActionableUpdate ? .secondary : .outline,
                    size: .sm
                ))
            }
        }
        .padding(12)
        .background(UI.ColorToken.muted, in: RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: UI.Radius.md)
                .strokeBorder(status.state.hasActionableUpdate ? UI.ColorToken.warning.opacity(0.45) : UI.ColorToken.border, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func firmwareBadge(for status: DeviceFirmwareStatus) -> some View {
        switch status.state {
        case .updateAvailable:
            ShadcnBadge("可更新", icon: "arrow.up.circle.fill", variant: .warning)
        case .upToDate:
            ShadcnBadge("已是最新", icon: "checkmark.circle.fill", variant: .primary)
        case .accessoryRequired:
            ShadcnBadge("需特定配件", variant: .info)
        case .noPublicUpdate:
            ShadcnBadge("无新固件", variant: .neutral)
        case .failed:
            ShadcnBadge("查询失败", variant: .destructive)
        }
    }

    private func rowDetailNote(for status: DeviceFirmwareStatus) -> String {
        switch status.state {
        case .accessoryRequired(let pids):
            let names = pids.map(FirmwareUpdateService.accessoryName(for:)).joined(separator: "、")
            return "该版本仅在连接 \(names) 时适用；\(status.macOSFlashNote)"
        case .failed(let msg):
            return "无法连接雷蛇官方清单（\(msg)）"
        default:
            return status.macOSFlashNote
        }
    }

    private func deviceRow(_ dev: DiscoveredRazerDevice) -> some View {
        HStack(spacing: UI.Space.md) {
            ZStack {
                RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous)
                    .fill(UI.ColorToken.secondary)
                    .frame(width: 36, height: 36)
                Image(systemName: dev.category.symbolName)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(dev.isSupported ? UI.ColorToken.primary : UI.ColorToken.info)
            }

            VStack(alignment: .leading, spacing: 2.5) {
                HStack(spacing: 8) {
                    Text(dev.displayName)
                        .font(UI.FontToken.label)
                        .foregroundStyle(UI.ColorToken.foreground)
                    ShadcnBadge(
                        dev.isSupported ? "内置驱动" : "可扩展",
                        variant: dev.isSupported ? .primary : .info
                    )
                }
                Text(String(format: "%@ · %@ · UsagePage 0x%04X · Feature %dB",
                            dev.vidPidHex, dev.category.displayName, dev.usagePage, dev.maxFeatureReportSize))
                    .font(UI.FontToken.monoSmall)
                    .foregroundStyle(UI.ColorToken.mutedForeground)
            }

            Spacer()

            if dev.productID == MakoProtocol.productID {
                Button("打开音箱") { vm.selectedTab = .makoSpeaker }
                    .buttonStyle(ShadcnButtonStyle(variant: .secondary, size: .sm))
            } else if dev.productID == SeirenV3MiniDriver.productID {
                Button("打开麦克风") { vm.selectedTab = .seirenMic }
                    .buttonStyle(ShadcnButtonStyle(variant: .secondary, size: .sm))
            } else if dev.productID == BasiliskV3ProDriver.wiredPID || dev.productID == BasiliskV3ProDriver.donglePID {
                Button("打开鼠标") { vm.selectedTab = .basiliskMouse }
                    .buttonStyle(ShadcnButtonStyle(variant: .secondary, size: .sm))
            } else if dev.productID == HuntsmanV3ProDriver.productID {
                Button("打开键盘") { vm.selectedTab = .huntsmanKeyboard }
                    .buttonStyle(ShadcnButtonStyle(variant: .secondary, size: .sm))
            } else if dev.productID == FireflyV2ProDriver.productID {
                Button("打开鼠标垫") { vm.selectedTab = .fireflyMouseMat }
                    .buttonStyle(ShadcnButtonStyle(variant: .secondary, size: .sm))
            } else {
                Button("HID 探测") { vm.openInspectorForDevice(dev) }
                    .buttonStyle(ShadcnButtonStyle(variant: .outline, size: .sm))
            }
        }
        .padding(12)
        .background(UI.ColorToken.muted, in: RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: UI.Radius.md).strokeBorder(UI.ColorToken.border, lineWidth: 1))
    }

    private func stepCard(_ num: String, title: String, desc: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("STEP \(num)")
                .font(UI.FontToken.monoSmall)
                .foregroundStyle(UI.ColorToken.primary)
            Text(title)
                .font(UI.FontToken.label)
                .foregroundStyle(UI.ColorToken.foreground)
            Text(desc)
                .font(UI.FontToken.caption)
                .foregroundStyle(UI.ColorToken.mutedForeground)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(UI.ColorToken.muted, in: RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: UI.Radius.md).strokeBorder(UI.ColorToken.border, lineWidth: 1))
    }

    private func liveCurrentVersion(for status: DeviceFirmwareStatus) -> String {
        if status.currentVersion != "—" { return status.currentVersion }
        switch status.manifestPID {
        case HuntsmanV3ProDriver.productID: return vm.huntsman.firmwareVersion
        case SeirenV3MiniDriver.productID: return vm.seiren.firmwareVersion
        case BasiliskV3ProDriver.wiredPID: return vm.basilisk.firmwareVersion
        case MakoProtocol.productID: return vm.snapshot.firmwareVersion
        case FireflyV2ProDriver.productID: return vm.firefly.firmwareVersion
        default: return status.currentVersion
        }
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        f.timeZone = TimeZone(identifier: "Asia/Singapore")
        return f
    }()
}
