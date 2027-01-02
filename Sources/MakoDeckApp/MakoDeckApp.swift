import SwiftUI
import AppKit
import Carbon
import ServiceManagement

@MainActor
final class MainWindowController: NSObject, NSWindowDelegate {
    static let shared = MainWindowController()

    private var window: NSWindow?
    private weak var boundVM: MakoViewModel?

    func bind(vm: MakoViewModel) {
        self.boundVM = vm
    }

    func show(vm: MakoViewModel? = nil) {
        if let vm { self.boundVM = vm }
        guard let activeVM = self.boundVM else { return }

        NSApp.setActivationPolicy(.regular)

        if let existing = window {
            if existing.isMiniaturized {
                existing.deminiaturize(nil)
            }
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            activeVM.isMainWindowVisible = true
            return
        }

        let rootView = MainView(vm: activeVM)
            .preferredColorScheme(.dark)
            .frame(minWidth: 960, minHeight: 700)

        let hosting = NSHostingView(rootView: rootView)
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1050, height: 740),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.title = "MakoDeck — Open Razer Hub"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isMovableByWindowBackground = false
        win.isReleasedWhenClosed = false
        win.minSize = NSSize(width: 960, height: 700)
        win.appearance = NSAppearance(named: .darkAqua)
        win.backgroundColor = NSColor(calibratedWhite: 0.04, alpha: 1.0)
        win.contentView = hosting
        win.delegate = self

        if !win.setFrameUsingName("MakoDeckMainWindow") {
            win.center()
        }
        win.setFrameAutosaveName("MakoDeckMainWindow")

        self.window = win
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        activeVM.isMainWindowVisible = true
    }

    func windowWillClose(_ notification: Notification) {
        boundVM?.isMainWindowVisible = false
        // Retract Dock icon cleanly when main control center window is closed; stay resident in menu bar.
        DispatchQueue.main.async {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    func windowDidMiniaturize(_ notification: Notification) {
        boundVM?.isMainWindowVisible = false
    }

    func windowDidDeminiaturize(_ notification: Notification) {
        boundVM?.isMainWindowVisible = true
    }
}

@MainActor
final class MakoAppDelegate: NSObject, NSApplicationDelegate {
    static let sharedVM = MakoViewModel()

    func applicationWillFinishLaunching(_ notification: Notification) {
        MainWindowController.shared.bind(vm: Self.sharedVM)
        installStandardMainMenu()
        // Start silently as menu-bar accessory by default; upgrade to .regular only when showing main window.
        NSApp.setActivationPolicy(.accessory)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !shouldLaunchSilentlyInBackground() {
            MainWindowController.shared.show(vm: Self.sharedVM)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        MainWindowController.shared.show(vm: Self.sharedVM)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func shouldLaunchSilentlyInBackground() -> Bool {
        let args = CommandLine.arguments
        if args.contains("--show-window") || ProcessInfo.processInfo.environment["MAKODECK_TAB"] != nil {
            return false
        }
        if args.contains("--background") || args.contains("--silent") {
            return true
        }
        // Detect macOS Login Item launch via AppleEvent (`kAELaunchedAsLogInItem` = 'lgit' 0x6c676974)
        if let event = NSAppleEventManager.shared().currentAppleEvent,
           event.eventID == kAEOpenApplication,
           let prop = event.paramDescriptor(forKeyword: keyAEPropData),
           prop.enumCodeValue == keyAELaunchedAsLogInItem {
            return true
        }
        // Fallback safeguard: early boot auto-start via SMAppService within first 90s of macOS uptime
        if ProcessInfo.processInfo.systemUptime < 90 && SMAppService.mainApp.status == .enabled {
            return true
        }
        return false
    }

    private func installStandardMainMenu() {
        let mainMenu = NSMenu()

        // App menu
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "打开 MakoDeck 控制中心", action: #selector(openControlCenterAction), keyEquivalent: "0")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "隐藏 MakoDeck", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "退出 MakoDeck", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu

        // Edit menu (enables Cmd+C/V/X/A in text/hex inputs)
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "编辑")
        editMenu.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "重做", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu

        // Window menu (enables Cmd+W to close window back to menu bar & Cmd+M minimize)
        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "窗口")
        windowMenu.addItem(withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenuItem.submenu = windowMenu

        NSApp.mainMenu = mainMenu
    }

    @objc private func openControlCenterAction() {
        MainWindowController.shared.show(vm: Self.sharedVM)
    }
}

@main
struct MakoDeckApp: App {
    @NSApplicationDelegateAdaptor(MakoAppDelegate.self) private var appDelegate

    private var vm: MakoViewModel { MakoAppDelegate.sharedVM }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(vm: vm)
                .preferredColorScheme(.dark)
                .onAppear { vm.isMenuBarPopoverOpen = true }
                .onDisappear { vm.isMenuBarPopoverOpen = false }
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
