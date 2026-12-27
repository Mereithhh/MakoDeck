import SwiftUI
import MakoCore

struct InspectorView: View {
    var vm: MakoViewModel

    @State private var hexClass = "07"
    @State private var hexCmd = "88"
    @State private var hexSize = "01"
    @State private var hexArgs = "00"

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            ShadcnPageHeader(
                title: "HID 底层协议调试台",
                subtitle: "自动路由 Protocol 4.0 (64B) 与 Protocol 2.5 (90B) · 实时抓包与自定义指令测试",
                stats: [
                    ShadcnHeaderStat("\(vm.packetLogs.count) 条报文", variant: .neutral),
                    ShadcnHeaderStat(String(format: "0x%04X", vm.inspectorTargetPID), variant: .info)
                ]
            ) {
                Button("刷新全量") {
                    Task { await vm.refreshAll() }
                }
                .buttonStyle(ShadcnButtonStyle(variant: .outline, size: .md))

                Button("清空日志") {
                    vm.packetLogs.removeAll()
                }
                .buttonStyle(ShadcnButtonStyle(variant: .ghost, size: .md))
            }

            // Custom Command Sender
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "自定义报文发送器",
                        description: "选择目标设备并填写十六进制 Class / Cmd / Len / Args，自动封包与校验"
                    )

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(vm.discoveredDevices) { dev in
                                let shortName = dev.displayName
                                    .replacingOccurrences(of: "Razer ", with: "")
                                    .replacingOccurrences(of: " (2.4GHz)", with: "")
                                    .replacingOccurrences(of: " TKL 8KHz", with: "")
                                    .replacingOccurrences(of: " 35K", with: "")
                                Button("\(shortName) (\(String(format: "%04X", dev.productID)))") {
                                    vm.inspectorTargetPID = dev.productID
                                }
                                .buttonStyle(ShadcnButtonStyle(
                                    variant: vm.inspectorTargetPID == dev.productID ? .selected : .outline,
                                    size: .sm
                                ))
                            }
                        }
                    }

                    HStack(alignment: .bottom, spacing: UI.Space.sm) {
                        hexField("Class", text: $hexClass, width: 78)
                        hexField("Cmd", text: $hexCmd, width: 78)
                        hexField("Len", text: $hexSize, width: 78)
                        hexField("Args（空格分隔 Hex）", text: $hexArgs, width: nil)

                        Button("发送指令") {
                            sendCustom()
                        }
                        .buttonStyle(ShadcnButtonStyle(variant: .primary, size: .md))
                    }
                }
            }

            // Live Packet Log
            ShadcnCard {
                VStack(alignment: .leading, spacing: UI.Space.md) {
                    ShadcnCardHeader(
                        "实时 HID 报文流",
                        description: "保留最近 60 条收发报文与耗时"
                    )

                    if vm.packetLogs.isEmpty {
                        Text("暂无 HID 报文记录，点击「刷新全量」或调整任意硬件参数即可查看 64B / 90B 通信报文。")
                            .font(UI.FontToken.body)
                            .foregroundStyle(UI.ColorToken.mutedForeground)
                            .padding(.vertical, 24)
                            .frame(maxWidth: .infinity)
                    } else {
                        LazyVStack(spacing: 6) {
                            ForEach(vm.packetLogs.prefix(40)) { entry in
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 8) {
                                        ShadcnBadge(entry.statusName, variant: entry.isSuccess ? .primary : .destructive)

                                        Text(String(format: "0x%02X/0x%02X", entry.commandClass, entry.commandID))
                                            .font(UI.FontToken.monoSmall)
                                            .foregroundStyle(UI.ColorToken.info)

                                        Text(entry.label)
                                            .font(UI.FontToken.label)
                                            .foregroundStyle(UI.ColorToken.foreground)
                                            .lineLimit(1)

                                        Spacer()

                                        Text(String(format: "%.1f ms", entry.durationMs))
                                            .font(UI.FontToken.monoSmall)
                                            .foregroundStyle(UI.ColorToken.subtleForeground)
                                    }

                                    Text("TX  \(entry.txHex)")
                                        .font(UI.FontToken.monoSmall)
                                        .foregroundStyle(UI.ColorToken.mutedForeground)
                                    Text("RX  \(entry.rxHex)")
                                        .font(UI.FontToken.monoSmall)
                                        .foregroundStyle(UI.ColorToken.primary.opacity(0.85))
                                }
                                .padding(10)
                                .background(UI.ColorToken.muted, in: RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: UI.Radius.md).strokeBorder(UI.ColorToken.border, lineWidth: 1))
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
                .font(UI.FontToken.micro)
                .foregroundStyle(UI.ColorToken.mutedForeground)
            TextField("", text: text)
                .textFieldStyle(.plain)
                .font(UI.FontToken.mono)
                .foregroundStyle(UI.ColorToken.foreground)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(UI.ColorToken.input, in: RoundedRectangle(cornerRadius: UI.Radius.md, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: UI.Radius.md).strokeBorder(UI.ColorToken.border, lineWidth: 1))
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
