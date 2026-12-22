import AppKit
import HarryCore

/// What Harry is allowed to know: where windows are and which app owns them. Never titles or contents.
@MainActor enum Desktop {
    static var topOfMain: CGFloat { NSScreen.screens.first?.frame.maxY ?? 0 }
    static func screen(at p: CGPoint) -> NSScreen {
        NSScreen.screens.first { $0.frame.insetBy(dx: -1, dy: -1).contains(p) } ?? NSScreen.main ?? NSScreen.screens[0]
    }
    private static func box(_ d: [String: Any], me: Int) -> WindowBox? {
        guard let layer = d[kCGWindowLayer as String] as? Int, layer == 0, let id = d[kCGWindowNumber as String] as? Int,
              let pid = d[kCGWindowOwnerPID as String] as? Int, pid != me, (d[kCGWindowAlpha as String] as? Double ?? 1) > 0.1,
              let b = d[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b as CFDictionary), r.width > 120, r.height > 60 else { return nil }
        return WindowBox(id: id, pid: pid, frame: CGRect(x: r.minX, y: topOfMain - r.maxY, width: r.width, height: r.height))
    }
    /// Front to back.
    static func windows() -> [WindowBox] {
        let me = Int(ProcessInfo.processInfo.processIdentifier)
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { box($0, me: me) }
    }
    static func secondsIdle() -> TimeInterval {
        [CGEventType.mouseMoved, .keyDown, .leftMouseDown, .scrollWheel].map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }.min() ?? 0
    }
}
