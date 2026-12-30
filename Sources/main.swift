import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = Settings()
    let screen = PadScreen()
    let confirm = ConfirmPanel()
    let hotKeys = HotKeys()
    var item: NSStatusItem!
    var window: NSWindow?
    var watch: AnyCancellable?

    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.mainMenu = editMenu()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "ipad.landscape", accessibilityDescription: "PadDisplay")
        HotKeys.handler = { [weak self] n in
            guard let self else { return }
            if n == 0 { self.turnOff() }
            else if n <= self.settings.presets.count { self.switchTo(self.settings.presets[n - 1].id) }
        }
        refresh()
        // objectWillChange fires before the change, so wait one turn
        watch = settings.objectWillChange.debounce(for: .milliseconds(100), scheduler: RunLoop.main)
            .sink { [weak self] in self?.refresh() }
        if settings.resume, let id = settings.lastConfirmed { switchTo(id, ask: false) }
    }

    func refresh() {
        let menu = NSMenu()
        for (i, p) in settings.presets.enumerated() {
            let m = add(menu, p.title, #selector(pick(_:)), i < 9 ? "\(i + 1)" : "")
            m.representedObject = p.id
            m.state = screen.active == p.id ? .on : .off
        }
        menu.addItem(.separator())
        add(menu, L("Aus – normales Display", "Off – normal display"), #selector(turnOff), "0")
            .state = screen.active == nil ? .on : .off
        menu.addItem(.separator())
        add(menu, L("Einstellungen …", "Settings …"), #selector(showSettings), "")
        menu.addItem(NSMenuItem(title: L("PadDisplay beenden", "Quit PadDisplay"),
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
        item.menu = menu
        hotKeys.set(count: settings.hotKeys ? min(settings.presets.count, 9) : 0)
    }

    @discardableResult
    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, _ key: String) -> NSMenuItem {
        let m = NSMenuItem(title: title, action: action, keyEquivalent: settings.hotKeys ? key : "")
        m.keyEquivalentModifierMask = [.control, .option, .command]
        m.target = self
        menu.addItem(m)
        return m
    }

    @objc func pick(_ s: NSMenuItem) { if let id = s.representedObject as? UUID { switchTo(id) } }
    @objc func turnOff() { confirm.close(); screen.off(); refresh() }

    func switchTo(_ id: UUID, ask: Bool = true) {
        guard let p = settings.presets.first(where: { $0.id == id })?.cleaned else { return }
        confirm.close()
        // Ask again as long as nothing has been confirmed since the display was created
        let unsure = screen.needsNewDisplay(p) || !confirmed
        if unsure { confirmed = false }
        screen.apply(p, all: settings.presets.map(\.cleaned)) { [weak self] ok in
            guard let self else { return }
            self.refresh()
            if !ok { return self.failed(p) }
            if !unsure || !ask { return self.keep(p) }
            self.confirm.ask(seconds: self.settings.revertSeconds) { $0 ? self.keep(p) : self.turnOff() }
        }
    }
    private var confirmed = false
    private func keep(_ p: Preset) { confirmed = true; settings.lastConfirmed = p.id }

    private func failed(_ p: Preset) {
        let a = NSAlert()
        a.messageText = L("„\(p.name)“ konnte nicht eingeschaltet werden", "Could not turn on “\(p.name)”")
        a.informativeText = L("macOS bietet \(p.width) × \(p.height) nicht an. Probier eine andere Größe.",
                              "macOS does not offer \(p.width) × \(p.height). Try a different size.")
        NSApp.activate()
        a.runModal()
    }

    @objc func showSettings() {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(
                rootView: SettingsView(settings: settings) { [weak self] in self?.switchTo($0) }))
            w.title = L("PadDisplay – Einstellungen", "PadDisplay – Settings")
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    /// Menu bar apps have no Edit menu; without it ⌘C/⌘V/⌘W do nothing in the settings.
    private func editMenu() -> NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let main = NSMenu()
        main.addItem(NSMenuItem())
        let holder = NSMenuItem()
        holder.submenu = edit
        main.addItem(holder)
        return main
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
if let run = developerCommand(CommandLine.arguments) {
    run()
} else {
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
