import XCTest
@testable import HarryCore

final class CoreTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_000_000)
    func testStudyThenBreakThenReady() {
        var t = FocusTimer(study: 10, short: 5)
        t.start(t0)
        XCTAssertNil(t.tick(t0.addingTimeInterval(9)))
        XCTAssertEqual(t.tick(t0.addingTimeInterval(10)), .studyDone)
        XCTAssertEqual(t.phase, .shortBreak)
        XCTAssertEqual(t.tick(t0.addingTimeInterval(15)), .breakDone)
        XCTAssertEqual(t.phase, .ready)
    }
    func testPauseKeepsTheRemainder() {
        var t = FocusTimer(study: 100)
        t.start(t0); t.pause(t0.addingTimeInterval(40))
        XCTAssertEqual(t.left(t0.addingTimeInterval(900)), 60)
        t.start(t0.addingTimeInterval(1000))
        XCTAssertEqual(t.left(t0.addingTimeInterval(1000)), 60)
    }
    func testFourthBreakIsLong() {
        var t = FocusTimer(study: 1, short: 1, long: 9), now = t0
        for i in 1...4 { t.start(now); now += 1; XCTAssertEqual(t.tick(now), .studyDone); XCTAssertEqual(t.phase, i == 4 ? .longBreak : .shortBreak); if i < 4 { now += 1; _ = t.tick(now) } }
    }
    func testGuardWaitsCoolsDownAndEscalates() {
        var g = Guard()
        XCTAssertNil(g.see("a", now: t0))
        XCTAssertEqual(g.see("a", now: t0 + 1), .bark)
        XCTAssertNil(g.see("a", now: t0 + 60))
        XCTAssertEqual(g.see("a", now: t0 + 61), .puppyEyes)
        XCTAssertEqual(g.see("a", now: t0 + 122), .flop)
        _ = g.see(nil, now: t0 + 130)
        XCTAssertNil(g.see("a", now: t0 + 200))
        XCTAssertEqual(g.see("a", now: t0 + 201), .bark)
    }
    func testCooldownIsPerApp() {
        var g = Guard()
        _ = g.see("a", now: t0); XCTAssertEqual(g.see("a", now: t0 + 1), .bark)
        _ = g.see("b", now: t0 + 2); XCTAssertEqual(g.see("b", now: t0 + 3), .bark)
    }
    func testPassSilencesUntilItEnds() {
        var g = Guard(); g.allow("a", until: t0 + 300)
        _ = g.see("a", now: t0); XCTAssertNil(g.see("a", now: t0 + 299)); XCTAssertEqual(g.see("a", now: t0 + 300), .bark)
    }
    func testCoveredWindowTopIsNotALedge() {
        let floor = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let front = WindowBox(id: 1, pid: 1, frame: CGRect(x: 300, y: 100, width: 200, height: 500))
        let back = WindowBox(id: 2, pid: 2, frame: CGRect(x: 100, y: 100, width: 700, height: 300))
        let l = World.ledges(windows: [front, back], floor: floor, petHeight: 90, minWidth: 60).filter { $0.window == 2 }
        XCTAssertEqual(l.map { [$0.x0, $0.x1] }, [[100, 300], [500, 800]])
    }
    func testLandsOnTheFirstLedgeBelow() {
        let ls = [Ledge(window: nil, x0: 0, x1: 900, y: 0), Ledge(window: 7, x0: 100, x1: 400, y: 300)]
        XCTAssertEqual(World.landing(ls, x: 200, from: 310, to: 290)?.window, 7)
        XCTAssertNil(World.landing(ls, x: 600, from: 310, to: 290))
    }
    func testLeapArrives() {
        let l = Leap(from: CGPoint(x: 0, y: 0), to: CGPoint(x: 200, y: 260))
        let p = l.position(l.duration * 0.9999)
        XCTAssertEqual(p.x, 200, accuracy: 0.5); XCTAssertEqual(p.y, 260, accuracy: 0.5)
        XCTAssertGreaterThan(l.position(l.duration * 0.6).y, 200)
    }
}
