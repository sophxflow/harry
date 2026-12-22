import AppKit

enum Stance: Equatable { case stand, walk, run, leap, sit, sleep, desk, held, cheeky }
enum Bit: Equatable { case none, blink, twitch, look, sniff, yawn, wag, bark, nod, page, puppy, scratchHead }

/// Everything about how Harry looks at this instant. Values drift towards their targets on soft springs.
@MainActor final class Painter {
    static let box = CGSize(width: 680, height: 500), margin: CGFloat = 26
    let art: Art
    var stance: Stance = .sit, bit: Bit = .none, bitTime = 0, bitLength = 0
    var facing: CGFloat = -1                       // -1 left, 1 right
    var gaze = CGPoint.zero                        // where he looks, -1...1, relative to the screen
    var stroke = 0, step = 0, caught = false, squash: CGFloat = 1, tilt: CGFloat = 0, deskIn = false, clock = "", rising = false
    private var frame = 0, boil = 0, blink = 30, springs: [String: (x: CGFloat, v: CGFloat)] = [:]
    init(art: Art) { self.art = art }

    func play(_ b: Bit, _ length: Int) { bit = b; bitTime = 0; bitLength = length }
    var deskVisible: Bool { deskIn || (springs["desk"]?.x ?? 900) < 860 }

    private func spring(_ n: String, _ target: CGFloat, _ k: CGFloat = 0.32, _ d: CGFloat = 0.56) -> CGFloat {
        var s = springs[n] ?? (target, 0); s.v = (s.v + (target - s.x) * k) * d; s.x += s.v; springs[n] = s; return s.x
    }
    private func speed(_ n: String) -> CGFloat { springs[n]?.v ?? 0 }

    private struct Look { var tilt: CGFloat = 0, dx: CGFloat = 0, dy: CGFloat = 0, eyes = "Open", open = false, brow: CGFloat = 0, near: CGFloat = 0, far: CGFloat = 0, tail: CGFloat = 0, blush: CGFloat = 0.5, ex: CGFloat = 0, ey: CGFloat = 0, pawL: CGFloat = 0, pawR: CGFloat = 0, body: CGFloat = 1 }
    private var now = Look()

