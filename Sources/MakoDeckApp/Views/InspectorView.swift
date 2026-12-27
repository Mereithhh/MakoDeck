import SwiftUI
import MakoCore

struct InspectorView: View {
    @ObservedObject var vm: MakoViewModel

    @State private var hexClass = "07"
    @State private var hexCmd = "88"
    @State private var hexSize = "01"
    @State private var hexArgs = "00"

    var body: some View {
        VStack(spacing: 16) {
            // Custom Multi-Device Protocol Packet Sender
            RazerCard {
                VStack(alignment: .leading, spacing: 12) {
                    RazerSectionHeader("多设备 HID 协议报文调试器", subtitle: "选择任意已接入的雷蛇 USB 设备，自动封包 Report ID 0x07 与 XOR 校验和", icon: "terminal.fill")

                    // Target Device Selector
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(vm.discoveredDevices) { dev in
                                Button {
                                    vm.inspectorTargetPID = dev.productID
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: dev.category.symbolName)
                                            .font(.system(size: 10))
                                        Text("\(dev.displayName) (\(String(format: "%04X", dev.productID)))")
                                    }
                                }
                                .buttonStyle(RazerPillButtonStyle(isActive: vm.inspectorTargetPID == dev.productID, accent: dev.isSupported ? RazerTheme.acidGreen : RazerTheme.cyberCyan))
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        hexField("Class (Hex)", text: $hexClass, width: 84)
                        hexField("Cmd (Hex)", text: $hexCmd, width: 84)
                        hexField("Len (Hex)", text: $hexSize, width: 84)
                        hexField("Args (空格分隔 Hex)", text: $hexArgs, width: nil)

                        Button("发送指令") {
                            sendCustom()
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: true))
                        .padding(.top, 16)
                    }
                }
            }

            // Live Packet Stream
            RazerCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        RazerSectionHeader("实时 HID 报文监视器", subtitle: "共记录 \(vm.packetLogs.count) 条收发报文", icon: "waveform.path.ecg.rectangle")
                        Button("刷新全量状态") {
                            Task { await vm.refreshAll() }
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: false))
                        Button("清空日志") {
                            vm.packetLogs.removeAll()
                        }
                        .buttonStyle(RazerPillButtonStyle(isActive: false))
                    }

                    if vm.packetLogs.isEmpty {
                        Text("暂无 HID 报文记录，点击「刷新全量状态」或切换任意设置即可看到实时 64 字节通信报文。")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 24)
                            .frame(maxWidth: .infinity)
                    } else {
                        LazyVStack(spacing: 6) {
                            ForEach(vm.packetLogs.prefix(40)) { entry in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        Text(entry.statusName)
                                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                            .foregroundStyle(entry.isSuccess ? Color.black : .white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(entry.isSuccess ? RazerTheme.acidGreen : RazerTheme.dangerRed, in: Capsule())

                                        Text(String(format: "0x%02X/0x%02X", entry.commandClass, entry.commandID))
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundStyle(RazerTheme.cyberCyan)

                                        Text(entry.label)
                                            .font(.system(size: 11.5, weight: .semibold))
                                            .foregroundStyle(.white)

                                        Spacer()

                                        Text(String(format: "%.1f ms", entry.durationMs))
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                    }

                                    Text("TX: \(entry.txHex)")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(.white.opacity(0.65))
                                    Text("RX: \(entry.rxHex)")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(RazerTheme.acidGreen.opacity(0.85))
                                }
                                .padding(9)
                                .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                        }
                    }
                }
            }
        }
    }

    private func hexField(_ title: String, text: Binding<String>, width: CGFloat?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField("", text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(RazerTheme.acidGreen)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(RazerTheme.bgCardElevated, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
                .frame(width: width)
        }
    }

    private func sendCustom() {
        guard let cls = UInt8(hexClass.trimmingCharacters(in: .whitespaces), radix: 16),
              let cmd = UInt8(hexCmd.trimmingCharacters(in: .whitespaces), radix: 16),
              let size = UInt8(hexSize.trimmingCharacters(in: .whitespaces), radix: 16) else {
            vm.lastError = "十六进制参数格式有误"
            return
        }
        let args: [UInt8] = hexArgs
            .split(whereSeparator: { $0.isWhitespace || $0 == "," })
            .compactMap { UInt8($0, radix: 16) }
        vm.sendRawCommand(cls: cls, cmd: cmd, dataSize: size, args: args)
    }
}
