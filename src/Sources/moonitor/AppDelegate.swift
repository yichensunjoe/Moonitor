import AppKit
import SwiftUI
import Combine
import moonitorCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let dataStore = KimiDataStore()
    private var cancellable: AnyCancellable?
    private var window: NSWindow?
    private var refreshTimer: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        setupMainMenu()
        setupStatusItem()
        dataStore.reload()
        showWindow()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.dataStore.reload()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { showWindow() }
        return false
    }

    // MARK: - Main menu

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Moonitor", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide Moonitor", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = NSMenuItem(title: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthers)
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Refresh Now", action: #selector(refresh), keyEquivalent: "r")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit Moonitor", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu

        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Toggle Moonitor Window", action: #selector(toggleWindow), keyEquivalent: "u")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(NSMenuItem.separator())
        windowMenu.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu

        NSApp.mainMenu = mainMenu
    }

    // MARK: - Menu-bar status item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "speedometer", accessibilityDescription: "Moonitor")
            button.image?.isTemplate = true
            button.target = self
            button.action = #selector(statusItemClicked)
        }
        cancellable = dataStore.$snapshot.sink { [weak self] _ in
            self?.updateStatusTitle()
        }
        updateStatusTitle()
    }

    private func updateStatusTitle() {
        let today = UsageAggregator.todayUsage(in: dataStore.snapshot)
        statusItem?.button?.title = today.total > 0 ? KimiFormat.tokens(today.total) : ""
    }

    @objc private func statusItemClicked() { toggleWindow() }

    @objc private func toggleWindow() {
        if let w = window, w.isVisible {
            w.orderOut(nil)
        } else {
            showWindow()
        }
    }

    @objc private func refresh() { dataStore.reload() }

    // MARK: - Main window

    private func showWindow() {
        if window == nil {
            let hosting = NSHostingView(rootView: ContentView().environmentObject(dataStore))
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 660),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable],
                             backing: .buffered, defer: false)
            w.title = "Moonitor"
            w.contentView = hosting
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }
}
