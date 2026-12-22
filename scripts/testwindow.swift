// Only for the automatic test: a plain window that appears, slides about, and closes.
import AppKit
let app = NSApplication.shared; app.setActivationPolicy(.regular)
let w = NSWindow(contentRect: NSRect(x: 420, y: 260, width: 460, height: 130), styleMask: [.titled, .closable], backing: .buffered, defer: false)
w.title = "Something to stand on"; w.isReleasedWhenClosed = false; w.orderFrontRegardless()
var n = 0
Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
    n += 1; let t = Double(n) * 0.05
    if t > 13 && t < 16 { w.setFrameOrigin(NSPoint(x: w.frame.minX - 2.5, y: w.frame.minY + 1.2)) }
    if t > 19 { w.close(); exit(0) }
}
app.run()
