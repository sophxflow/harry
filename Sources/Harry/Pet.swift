import AppKit
import HarryCore

@MainActor protocol PetTouch: AnyObject { func pressed(); func dragged(); func released(); func menu(for event: NSEvent) -> NSMenu }

final class PetView: NSView {
    weak var touch: PetTouch?; var painter: Painter?
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext, let p = painter else { return }
        c.clear(bounds); c.scaleBy(x: bounds.width / Painter.box.width, y: bounds.height / Painter.box.height); p.paint(c)
    }
    override func mouseDown(with event: NSEvent) { touch?.pressed() }
    override func mouseDragged(with event: NSEvent) { touch?.dragged() }
    override func mouseUp(with event: NSEvent) { touch?.released() }
    override func rightMouseDown(with event: NSEvent) { if let m = touch?.menu(for: event) { NSMenu.popUpContextMenu(m, with: event, for: self) } }
}

/// Harry's body and mind: where he is on the desktop and what he feels like doing next.
@MainActor final class Pet: PetTouch {
    let painter: Painter, bubble = Bubble(), prefs = Settings.shared
    private let panel: NSPanel, view = PetView()
    private var clock: Timer?, rate = 0.0, ticks = 0, asleepDisplay = false
    private(set) var feet = CGPoint.zero                          // the point he stands on, in screen coordinates
    private var ledge = Ledge(window: nil, x0: 0, x1: 1000, y: 0), ledges: [Ledge] = [], windows: [WindowBox] = []
    private var goal: CGFloat?, running = false, arrive: (() -> Void)?, wait = 20
    private var leap: Leap?, leapTime: CGFloat = 0, crouch = 0, falling = false, fallSpeed: CGFloat = 0, leapWindow: Int?
    private var grab: CGPoint?, moved = false, grabStart = CGPoint.zero, lastRemark = Date.distantPast, nextCheeky = Date() + Double.random(in: 240...600), cheekyRun = 0, chatter = Date.distantFuture
    var focus: FocusTimer, watch = Guard(), changed: (() -> Void)?, makeMenu: (() -> NSMenu)?
    private var study: Bool { focus.phase == .study }

    var scale: CGFloat { prefs.scale }
    private var petHeight: CGFloat { 330 * scale }
    private var halfWidth: CGFloat { 150 * scale }

