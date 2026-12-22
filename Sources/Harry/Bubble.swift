import SwiftUI

/// Cream paper with a slightly wobbly pencil edge.
struct Paper: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(); let k: CGFloat = 14, r = r.insetBy(dx: 2, dy: 2)
        p.move(to: CGPoint(x: r.minX + k, y: r.minY + 1))
        p.addQuadCurve(to: CGPoint(x: r.maxX - k, y: r.minY), control: CGPoint(x: r.midX, y: r.minY - 1.4))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + k), control: CGPoint(x: r.maxX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX - 1, y: r.maxY - k), control: CGPoint(x: r.maxX + 1.4, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.maxX - k, y: r.maxY), control: CGPoint(x: r.maxX - 1, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX + k, y: r.maxY - 1), control: CGPoint(x: r.midX, y: r.maxY + 1.2))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - k), control: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX + k, y: r.minY + 1), control: CGPoint(x: r.minX - 0.5, y: r.minY)); p.closeSubpath(); return p
    }
}
struct Reply: Identifiable { let id = UUID(); let title: String; let act: () -> Void }
struct BubbleView: View {
    let text: String, replies: [Reply]
    private let ink = Color(red: 0.27, green: 0.2, blue: 0.17), moss = Color(red: 0.36, green: 0.44, blue: 0.25)
    var body: some View {
        VStack(spacing: 8) {
            Text(text).font(.system(size: 13.5, weight: .medium, design: .rounded)).foregroundStyle(ink).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if !replies.isEmpty { VStack(spacing: 5) { ForEach(replies) { r in
                Button(action: r.act) { Text(r.title).font(.system(size: 12.5, weight: .semibold, design: .rounded)).foregroundStyle(moss).padding(.horizontal, 12).padding(.vertical, 5).frame(maxWidth: .infinity).background(Paper().stroke(moss.opacity(0.7), lineWidth: 1.2)).contentShape(Rectangle()) }.buttonStyle(.plain) } } }
        }
        .padding(.horizontal, 15).padding(.vertical, 10).frame(maxWidth: 230)
        .background(Paper().fill(Color(red: 1, green: 0.97, blue: 0.91))).overlay(Paper().stroke(Color(red: 0.36, green: 0.27, blue: 0.2), lineWidth: 1.5)).padding(3)
    }
}

@MainActor final class Bubble {
    private let panel: NSPanel, host = NSHostingController(rootView: BubbleView(text: "", replies: []))
    private var gone: Timer?
    var visible: Bool { panel.isVisible }
    init() {
        panel = Overlay.make(size: CGSize(width: 240, height: 60)); host.sizingOptions = []; panel.contentView = host.view; panel.ignoresMouseEvents = true
    }
    func say(_ text: String, for seconds: TimeInterval = 4, replies: [Reply] = []) {
        host.rootView = BubbleView(text: text, replies: replies); panel.ignoresMouseEvents = replies.isEmpty
        // Measured at its real width, so the panel is exactly as tall as the words. It stays invisible until it is above his head.
        let z = host.sizeThatFits(in: CGSize(width: 236, height: 600)); panel.setContentSize(CGSize(width: z.width.rounded(.up), height: z.height.rounded(.up))); panel.alphaValue = 0; panel.orderFrontRegardless()
        gone?.invalidate(); gone = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.hide() } }
    }
    func hide() { gone?.invalidate(); panel.orderOut(nil) }
    /// Sits above Harry's head, or beside him when there is no room.
    func follow(head: CGPoint, petWidth: CGFloat, on area: CGRect) {
        guard panel.isVisible else { return }
        let z = panel.frame.size; var o = CGPoint(x: head.x - z.width / 2, y: head.y + 4)
        if o.y + z.height > area.maxY { o.y = area.maxY - z.height; o.x = head.x + petWidth * 0.55; if o.x + z.width > area.maxX { o.x = head.x - petWidth * 0.55 - z.width } }
        o.x = min(max(o.x, area.minX + 4), area.maxX - z.width - 4); panel.setFrameOrigin(o); panel.alphaValue = 1
    }
}

@MainActor enum Overlay {
    /// A see-through panel above other windows, on every Space, that never takes the keyboard.
    static func make(size: CGSize) -> NSPanel {
        let p = NSPanel(contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.level = .statusBar; p.hidesOnDeactivate = false; p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]; p.becomesKeyOnlyIfNeeded = true; return p
    }
}
