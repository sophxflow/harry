import Foundation

public struct FocusTimer: Equatable {
    public enum Phase: Equatable { case ready, study, paused, shortBreak, longBreak }
    public enum Event: Equatable { case studyDone, breakDone }
    public private(set) var phase: Phase = .ready
    public private(set) var ends: Date?
    public private(set) var held: TimeInterval = 0
    public private(set) var sessions = 0
    public var study: TimeInterval, short: TimeInterval, long: TimeInterval, longEvery: Int
    public init(study: TimeInterval = 1500, short: TimeInterval = 300, long: TimeInterval = 900, longEvery: Int = 4) {
        self.study = study; self.short = short; self.long = long; self.longEvery = max(1, longEvery)
    }
    public mutating func start(_ now: Date) { ends = now.addingTimeInterval(phase == .paused ? held : study); phase = .study }
    public mutating func pause(_ now: Date) { guard phase == .study else { return }; held = left(now); phase = .paused; ends = nil }
    public mutating func reset() { phase = .ready; ends = nil; held = 0 }
    public func left(_ now: Date) -> TimeInterval {
        if phase == .paused { return held }
        return ends.map { max(0, $0.timeIntervalSince(now)) } ?? study
    }
    public mutating func tick(_ now: Date) -> Event? {
        guard let e = ends, now >= e else { return nil }
        if phase == .study {
            sessions += 1
            let isLong = sessions % longEvery == 0
            phase = isLong ? .longBreak : .shortBreak
            ends = now.addingTimeInterval(isLong ? long : short)
            return .studyDone
        }
        reset(); return .breakDone
    }
}

/// Decides when Harry may speak up about a distracting app, and how theatrically.
public struct Guard {
    public enum Nudge: Int { case bark, puppyEyes, flop }
    public var dwell: TimeInterval = 1, cooldown: TimeInterval = 60
    private var app: String?, since: Date?, last: [String: Date] = [:], level: [String: Int] = [:], passes: [String: Date] = [:]
    public init() {}
    public mutating func allow(_ id: String, until: Date) { passes[id] = until }
    /// Call regularly with the distracting app in use, or nil when there is none.
    public mutating func see(_ id: String?, now: Date) -> Nudge? {
        guard let id else { app = nil; since = nil; return nil }
        if app != id { app = id; since = now }
        if let p = passes[id], now < p { return nil }
        guard let s = since, now.timeIntervalSince(s) >= dwell else { return nil }
        if let l = last[id] {
            if now.timeIntervalSince(l) < cooldown { return nil }
            if s > l { level[id] = 0 }               // he left and came back: begin again with a bark
        }
        let n = level[id] ?? 0
        last[id] = now; level[id] = min(2, n + 1)
        return Nudge(rawValue: n)
    }
}