    /// Advances one drawing. Called about twelve times a second.
    func advance() {
        frame += 1; if frame % 3 == 0 { boil += 1 }
        if bit != .none { bitTime += 1; if bitTime > bitLength { bit = .none } }
        blink -= 1; if blink < 0 { blink = Int.random(in: 30...80) }
        if stance == .walk { step += 1 } else if stance == .run { step += 2 }
        var l = Look(); let f = CGFloat(frame), u = bitLength > 0 ? CGFloat(bitTime) / CGFloat(bitLength) : 0, arc = sin(min(1, max(0, u)) * .pi)
        let toward = gaze.x * facing                             // positive: ahead of him
        l.tail = sin(f * 0.09) * 0.05; l.dx = toward * -4; l.dy = -gaze.y * 5; l.tilt = gaze.y * 0.06
        l.ex = -toward * 2; l.ey = -gaze.y * 1.6
        switch stance {
        case .walk: l.dy += sin(CGFloat(step) * .pi / 2) * 2; l.tail = sin(f * 0.8) * 0.12
        case .run: l.dy += sin(CGFloat(step) * .pi / 2) * 4; l.tilt += 0.05; l.near = 0.16; l.tail = -0.15 + sin(f * 1.2) * 0.1
        case .leap: l.tilt = rising ? 0.16 : -0.1; l.near = rising ? 0.3 : -0.35; l.eyes = "Happy"; l.open = true; l.tail = rising ? 0.25 : -0.3
        case .held: l.eyes = "Big"; l.near = -0.22; l.far = 0.22; l.brow = -5; l.tail = sin(f * 0.9) * 0.18
        case .desk: l.tilt -= 0.07; l.dy += 5; l.ey = 1.6; l.ex = -1; l.blush = 0.35
        case .cheeky: l.tail = caught ? 0.1 : sin(f * 1.6) * 0.3; l.eyes = caught ? "Big" : "Happy"; l.open = !caught; l.blush = 1; l.near = caught ? 0.25 : sin(f * 2.1) * 0.3; l.tilt = caught ? 0.12 : -0.05; l.brow = caught ? -6 : 0
        case .sleep: l.eyes = "Shut"; l.dy = sin(f * 0.11) * 1.6; l.tail = 0
        default: break
        }
        switch bit {
        case .twitch: l.near = bitTime % 4 < 2 ? -0.24 : 0.06
        case .look: l.ex = sin(u * .pi * 2) * 2.4; l.dx += sin(u * .pi * 2) * 5; l.brow = -2
        case .sniff: l.dy += (9 + sin(CGFloat(bitTime) * 2.2) * 2.6) * arc; l.tilt -= 0.16 * arc; l.dx -= 5 * arc
        case .yawn: l.tilt += 0.19 * arc; l.dy -= 7 * arc; l.eyes = u > 0.15 && u < 0.9 ? "Shut" : l.eyes; l.open = u > 0.2 && u < 0.8; l.near = 0.2 * arc; l.far = -0.2 * arc
        case .wag: l.tail = sin(f * 1.7) * 0.34; l.eyes = "Happy"; l.open = true; l.blush = 1; l.tilt += sin(f * 0.85) * 0.045 + 0.04; l.dx += sin(f * 0.85) * 2.4; l.body = 1 + sin(f * 1.7) * 0.014
        case .bark: let hit = bitTime % 7 < 3; l.open = hit; l.tilt += hit ? 0.15 : 0; l.dy -= hit ? 9 : 0; l.body = bitTime < 2 ? 0.91 : hit ? 1.06 : 0.97; l.near = -0.2; l.far = 0.2; l.eyes = "Big"; l.brow = -6
        case .nod: l.dy += sin(u * .pi * 4) * 4
        case .page: l.pawR = -15 * arc; l.ex += arc * 3
        case .puppy: l.eyes = "Big"; l.dy += 9 * arc; l.near = 0.3 * arc; l.far = -0.3 * arc; l.brow = -5 * arc; l.ey = -2; l.tail = sin(f * 0.5) * 0.12
        case .scratchHead: l.tilt = -0.16 * arc + sin(f * 2) * 0.03; l.eyes = "Happy"
        default: break
        }
        if blink < 2, l.eyes == "Open" { l.eyes = "Shut" }
        // Springs make ears and tail arrive late, overshoot a touch and settle.
        now = l
        now.tilt = spring("tilt", l.tilt); now.dx = spring("dx", l.dx); now.dy = spring("dy", l.dy, 0.4)
        now.body = spring("body", l.body * squash, 0.5, 0.5)
        now.near = spring("near", l.near - speed("tilt") * 2.2 + speed("dy") * 0.03, 0.42, 0.6); now.far = spring("far", l.far - speed("tilt") * 2.2 - speed("dy") * 0.03, 0.42, 0.6)
        now.tail = spring("tail", l.tail - speed("body") * 1.5, 0.55, 0.6); now.brow = spring("brow", l.brow, 0.45, 0.5); now.blush = spring("blush", l.blush, 0.2, 0.6)
        now.ex = spring("ex", l.ex, 0.5, 0.45); now.ey = spring("ey", l.ey, 0.5, 0.45); now.pawL = spring("pawL", l.pawL, 0.7, 0.5); now.pawR = spring("pawR", l.pawR, 0.7, 0.5)
        if springs["desk"] == nil { springs["desk"] = (900, 0) }
        _ = spring("desk", deskIn ? 0 : 900, 0.2, 0.62)
        _ = spring("lean", tilt, 0.4, 0.55)
    }

