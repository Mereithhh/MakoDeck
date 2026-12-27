import SwiftUI
import AppKit

@main
struct MakoDeckApp: App {
    @StateObject private var vm = MakoViewModel()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("MakoDeck — Open Razer Hub", id: "main") {
            MainView(vm: vm)
                .preferredColorScheme(.dark)
                .frame(minWidth: 960, minHeight: 700)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1050, height: 740)

        MenuBarExtra {
            MenuBarView(vm: vm)
                .preferredColorScheme(.dark)
        } label: {
            HStack(spacing: 3) {
                Image(systemName: vm.snapshot.isConnected ? "hifispeaker.2.fill" : "hifispeaker.2")
                    .symbolRenderingMode(.hierarchical)
                if vm.seiren.isConnected && vm.seiren.isHardwareMuted {
                    Image(systemName: "mic.slash.fill")
                        .symbolRenderingMode(.hierarchical)
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