    init(art: Art) {
        painter = Painter(art: art); focus = FocusTimer()
        panel = Overlay.make(size: Painter.box); panel.contentView = view; view.painter = painter; view.touch = self
        applyLengths(); resize()
        let area = NSScreen.main?.visibleFrame ?? .zero
        var p = prefs.place ?? CGPoint(x: area.maxX - 260, y: area.minY); if !NSScreen.screens.contains(where: { $0.frame.contains(p) }) { p = CGPoint(x: area.midX, y: area.minY) }
        feet = p; look(); settle(on: ledges.first { $0.holds(p.x) && abs($0.y - p.y) < 3 } ?? ledges[0])
        feet.y = ledge.y; place(); panel.orderFrontRegardless(); beat()
        let n = NSWorkspace.shared.notificationCenter
        n.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.asleepDisplay = true; self?.beat() } }
        n.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.asleepDisplay = false; self?.beat() } }
        n.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let app = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication); let id = app?.bundleIdentifier, pid = Int(app?.processIdentifier ?? 0)
            MainActor.assumeIsolated { self?.appChanged(id: id, pid: pid) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in MainActor.assumeIsolated { self?.say(Lines.hello) } }
    }

    // MARK: heartbeat - quick only while he is in the air or in your hand

    private func beat() {
        let want: Double = asleepDisplay ? 0 : (grab != nil || leap != nil || falling || crouch > 0) ? 30 : painter.stance == .sleep ? 5 : 12
        guard want != rate else { return }
        rate = want; clock?.invalidate(); clock = nil; guard want > 0 else { return }
        let t = Timer(timeInterval: 1 / want, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        t.tolerance = 0.2 / want; RunLoop.main.add(t, forMode: .common); clock = t
    }
    private func tick() {
        ticks += 1; let dt = CGFloat(1 / rate), fast = rate > 20
        if grab != nil { dangle() } else if leap != nil || crouch > 0 { fly(dt) } else if falling { drop(dt) } else { ground() }
        if !fast || ticks % 2 == 0 { painter.advance(); view.needsDisplay = true }
        if !fast { think() }
        minute(); place(); beat()
    }
    private func place() {
        let s = scale, w = Painter.box.width * s, m = Painter.margin * s
        panel.setFrameOrigin(CGPoint(x: (feet.x - w / 2).rounded(), y: (feet.y - m).rounded()))
        let mouse = NSEvent.mouseLocation, over = body.contains(mouse); if grab == nil, panel.ignoresMouseEvents == over { panel.ignoresMouseEvents = !over }
        let mid = CGPoint(x: feet.x, y: feet.y + petHeight * 0.7), dx = mouse.x - mid.x, dy = mouse.y - mid.y, far = hypot(dx, dy)
        painter.gaze = far < 700 ? CGPoint(x: max(-1, min(1, dx / 260)), y: max(-1, min(1, dy / 260))) : .zero
        let tall: CGFloat = painter.stance == .desk ? 430 : painter.stance == .sleep ? 170 : painter.stance == .cheeky ? 372 : painter.stance == .sit || painter.stance == .held ? 355 : 315
        bubble.follow(head: CGPoint(x: feet.x, y: feet.y + tall * s), petWidth: 300 * s, on: Desktop.screen(at: feet).visibleFrame)
    }
    /// The part of the panel that is really Harry. Clicks anywhere else go to whatever is behind.
    private var body: CGRect {
        let s = scale; func r(_ x: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: feet.x + x * s, y: feet.y, width: w * s, height: h * s) }
        switch painter.stance {
        case .desk: return r(-300, 510, 400)
        case .cheeky: return painter.facing < 0 ? r(-300, 450, 320) : r(-150, 450, 320)
        case .sleep: return r(-170, 340, 140)
        case .sit, .held: return r(-115, 240, 345)
        default: return r(-150, 300, 295)
        }
    }
    func resize() { let s = scale; panel.setContentSize(CGSize(width: Painter.box.width * s, height: Painter.box.height * s)); view.needsDisplay = true; place() }

    // MARK: the ground under his paws

    private func look() {
        windows = Desktop.windows(); let area = Desktop.screen(at: feet).visibleFrame
        ledges = World.ledges(windows: windows, floor: area, petHeight: petHeight, minWidth: max(90, halfWidth * 2.2))
    }
    private func settle(on l: Ledge) { ledge = l }
    private func ground() {
        if ticks % (ledge.window == nil ? 9 : 2) == 0 {
            let before = ledge; look()
            if let id = before.window {
                // Ride along if the window moved; fall if it closed, was covered or was pulled away.
                let was = CGPoint(x: before.x0, y: before.y)
                let mine = ledges.filter { $0.window == id }
                guard let l = mine.first(where: { $0.holds(feet.x) }) ?? mine.min(by: { abs($0.x0 - before.x0) < abs($1.x0 - before.x0) }) else { return begin(fall: true) }
                let dx = l.x0 - was.x, dy = l.y - was.y
                if abs(dy) > 160 || abs(dx) > 260 { return begin(fall: true) }
                if dx != 0 || dy != 0 { if abs(l.width - before.width) < 1 { feet.x += dx }; feet.y = l.y; painter.squash = 1 - min(0.06, abs(dy) * 0.004) } else { painter.squash = 1 }
                ledge = l; if !l.holds(feet.x) { begin(fall: true); return }
            } else if let l = ledges.first { ledge = l; feet.y = l.y; feet.x = min(max(feet.x, l.x0 + halfWidth), l.x1 - halfWidth) }
        }
        guard let g = goal else { return }
        let stride: CGFloat = (running ? 22.5 : 11.25) * scale, d = g - feet.x
        painter.facing = d < 0 ? -1 : 1; painter.stance = running ? .run : .walk
        if abs(d) <= stride { feet.x = g; goal = nil; running = false; painter.stance = .stand; wait = Int.random(in: 14...40); let a = arrive; arrive = nil; a?() } else { feet.x += d < 0 ? -stride : stride }
    }
    func go(to x: CGFloat, run: Bool = false, then: (() -> Void)? = nil) {
        guard painter.stance != .desk else { return }
        let lo = ledge.x0 + halfWidth, hi = ledge.x1 - halfWidth; goal = lo < hi ? min(max(x, lo), hi) : (ledge.x0 + ledge.x1) / 2; running = run; arrive = then
    }

    // MARK: leaping and falling

    func jump(to l: Ledge, at x: CGFloat, then: (() -> Void)? = nil) {
        guard leap == nil, crouch == 0, grab == nil else { return }
        let lo = l.x0 + halfWidth * 0.7, hi = l.x1 - halfWidth * 0.7, tx = lo < hi ? min(max(x, lo), hi) : (l.x0 + l.x1) / 2
        goal = nil; crouch = 7; leap = Leap(from: feet, to: CGPoint(x: tx, y: l.y)); leapTime = 0; leapWindow = l.window; arrive = then; painter.facing = tx < feet.x ? -1 : 1; painter.stance = .stand; beat()
    }
    private func fly(_ dt: CGFloat) {
        if crouch > 0 { crouch -= 1; painter.squash = 0.8; return }          // gather himself first
        guard let l = leap else { return }
        painter.stance = .leap; painter.squash = 1.05; leapTime += dt; let before = feet.y; feet = l.position(leapTime); painter.rising = feet.y > before
        painter.tilt = painter.rising ? 0.16 : -0.13
        if leapTime >= l.duration { leap = nil; look(); if let on = ledges.first(where: { $0.window == leapWindow && $0.holds(feet.x) && abs($0.y - feet.y) < 60 }) { land(on) } else { begin(fall: true) } }
    }
    private func begin(fall: Bool) { goal = nil; arrive = nil; falling = true; fallSpeed = 0; painter.stance = .leap; painter.rising = false; painter.tilt = -0.12; beat() }
    private func drop(_ dt: CGFloat) {
        fallSpeed = min(1500, fallSpeed + 1500 * dt); let next = feet.y - fallSpeed * dt; look()
        let floorY = Desktop.screen(at: feet).visibleFrame.minY
        if let l = World.landing(ledges, x: feet.x, from: feet.y, to: next) { falling = false; land(l) }
        else if next <= floorY { falling = false; look(); land(ledges[0]) } else { feet.y = next }
    }
    private func land(_ l: Ledge) {
        settle(on: l); feet.y = l.y; painter.tilt = 0; painter.stance = .stand; painter.squash = 0.78; wait = Int.random(in: 16...36)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in MainActor.assumeIsolated { self?.painter.squash = 1 } }
        let a = arrive; arrive = nil; a?(); prefs.place = feet
    }

    // MARK: your hand

    func pressed() { grab = NSEvent.mouseLocation; grabStart = feet; moved = false; beat() }
    func dragged() {
        guard let g = grab else { return }; let m = NSEvent.mouseLocation
        if !moved, hypot(m.x - g.x, m.y - g.y) < 4 { return }
        if !moved { moved = true; goal = nil; arrive = nil; leap = nil; crouch = 0; falling = false; painter.stance = study ? .desk : .held; if !study, Int.random(in: 0..<3) == 0 { say(Lines.held) } }
        let next = CGPoint(x: grabStart.x + m.x - g.x, y: grabStart.y + m.y - g.y); painter.tilt = max(-0.4, min(0.4, (next.x - feet.x) * 0.02 * painter.facing * -1)); feet = next
    }
    private func dangle() { painter.tilt *= 0.86 }
    func released() {
        grab = nil; painter.tilt = 0
        if !moved { stroke() } else if study { look(); land(ledges[0]); painter.stance = .desk } else { begin(fall: true) }
        beat()
    }
    /// The cheeky gag: about six seconds, then he notices you and pretends nothing happened.
    func cheeky() {
        guard !study, grab == nil, leap == nil, !falling, painter.stance != .cheeky else { return }
        goal = nil; arrive = nil; cheekyRun += 1; let run = cheekyRun; painter.caught = false; painter.stance = .cheeky
        func later(_ s: Double, _ act: @escaping @MainActor () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { [weak self] in MainActor.assumeIsolated { guard let self, self.cheekyRun == run, self.painter.stance == .cheeky else { return }; act() } } }
        later(5.5) { [weak self] in self?.painter.caught = true }
        later(6.4) { [weak self] in self?.say(Lines.caught, 3.5) }
        later(8.6) { [weak self] in self?.painter.stance = .sit; self?.painter.play(.look, 30); self?.wait = 60 }
    }
    private func stroke() {
        if painter.stance == .cheeky { painter.caught = true; say(Lines.caught, 3); return }
        if painter.stance == .sleep { painter.stance = .sit; painter.play(.yawn, 28); say(Lines.wake); wait = 60; return }
        goal = nil; if painter.stance != .desk { painter.stance = .sit }; painter.play(.wag, 34); say(Lines.pet, 2.6); wait = 50
    }
    func menu(for event: NSEvent) -> NSMenu { makeMenu?() ?? NSMenu() }

    // MARK: what he feels like doing

    var directed = false                                          // true only while being filmed
    private func think() {
        if painter.stance == .desk { if painter.bit == .none, Int.random(in: 0..<45) == 0 { let small: [Bit] = [.page, .nod, .twitch, .page]; painter.play(small.randomElement()!, 18) }; return }
        if goal != nil || painter.stance == .cheeky || painter.bit == .bark || painter.bit == .puppy { return }
        if directed { return }
        if painter.stance == .sleep { if Desktop.secondsIdle() < 1, wait <= 0, prefs.roam { painter.stance = .sit; painter.play(.yawn, 28); wait = 40 }; wait -= 1; return }
        if prefs.follow, abs(NSEvent.mouseLocation.x - feet.x) > 130 * max(1, scale * 3), Desktop.screen(at: NSEvent.mouseLocation) == Desktop.screen(at: feet) { go(to: NSEvent.mouseLocation.x + (NSEvent.mouseLocation.x < feet.x ? 60 : -60), run: abs(NSEvent.mouseLocation.x - feet.x) > 420); return }
        wait -= 1; guard wait <= 0 else { return }
        if Desktop.secondsIdle() > 180 { nap(); return }
        if prefs.cheeky, Date() > nextCheeky { nextCheeky = Date() + Double.random(in: 480...1200); cheeky(); return }   // out of nowhere
        let r = Double.random(in: 0..<1)
        if !prefs.roam || r < 0.34 { painter.stance = .sit; let small: [Bit] = [.look, .sniff, .yawn, .twitch, .scratchHead, .wag]; painter.play(small.randomElement()!, Int.random(in: 14...34)); wait = Int.random(in: 50...130) }
        else if r < 0.42 { painter.stance = .stand; painter.play(.sniff, 30); wait = 36 }
        else if r < 0.58, let up = climbable().randomElement() { jump(to: up, at: feet.x) { [weak self] in self?.settleUpThere() } }
        else if r < 0.66, ledge.window != nil { hopDown() }
        else { go(to: CGFloat.random(in: ledge.x0...max(ledge.x0 + 1, ledge.x1)), run: r > 0.93) }
    }
    private func climbable() -> [Ledge] { ledges.filter { $0 != ledge && $0.window != nil && $0.window != ledge.window && $0.y - feet.y < 620 && feet.x > $0.x0 - 260 && feet.x < $0.x1 + 260 } }
    private func settleUpThere() { painter.stance = .sit; wait = 90; if Date().timeIntervalSince(lastRemark) > 90 { lastRemark = Date(); say(Lines.climb) } }
    func hopDown() { look(); let f = ledges[0]; guard ledge.window != nil else { return }; let x = abs(feet.x - ledge.x0) < abs(ledge.x1 - feet.x) ? ledge.x0 - halfWidth * 1.3 : ledge.x1 + halfWidth * 1.3; jump(to: f, at: x) }
    /// Trots to the widest window top he can reach and leaps onto it.
    func climb() {
        guard !study else { return }; look()
        guard let l = ledges.filter({ $0.window != nil && $0.window != ledge.window && $0.y - feet.y < 900 }).max(by: { $0.width < $1.width }) else { say(["There's nothing to climb. Open a window for me?"]); return }
        let x = min(max(feet.x, l.x0 + halfWidth), l.x1 - halfWidth); painter.stance = .stand; go(to: x, run: true) { [weak self] in self?.jump(to: l, at: x) { [weak self] in self?.settleUpThere() } }
    }
    func nap() { goal = nil; arrive = nil; if painter.stance != .desk { painter.stance = .sleep; wait = 60 } }
    func come() { guard !study else { return }; painter.stance = .stand; let x = NSEvent.mouseLocation.x; go(to: x, run: true) { [weak self] in self?.painter.stance = .sit; self?.painter.play(.wag, 26) } }
    func say(_ lines: [String], _ seconds: TimeInterval = 4) { if let l = lines.randomElement() { bubble.say(l, for: seconds) } }

    // MARK: your apps

    private func appChanged(id: String?, pid: Int) {
        guard prefs.apps, let id, !study, grab == nil, painter.stance != .sleep, painter.stance != .cheeky, pid != Int(ProcessInfo.processInfo.processIdentifier) else { return }
        guard Date().timeIntervalSince(lastRemark) > 45, Int.random(in: 0..<10) < 6 else { return }
        lastRemark = Date()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in MainActor.assumeIsolated {
            guard let self, self.grab == nil, self.leap == nil, !self.falling, !self.study else { return }
            self.visit(pid: pid) { [weak self] in guard let self else { return }; self.painter.stance = .sit; self.painter.play(.look, 30); self.wait = 80; self.say(Lines.apps[id] ?? Lines.climb) }
        } }
    }
    /// Runs under the app's front window and leaps on top of it. If he can't, he just looks up at it.
    private func visit(pid: Int, then: @escaping () -> Void) {
        look(); guard let w = windows.first(where: { $0.pid == pid }), let l = ledges.filter({ $0.window == w.id }).max(by: { $0.width < $1.width }), l.window != ledge.window, l.y - feet.y < 900 else { then(); return }
        let x = min(max(feet.x, l.x0 + halfWidth), l.x1 - halfWidth)
        go(to: x, run: true) { [weak self] in self?.jump(to: l, at: x, then: then) }
    }
    private func distraction() -> (id: String, pid: Int)? {
        guard study else { return nil }
        if let a = NSWorkspace.shared.frontmostApplication, let id = a.bundleIdentifier, prefs.distracting(id) { return (id, Int(a.processIdentifier)) }
        let m = NSEvent.mouseLocation
        if let w = windows.first(where: { $0.frame.contains(m) }), let id = NSRunningApplication(processIdentifier: pid_t(w.pid))?.bundleIdentifier, prefs.distracting(id) { return (id, w.pid) }
        return nil
    }
    private func nudge(_ n: Guard.Nudge, id: String) {
        let lines = [Lines.bark, Lines.puppy, Lines.flop][n.rawValue]
        painter.play(n == .bark ? .bark : .puppy, n == .bark ? 26 : 60); if n == .bark, prefs.sound { Bark.play(volume: 0.5) }
        bubble.say(lines.randomElement()!, for: 14, replies: [
            Reply(title: "Back to work") { [weak self] in NSRunningApplication.runningApplications(withBundleIdentifier: id).first?.hide(); self?.painter.play(.wag, 24); self?.say(Lines.good, 2.5) },
            Reply(title: "5-minute pass") { [weak self] in self?.watch.allow(id, until: Date() + 300); self?.say(Lines.pass, 2.5) },
            Reply(title: "This is for studying") { [weak self] in self?.watch.allow(id, until: self?.focus.ends ?? Date() + 1500); self?.say(Lines.excused, 2.5) }])
    }

    // MARK: studying

    func applyLengths() { focus.study = Double(prefs.study) * 60; focus.short = Double(prefs.short) * 60; focus.long = Double(prefs.long) * 60 }
    func startStudy() {
        applyLengths(); focus.start(Date()); chatter = Date() + Double.random(in: 200...420)
        let sit: () -> Void = { [weak self] in guard let self else { return }; let a = Desktop.screen(at: self.feet).visibleFrame, half = 340 * self.scale; self.feet.x = min(max(self.feet.x, a.minX + half), a.maxX - half)
            self.painter.facing = -1; self.painter.stance = .sit; self.painter.deskIn = true; self.goal = nil; self.wait = 200
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in MainActor.assumeIsolated { guard let self, self.study else { return }; self.painter.stance = .desk; self.say(Lines.start) } } }
        cheekyRun += 1; goal = nil; if ledge.window != nil || leap != nil || falling { look(); leap = nil; falling = false; crouch = 0; jump(to: ledges[0], at: feet.x, then: sit) } else { sit() }
        changed?()
    }
    func pauseStudy() { focus.pause(Date()); changed?() }
    func endStudy() { focus.reset(); leaveDesk(); changed?() }
    private func leaveDesk() { painter.deskIn = false; painter.clock = ""; if painter.stance == .desk { painter.stance = .sit; wait = 40 } }
    static func text(_ t: TimeInterval) -> String { let s = Int(t.rounded(.up)); return String(format: "%d:%02d", s / 60, s % 60) }
    private func minute() {
        let now = Date()
        switch focus.tick(now) {
        case .studyDone?: painter.play(.bark, 26); if prefs.sound { Bark.play(volume: 0.5) }; say(Lines.done, 6)
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in MainActor.assumeIsolated { self?.leaveDesk(); self?.painter.play(.wag, 40); self?.say(Lines.rest, 5) } }; changed?()
        case .breakDone?: painter.play(.bark, 20); if prefs.sound { Bark.play(volume: 0.5) }; say(Lines.back, 6); changed?()
        case nil: break
        }
        if painter.deskVisible { painter.clock = focus.phase == .study || focus.phase == .paused ? Pet.text(focus.left(now)) : "" }
        if study { if ticks % 3 == 0, let n = watch.see(distraction()?.id, now: now), let d = distraction() { nudge(n, id: d.id) }; if now > chatter { chatter = now + Double.random(in: 300...700); if !bubble.visible { say(Lines.study) } } }
        if ticks % 6 == 0, focus.phase != .ready { changed?() }
        if study, ticks % 12 == 0 { windows = Desktop.windows() }
    }
}
