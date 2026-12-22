import AppKit
import HarryCore
import ServiceManagement

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var pet: Pet!, item: NSStatusItem!
    func applicationDidFinishLaunching(_ n: Notification) {
        let art = Art(); guard art.isReady else { NSLog("Harry: no artwork found"); NSApp.terminate(nil); return }
        pet = Pet(art: art); pet.makeMenu = { [weak self] in self?.build() ?? NSMenu() }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength); item.button?.image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "Harry"); item.button?.imagePosition = .imageLeading
        let m = NSMenu(); m.delegate = self; item.menu = m
        pet.changed = { [weak self] in guard let self else { return }; let f = self.pet.focus; let t = f.phase == .ready ? "" : " " + Pet.text(f.left(Date())); if self.item.button?.title != t { self.item.button?.title = t } }
        if CommandLine.arguments.contains("--tour") { tour() }
    }
    func menuNeedsUpdate(_ menu: NSMenu) { menu.removeAllItems(); for i in build().items { i.menu?.removeItem(i); menu.addItem(i) } }

    private func add(_ m: NSMenu, _ title: String, on: Bool = false, _ act: @escaping () -> Void) { let i = Item(title, act); i.state = on ? .on : .off; m.addItem(i) }
    private func sub(_ m: NSMenu, _ title: String) -> NSMenu { let i = NSMenuItem(title: title, action: nil, keyEquivalent: ""), s = NSMenu(); i.submenu = s; m.addItem(i); return s }
    private func build() -> NSMenu {
        let m = NSMenu(), s = Settings.shared, p = pet!
        switch p.focus.phase {
        case .study: add(m, "Pause studying") { p.pauseStudy() }; add(m, "Finish early") { p.endStudy() }
        case .paused: add(m, "Carry on studying") { p.startStudy() }; add(m, "Finish early") { p.endStudy() }
        case .shortBreak, .longBreak: add(m, "Skip the break") { p.focus.reset(); p.startStudy() }; add(m, "Stop the timer") { p.endStudy() }
        case .ready: add(m, "Start studying (\(s.study) min)") { p.startStudy() }
        }
        let len = sub(m, "Session length"); for n in [10, 15, 25, 30, 45, 60] { add(len, "\(n) minutes", on: s.study == n) { s.study = n; p.applyLengths() } }
        m.addItem(.separator())
        add(m, "Come here, Harry") { p.come() }; add(m, "Climb on a window") { p.climb() }; add(m, "Hop down") { p.hopDown() }; add(m, "Have a nap") { p.nap() }; if s.cheeky { add(m, "Be cheeky") { p.cheeky() } }
        m.addItem(.separator())
        add(m, "Wander about", on: s.roam) { s.roam.toggle() }; add(m, "Follow my cursor", on: s.follow) { s.follow.toggle() }; add(m, "React to my apps", on: s.apps) { s.apps.toggle() }; add(m, "Cheeky moments", on: s.cheeky) { s.cheeky.toggle() }; add(m, "Bark out loud", on: s.sound) { s.sound.toggle() }
        let size = sub(m, "Size"); for (n, v) in [("Tiny", 0.21), ("Small", 0.3), ("Medium", 0.42), ("Large", 0.58)] { add(size, n, on: abs(s.scale - v) < 0.01) { s.scale = v; p.resize() } }
        let apps = sub(m, "Distracting while studying")
        for a in NSWorkspace.shared.runningApplications.filter({ $0.activationPolicy == .regular }).sorted(by: { ($0.localizedName ?? "") < ($1.localizedName ?? "") }) { if let id = a.bundleIdentifier { add(apps, a.localizedName ?? id, on: s.distracting(id)) { s.setDistracting(id, !s.distracting(id)) } } }
        m.addItem(.separator())
        let login = SMAppService.mainApp.status == .enabled
        add(m, "Open when I log in", on: login) { do { if login { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() } } catch { p.bubble.say("I couldn't change that. Try moving me to Applications first.") } }
        add(m, "Open the artwork folder") { NSWorkspace.shared.open(Art.folder) }
        add(m, "Quit Harry") { NSApp.terminate(nil) }
        return m
    }
    /// Used by the automatic build to photograph the real app doing each thing.
    private func tour() {
        let p = pet!; func at(_ s: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f) }
        at(3) { p.climb() }; at(11) { p.cheeky() }; at(20.5) { p.hopDown() }
        // Pick him up, carry him and let go, exactly as a hand would.
        func warp(_ q: CGPoint) { CGWarpMouseCursorPosition(CGPoint(x: q.x, y: Desktop.topOfMain - q.y)) }
        var hand = CGPoint.zero
        at(24) { hand = CGPoint(x: p.feet.x, y: p.feet.y + 40); warp(hand) }; at(24.3) { p.pressed() }
        for k in 1...10 { at(24.3 + Double(k) * 0.12) { warp(CGPoint(x: hand.x - CGFloat(k) * 12, y: hand.y + CGFloat(k) * 34)); p.dragged() } }
        at(27) { p.released() }; at(30) { p.pressed(); p.released() }; at(33) { p.nap() }; at(36) { p.startStudy() }
        at(41) { Settings.shared.setDistracting("com.apple.TextEdit", true); NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.TextEdit").first?.activate() }
    }
}
/// A menu item that simply runs a closure.
final class Item: NSMenuItem {
    private let act: () -> Void
    init(_ title: String, _ act: @escaping () -> Void) { self.act = act; super.init(title: title, action: #selector(fire), keyEquivalent: ""); target = self }
    required init(coder: NSCoder) { fatalError("not used") }
    @objc private func fire() { act() }
}

MainActor.assumeIsolated {
    let app = NSApplication.shared, delegate = AppDelegate()
    app.delegate = delegate; app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
}
