import SwiftUI
import MakoCore

struct DeviceHubView: View {
    @ObservedObject var vm: MakoViewModel

    var body: some View {
        VStack(spacing: 16) {
            RazerCard(accentGlow: true) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        RazerSectionHeader(
                            "本机已发现的雷蛇 USB 设备 (VID 0x1532)",
                            subtitle: "免登录、零 Electron 臃肿进程、自动热插拔发现；4 款主力设备均已内置原生驱动",
                            icon: "puzzlepiece.extension.fill"
                        )
                        Button("重新扫描 USB") {
                            Task { await vm.refreshAll() }
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: false))
                    }

                    if vm.discoveredDevices.isEmpty {
                        Text("当前未检测到通过 USB 连接的雷蛇设备。")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 16)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(vm.discoveredDevices) { dev in
                                deviceRow(dev)
                            }
                        }
                    }
                }
            }

            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader(
                        "可插拔驱动插件架构 (RazerDeviceDriver)",
                        subtitle: "社区扩展任意新雷蛇设备（键盘 / 鼠标 / 耳机 / 麦克风 / 音箱）只需 2 步",
                        icon: "hammer.fill"
                    )

                    HStack(alignment: .top, spacing: 12) {
                        stepCard(
                            step: "01",
                            title: "新增驱动模块",
                            desc: "在 Sources/MakoCore/Drivers/ 下新建驱动并遵循 RazerDeviceDriver，复用 MakoProtocol (64B) 或 RazerProtocol25 (90B)。"
                        )
                        stepCard(
                            step: "02",
                            title: "注册到插件表",
                            desc: "在 RazerDriverRegistry.builtInDrivers 注册描述符，侧边栏、热插拔总线与 Chroma 同步引擎即可接管。"
                        )
                        stepCard(
                            step: "03",
                            title: "免权限真机联调",
                            desc: "通过内置 HID 调试台直接向任意 VID 0x1532 设备发包，无需关闭 SIP 或输入监控权限。"
                        )
                    }
                }
            }
        }
    }

    private func deviceRow(_ dev: DiscoveredRazerDevice) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill((dev.isSupported ? RazerTheme.acidGreen : RazerTheme.cyberCyan).opacity(0.14))
                    .frame(width: 40, height: 40)
                Image(systemName: dev.category.symbolName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(dev.isSupported ? RazerTheme.acidGreen : RazerTheme.cyberCyan)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(dev.displayName)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                    Text(dev.isSupported ? "已内置完整驱动" : "已发现 · 可扩展插件")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(dev.isSupported ? Color.black : RazerTheme.cyberCyan)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(dev.isSupported ? RazerTheme.acidGreen : RazerTheme.cyberCyan.opacity(0.15), in: Capsule())
                }
                Text(String(format: "VID:PID %@ · 类别: %@ · UsagePage 0x%04X · MaxFeature %dB",
                            dev.vidPidHex, dev.category.displayName, dev.usagePage, dev.maxFeatureReportSize))
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if dev.productID == MakoProtocol.productID {
                Button("打开音箱") { vm.selectedTab = .dashboard }
                    .buttonStyle(RazerPillButtonStyle(isActive: true))
            } else if dev.productID == SeirenV3MiniDriver.productID {
                Button("打开麦克风") { vm.selectedTab = .seirenMic }
                    .buttonStyle(RazerPillButtonStyle(isActive: true))
            } else if dev.productID == BasiliskV3ProDriver.wiredPID || dev.productID == BasiliskV3ProDriver.donglePID {
                Button("打开鼠标") { vm.selectedTab = .basiliskMouse }
                    .buttonStyle(RazerPillButtonStyle(isActive: true))
            } else if dev.productID == HuntsmanV3ProDriver.productID {
                Button("打开键盘") { vm.selectedTab = .huntsmanKeyboard }
                    .buttonStyle(RazerPillButtonStyle(isActive: true))
            } else {
                Button("HID 调试探测") { vm.openInspectorForDevice(dev) }
                    .buttonStyle(RazerPillButtonStyle(isActive: false, accent: RazerTheme.cyberCyan))
            }
        }
        .padding(12)
        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(dev.isSupported ? RazerTheme.acidGreen.opacity(0.32) : Color.white.opacity(0.08), lineWidth: 1))
    }

    private func stepCard(step: String, title: String, desc: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("STEP \(step)")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundStyle(RazerTheme.acidGreen)
            Text(title)
                .font(.system(size: 12.5, weight: .bold))
                .foregroundStyle(.white)
            Text(desc)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