    private func about(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, turn: CGFloat = 0, sx: CGFloat = 1, sy: CGFloat = 1, _ draw: () -> Void) {
        c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: turn); c.scaleBy(x: sx, y: sy); c.translateBy(x: -x, y: -y); draw(); c.restoreGState()
    }

    /// Draws into a context measured in his own units, origin at the top left of `box`, y pointing down.
    func paint(_ c: CGContext) {
        c.saveGState(); c.translateBy(x: Painter.box.width / 2, y: Painter.box.height - Painter.margin); c.interpolationQuality = .high
        if stance == .desk || deskVisible { paintDesk(c) }
        else { c.scaleBy(x: -facing, y: 1); if stance == .sit || stance == .held { paintSit(c) } else { paintSide(c) } }
        c.restoreGState()
    }

    private func breathing() -> CGFloat { sin(CGFloat(frame) * (stance == .sleep ? 0.11 : 0.155)) }

    private func paintSide(_ c: CGContext) {
        c.translateBy(x: -157, y: -212); let sy = now.body, sx = 1 / sy.squareRoot(), lean = springs["lean"]?.x ?? 0
        if stance == .sleep {
            art.draw("sCast", c, boil: boil)
            art.draw("lieTail", c, boil: boil)
            about(c, 140, 214, sy: 1 + breathing() * 0.016) { art.draw("lieBody", c, boil: boil) }
            art.draw("liePaw", c, boil: boil); sideHead(c, x: -6, y: 146); return
        }
        if stance == .cheeky { paintCheeky(c); return }
        if stance != .leap { art.draw("sCast", c, boil: boil) }
        about(c, 157, 212, turn: lean, sx: sx, sy: sy) {
            let leg: (String, Bool) -> String = { [self] part, near in
                let side = near ? "Near" : "Far"
                switch stance { case .walk, .run: return "walk\(part)\(side)\((step % 8 + 8) % 8)"; case .leap: return "jump\(part)\(side)"; default: return "stand\(part)\(side)" }
            }
            let bob: CGFloat = stance == .walk || stance == .run ? -2.6 * cos(CGFloat(step) * .pi / 2) : breathing() * -1.2
            art.draw(leg("Front", false), c, boil: boil); art.draw(leg("Back", false), c, boil: boil)
            c.saveGState(); c.translateBy(x: 0, y: bob)
            about(c, 250, 50, turn: now.tail) { art.draw("sTail", c, boil: boil) }
            art.draw("sTorso", c, boil: boil); c.restoreGState()
            art.draw(leg("Back", true), c, boil: boil); art.draw(leg("Front", true), c, boil: boil)
            sideHead(c, x: 0, y: bob)
        }
    }
    /// Paws up on his stool, overexcited. Hind feet stay planted; the rest of him bounces and the stool rocks.
    private func paintCheeky(_ c: CGContext) {
        let t = caught ? 0 : sin(CGFloat(frame) * 2.1), push = t * 17
        art.draw("sCast", c, boil: boil)
        about(c, -25, 212, turn: -t * 0.05) { c.saveGState(); c.translateBy(x: -110 - push * 0.3, y: -418); c.scaleBy(x: 1, y: 1.5); art.draw("stool", c, boil: 0); c.restoreGState() }
        c.saveGState(); c.translateBy(x: -push * 0.35, y: 0); art.draw("standBackFar", c, boil: boil); c.restoreGState()
        about(c, 235, 112, turn: 0.34 - t * 0.075) {
            c.saveGState(); c.translateBy(x: -push, y: abs(t) * 4)
            art.draw("jumpFrontFar", c, boil: boil)
            about(c, 250, 50, turn: now.tail) { art.draw("sTail", c, boil: boil) }
            art.draw("sTorso", c, boil: boil); art.draw("jumpFrontNear", c, boil: boil); sideHead(c, x: 0, y: 0); c.restoreGState()
        }
        c.saveGState(); c.translateBy(x: -push * 0.35, y: 0); art.draw("standBackNear", c, boil: boil); c.restoreGState()
        if !caught, t < 0 {                                             // little pencil bounce marks behind him
            c.setStrokeColor(CGColor(red: 0.31, green: 0.26, blue: 0.25, alpha: 0.8)); c.setLineWidth(4); c.setLineCap(.round)
            for k in 0..<3 { let x = 300 + CGFloat(k) * 5, y = 78 + CGFloat(k) * 26; c.move(to: CGPoint(x: x, y: y)); c.addQuadCurve(to: CGPoint(x: x + 20, y: y + 5), control: CGPoint(x: x + 11, y: y - 3)) }
            c.strokePath()
        }
    }
    private func sideHead(_ c: CGContext, x: CGFloat, y: CGFloat) {
        c.saveGState(); c.translateBy(x: x + now.dx, y: y + now.dy)
        about(c, 40, 34, turn: now.tilt) {
            art.draw("sSkull", c, boil: boil); art.draw("sBlush", c, boil: 0, alpha: min(1, max(0, now.blush)))
            art.draw(now.open ? "sMouthOpen" : "sMouth", c, boil: boil); art.draw("sNose", c, boil: boil)
            c.saveGState(); c.translateBy(x: now.ex * 0.4, y: now.ey * 0.4)
            art.draw(now.eyes == "Shut" ? "sEyeShut" : now.eyes == "Happy" ? "sEyeHappy" : "sEye", c, boil: boil); c.restoreGState()
            c.saveGState(); c.translateBy(x: 0, y: now.brow); art.draw("sBrow", c, boil: boil); c.restoreGState()
            about(c, 42, -68, turn: now.near) { art.draw("sEar", c, boil: boil) }
        }
        c.restoreGState()
    }

    private func paintSit(_ c: CGContext) {
        c.scaleBy(x: 0.86, y: 0.86); c.translateBy(x: -46, y: -303)
        if stance != .held { art.draw("cast", c, boil: 0) }
        about(c, 40, stance == .held ? 60 : 301, turn: springs["lean"]?.x ?? 0) { sitting(c, legs: true) }
    }
    private func sitting(_ c: CGContext, legs: Bool) {
        let b = breathing(), sy = now.body, sx = 1 / sy.squareRoot(), S: CGFloat = 1.14, H: CGFloat = 1.026
        about(c, 46 * S, 301, sx: sx, sy: sy) {
            about(c, 122 * S, 250 * S, turn: now.tail) { art.draw("tail", c, boil: boil) }
            if legs { art.draw("farLeg", c, boil: boil) }
            about(c, 40 * S, 301, sx: 1 - b * 0.003, sy: 1 + b * 0.009) { art.draw("torso", c, boil: boil) }
            art.draw("haunch", c, boil: boil); if legs { art.draw("nearLeg", c, boil: boil) }
            c.saveGState(); c.translateBy(x: now.dx, y: now.dy + 9 - b * 1.9)
            about(c, 12, 62, turn: now.tilt) {
                about(c, -66 * H, -74 * H, turn: now.far) { art.draw("farEar", c, boil: boil) }
                art.draw("skull", c, boil: boil); art.draw("blush", c, boil: 0, alpha: min(1, max(0, now.blush)))
                c.saveGState(); c.translateBy(x: now.ex * 0.55, y: now.ey * 0.4)
                art.draw(now.open ? "mOpen" : now.eyes == "Big" ? "mSmall" : "mSoft", c, boil: boil); art.draw("nose", c, boil: boil); c.restoreGState()
                c.saveGState(); c.translateBy(x: now.ex * 0.8, y: now.ey); art.draw("e\(now.eyes)", c, boil: boil); c.restoreGState()
                c.saveGState(); c.translateBy(x: now.ex * 0.3, y: now.brow); art.draw("browF", c, boil: boil); art.draw("browN", c, boil: boil); c.restoreGState()
                if !legs { art.draw("glasses", c, boil: boil) }
                about(c, 66 * H, -82 * H, turn: now.near) { art.draw("nearEar", c, boil: boil) }
            }
            c.restoreGState()
        }
    }

    private func paintDesk(_ c: CGContext) {
        let away = springs["desk"]?.x ?? 0, seated = stance == .desk
        c.scaleBy(x: 0.86, y: 0.86); c.translateBy(x: -50, y: -420)
        c.saveGState(); c.translateBy(x: away, y: 0); art.draw("stool", c, boil: 0); c.restoreGState()
        c.saveGState(); c.translateBy(x: 4, y: seated ? 38 : 117); sitting(c, legs: !seated); c.restoreGState()
        c.saveGState(); c.translateBy(x: away, y: 0); art.draw("desk", c, boil: boil); art.draw("lamp", c, boil: 0); steam(c)
        if !clock.isEmpty { card(c) }
        c.restoreGState()
        if seated {
            c.saveGState(); c.translateBy(x: 0, y: now.pawL); art.draw("pawL", c, boil: boil); c.restoreGState()
            c.saveGState(); c.translateBy(x: 0, y: now.pawR); art.draw("pawR", c, boil: boil); c.restoreGState()
        }
    }
    private func steam(_ c: CGContext) {
        c.setLineCap(.round)
        for (dx, h, p) in [(-6.0, 58.0, 0.0), (6.0, 78.0, 2.2)] { for (w, a) in [(9.0, 0.16), (4.0, 0.3)] {
            c.setStrokeColor(CGColor(red: 1, green: 0.98, blue: 0.93, alpha: a)); c.setLineWidth(w); c.beginPath()
            for i in 0...12 { let t = Double(i) / 12, q = CGPoint(x: -168 + dx + sin(t * 5.4 + p - Double(frame) * 0.22) * (3 + 9 * t), y: 152 - t * h); if i == 0 { c.move(to: q) } else { c.addLine(to: q) } }
            c.strokePath() } }
    }
    /// The time left, written on a cream card pinned to the desk drawer.
    private func card(_ c: CGContext) {
        let r = CGRect(x: -62, y: 240, width: 98, height: 50)
        c.setFillColor(CGColor(red: 0.98, green: 0.95, blue: 0.87, alpha: 1)); c.addPath(CGPath(roundedRect: r, cornerWidth: 9, cornerHeight: 8, transform: nil)); c.fillPath()
        let base = NSFont.systemFont(ofSize: 31, weight: .bold), font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 31) } ?? base
        let s = NSAttributedString(string: clock, attributes: [.font: font, .foregroundColor: NSColor(red: 0.27, green: 0.2, blue: 0.17, alpha: 1)]), z = s.size()
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: true)
        s.draw(at: CGPoint(x: r.midX - z.width / 2, y: r.midY - z.height / 2)); NSGraphicsContext.restoreGraphicsState()
    }
}
