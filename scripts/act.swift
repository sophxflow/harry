// Only for filming and testing: moves the pointer and clicks like a person, finding things by the words on screen.
import AppKit
import Vision
func post(_ t: CGEventType, _ p: CGPoint, _ b: CGMouseButton = .left, _ n: Int64 = 1) { let e = CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: b)!; e.setIntegerValueField(.mouseEventClickState, value: n); e.post(tap: .cghidEventTap) }
func here() -> CGPoint { CGEvent(source: nil)!.location }
func glide(_ to: CGPoint, _ secs: Double = 0.9, _ type: CGEventType = .mouseMoved) { let a = here(), n = Int(secs * 60); for i in 1...n { let u = Double(i) / Double(n), e = u * u * (3 - 2 * u); post(type, CGPoint(x: a.x + (to.x - a.x) * e, y: a.y + (to.y - a.y) * e)); usleep(16000) } }
func find(_ text: String) -> CGPoint? {
    let f = "/tmp/look.png", p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); p.arguments = ["-x", f]; try? p.run(); p.waitUntilExit()
    guard let im = NSImage(contentsOfFile: f)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
    let r = VNRecognizeTextRequest(); r.recognitionLevel = .accurate; r.usesLanguageCorrection = false; try? VNImageRequestHandler(cgImage: im).perform([r])
    let s = NSScreen.screens[0].frame.size, all = (r.results ?? []).compactMap { o -> (String, CGRect)? in o.topCandidates(1).first.map { ($0.string, o.boundingBox) } }
    let hit = all.filter { $0.0.trimmingCharacters(in: .whitespaces) == text }.min { $0.1.minX < $1.1.minX } ?? all.filter { $0.0.contains(text) }.min { $0.0.count < $1.0.count }
    guard let h = hit else { print("not found:", text, "| seen:", all.map(\.0).joined(separator: " / ")); return nil }
    print("found", h.0); return CGPoint(x: h.1.midX * s.width, y: (1 - h.1.midY) * s.height)
}
let a = Array(CommandLine.arguments.dropFirst()); print("trusted", AXIsProcessTrusted())
switch a[0] {
case "pet", "menu":   // Harry tells the film crew where he is
    let v = (try! String(contentsOfFile: "/tmp/chest", encoding: .utf8)).split(separator: " ").map { Double($0)! }, p = CGPoint(x: v[0], y: v[1]); print("harry at", p, "pointer", here()); glide(p, 0.8); usleep(250000)
    let r = a[0] == "menu"; post(r ? .rightMouseDown : .leftMouseDown, p, r ? .right : .left); usleep(70000); post(r ? .rightMouseUp : .leftMouseUp, p, r ? .right : .left)
case "click": post(.leftMouseDown, here()); usleep(70000); post(.leftMouseUp, here())
case "right": post(.rightMouseDown, here(), .right); usleep(70000); post(.rightMouseUp, here(), .right)
case "escape": for d in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: d)?.post(tap: .cghidEventTap); usleep(40000) }
case "on", "twice", "hover": var q = find(a[1]); for _ in 0..<12 where q == nil { usleep(700000); q = find(a[1]) }; guard let p = q else { exit(1) }; glide(p); usleep(350000); if a[0] == "hover" { break }
    post(.leftMouseDown, p); usleep(60000); post(.leftMouseUp, p); if a[0] == "twice" { usleep(90000); post(.leftMouseDown, p, .left, 2); usleep(60000); post(.leftMouseUp, p, .left, 2) }
case "drag": guard let p = find(a[1]), let q = find(a[2]) else { exit(1) }; glide(p); usleep(300000); post(.leftMouseDown, p); usleep(400000); glide(q, 1.6, .leftMouseDragged); usleep(700000); post(.leftMouseUp, q)
default: break
}
usleep(60000)
