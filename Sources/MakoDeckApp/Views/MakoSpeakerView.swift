import SwiftUI
import MakoCore

struct MakoSpeakerView: View {
    @Bindable var vm: MakoViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: UI.Space.lg) {
            ShadcnPageHeader(
                title: "Razer Mako X",
                subtitle: "2.0 桌面扬声器 · 10 区 Chroma 底座与硬件 DSP · 固件 \(vm.snapshot.firmwareVersion)",
                statusText: vm.snapshot.isConnected ? "在线" : "离线",
                statusOnline: vm.snapshot.isConnected,
                stats: [
                    ShadcnHeaderStat(vm.snapshot.audioSource.shortName, icon: vm.snapshot.audioSource.symbolName, variant: .neutral),
                    ShadcnHeaderStat(
                        vm.snapshot.autoSleepEnabled ? "自动休眠开" : "防休眠常亮",
                        variant: vm.snapshot.autoSleepEnabled ? .warning : .primary
                    ),
                    ShadcnHeaderStat(
                        "\(vm.snapshot.powerStatus.pdStatus.maxRMSWatts)W RMS",
                        icon: "bolt.fill",
                        variant: vm.snapshot.powerStatus.pdStatus.isFullPower ? .neutral : .warning
                    )
                ],
                accentStripColors: vm.snapshot.chroma.brightness > 0 && vm.snapshot.chroma.mode != .off
                    ? vm.previewZones.map(\.swiftUIColor)
                    : nil
            )

            ShadcnTabs(
                tabs: MakoSpeakerSubTab.allCases,
                selection: $vm.makoSpeakerSubTab,
                title: { $0.rawValue },
                icon: { $0.icon }
            )

            switch vm.makoSpeakerSubTab {
            case .overview:
                DashboardView(vm: vm)
            case .chroma:
                ChromaView(vm: vm)
            case .equalizer:
                EqualizerView(vm: vm)
            case .power:
                PowerView(vm: vm)
            }
        }
    }
}
