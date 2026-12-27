import SwiftUI
import MakoCore

struct MakoSpeakerView: View {
    @Bindable var vm: MakoViewModel

    var body: some View {
        VStack(spacing: 14) {
            RazerDeviceHeaderBar(
                title: "Razer Mako X",
                subtitle: "2.0 桌面扬声器 · VID 1532:05AD · 固件 \(vm.snapshot.firmwareVersion)",
                icon: "hifispeaker.2.fill",
                isConnected: vm.snapshot.isConnected,
                accentColors: vm.previewZones.map(\.swiftUIColor),
                metrics: [
                    RazerHeaderMetric(vm.snapshot.audioSource.shortName, icon: vm.snapshot.audioSource.symbolName, color: RazerTheme.cyberCyan),
                    RazerHeaderMetric(
                        vm.snapshot.autoSleepEnabled ? "休眠开启" : "常亮防休眠",
                        icon: vm.snapshot.autoSleepEnabled ? "moon.zzz.fill" : "bolt.shield.fill",
                        color: vm.snapshot.autoSleepEnabled ? RazerTheme.warningAmber : RazerTheme.acidGreen
                    ),
                    RazerHeaderMetric(
                        "\(vm.snapshot.powerStatus.pdStatus.maxRMSWatts)W RMS",
                        icon: "bolt.fill",
                        color: vm.snapshot.powerStatus.pdStatus.isFullPower ? RazerTheme.acidGreen : RazerTheme.warningAmber
                    )
                ]
            )

            RazerSegmentedBar(
                tabs: MakoSpeakerSubTab.allCases,
                selection: $vm.makoSpeakerSubTab,
                label: { $0.rawValue },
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
