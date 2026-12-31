import SwiftUI
import Combine

@main
struct TopThreeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Settings {
            SettingsView().environmentObject(delegate.store)
        }
    }
}

/// Owns the main window and the menu bar item, so both work on macOS 12.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let store = Store()
    private let focus = FocusTimer()
    private let router = Router()
    private var window: NSWindow?
    private var statusItem: NSStatusItem?
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        Notifications.shared.activate()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item

        focus.$remaining.combineLatest(focus.$isRunning)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in self?.updateStatusItem() }
            .store(in: &cancellables)

        showWindow()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        store.refreshDay()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return false
    }

    @objc private func showWindow() {
        if window == nil {
            let root = RootView()
                .environmentObject(store)
                .environmentObject(focus)
                .environmentObject(router)
            let new = NSWindow(contentViewController: NSHostingController(rootView: root))
            new.title = "Top Three"
            new.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            new.isReleasedWhenClosed = false
            new.setContentSize(NSSize(width: 980, height: 700))
            new.contentMinSize = NSSize(width: 780, height: 560)
            new.center()
            new.setFrameAutosaveName("main")
            window = new
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func updateStatusItem() {
        guard let button = statusItem?.button else { return }
        if focus.isRunning {
            button.image = nil
            button.title = focus.clock
        } else {
            button.image = NSImage(systemSymbolName: "3.circle", accessibilityDescription: "Top Three")
            button.title = ""
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let top = store.tasks(on: store.today).filter(\.isTop)
        if top.isEmpty {
            menu.addItem(withTitle: "Nothing planned today", action: nil, keyEquivalent: "")
        }
        for task in top {
            let entry = NSMenuItem(title: task.title, action: #selector(toggle(_:)), keyEquivalent: "")
            entry.target = self
            entry.representedObject = task.id
            entry.state = task.isDone ? .on : .off
            menu.addItem(entry)
        }
        menu.addItem(.separator())
        if focus.isRunning {
            let pause = NSMenuItem(title: "Pause Focus", action: #selector(pauseFocus), keyEquivalent: "")
            pause.target = self
            menu.addItem(pause)
        }
        let open = NSMenuItem(title: "Open Top Three", action: #selector(showWindow), keyEquivalent: "")
        open.target = self
        menu.addItem(open)
        menu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func toggle(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID,
              let task = store.library.tasks.first(where: { $0.id == id }) else { return }
        store.toggleDone(task)
    }

    @objc private func pauseFocus() {
        focus.pause()
    }
}
