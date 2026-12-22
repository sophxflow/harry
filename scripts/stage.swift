// Only for filming: wallpaper, plus a notes window that slides about once.
import AppKit
let app = NSApplication.shared; app.setActivationPolicy(.regular)
if CommandLine.arguments.count > 1, let s = NSScreen.main { try? NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: CommandLine.arguments[1]), for: s, options: [:]) }
if CommandLine.arguments.count > 2 {
    let f = NSScreen.main!.visibleFrame, start = Date()
    let w = NSWindow(contentRect: NSRect(x: f.midX - 130, y: f.minY + 190, width: 560, height: 230), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
    w.title = "Biology notes"; w.isReleasedWhenClosed = false; w.backgroundColor = .textBackgroundColor
    let t = NSTextField(wrappingLabelWithString: "Chapter 4: Cells\n\nMitochondria release energy through respiration.\nRibosomes build proteins from amino acids.\nThe membrane controls what goes in and out.\n\nTo do: draw the diagram, then test myself."); t.font = .systemFont(ofSize: 17); t.frame = NSRect(x: 26, y: 14, width: 510, height: 200); w.contentView?.addSubview(t)
    w.orderFrontRegardless()
    Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { _ in
        let s = Date().timeIntervalSince(start); if s > 20.5, s < 23.5 { w.setFrameOrigin(NSPoint(x: w.frame.minX - 2.4, y: w.frame.minY + 0.5)) }
    }
    app.run()
} else { RunLoop.main.run(until: Date() + 1) }
