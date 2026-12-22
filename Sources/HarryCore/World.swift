import CoreGraphics

/// A window as Harry sees it: only an id, an owner and a rectangle. y grows upwards.
public struct WindowBox: Equatable {
    public var id: Int, pid: Int, frame: CGRect
    public init(id: Int, pid: Int, frame: CGRect) { self.id = id; self.pid = pid; self.frame = frame }
}

/// Something flat he can stand on. `window` is nil for the bottom of the screen.
public struct Ledge: Equatable {
    public var window: Int?, x0: CGFloat, x1: CGFloat, y: CGFloat
    public init(window: Int?, x0: CGFloat, x1: CGFloat, y: CGFloat) { self.window = window; self.x0 = x0; self.x1 = x1; self.y = y }
    public var width: CGFloat { x1 - x0 }
    public func holds(_ x: CGFloat) -> Bool { x >= x0 && x <= x1 }
}

public enum World {
    /// The parts of each window's top edge that are really visible. `windows` runs front to back.
    public static func ledges(windows: [WindowBox], floor: CGRect, petHeight: CGFloat, minWidth: CGFloat) -> [Ledge] {
        var out = [Ledge(window: nil, x0: floor.minX, x1: floor.maxX, y: floor.minY)]
        for (i, w) in windows.enumerated() {
            let y = w.frame.maxY
            guard y > floor.minY + 20, y + petHeight * 0.8 < floor.maxY else { continue }
            var spans = [(max(w.frame.minX, floor.minX), min(w.frame.maxX, floor.maxX))]
            for front in windows[..<i] where front.frame.minY < y + 6 && front.frame.maxY > y - 1 {
                spans = spans.flatMap { a, b -> [(CGFloat, CGFloat)] in
                    if front.frame.maxX <= a || front.frame.minX >= b { return [(a, b)] }
                    return [(a, min(b, front.frame.minX)), (max(a, front.frame.maxX), b)].filter { $0.1 > $0.0 }
                }
            }
            for s in spans where s.1 - s.0 >= minWidth { out.append(Ledge(window: w.id, x0: s.0, x1: s.1, y: y)) }
        }
        return out
    }

    /// The highest ledge passed while dropping from `from` to `to` at x.
    public static func landing(_ ledges: [Ledge], x: CGFloat, from: CGFloat, to: CGFloat) -> Ledge? {
        ledges.filter { $0.holds(x) && $0.y <= from + 0.5 && $0.y >= to }.max { $0.y < $1.y }
    }
}

/// One leap from ledge to ledge, worked out so that he lands exactly where he aimed.
public struct Leap {
    public static let gravity: CGFloat = 1500
    public let from: CGPoint, to: CGPoint, vx: CGFloat, vy: CGFloat, duration: CGFloat
    public init(from: CGPoint, to: CGPoint, clearance: CGFloat = 34) {
        let apex = max(from.y, to.y) + clearance, g = Leap.gravity
        let up = (2 * (apex - from.y) / g).squareRoot(), down = (2 * (apex - to.y) / g).squareRoot()
        self.from = from; self.to = to; duration = up + down; vy = g * up; vx = (to.x - from.x) / (up + down)
    }
    public func position(_ t: CGFloat) -> CGPoint {
        t >= duration ? to : CGPoint(x: from.x + vx * t, y: from.y + vy * t - Leap.gravity * t * t / 2)
    }
}
