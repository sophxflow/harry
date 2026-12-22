import AppKit
import HarryCore

/// Preferences, kept only on this Mac.
@MainActor final class Settings {
    static let shared = Settings()
    private let d = UserDefaults.standard
    /// Suggestions only: they apply until you change an app yourself in the menu.
    static let suggested: Set<String> = ["com.hnc.Discord", "com.valvesoftware.steam", "com.apple.TV", "net.whatsapp.WhatsApp", "com.apple.MobileSMS", "ru.keepcoder.Telegram", "com.netflix.Netflix", "com.apple.games", "com.apple.Chess", "com.reddit.reddit", "com.burbn.instagram", "com.zhiliaoapp.musically"]
    init() { d.register(defaults: ["scale": 0.3, "sound": true, "volume": 0.5, "apps": true, "roam": true, "cheeky": true, "study": 25, "short": 5, "long": 15]) }
    var scale: CGFloat { get { d.double(forKey: "scale") } set { d.set(Double(newValue), forKey: "scale") } }
    var sound: Bool { get { d.bool(forKey: "sound") } set { d.set(newValue, forKey: "sound") } }
    var apps: Bool { get { d.bool(forKey: "apps") } set { d.set(newValue, forKey: "apps") } }
    var roam: Bool { get { d.bool(forKey: "roam") } set { d.set(newValue, forKey: "roam") } }
    var cheeky: Bool { get { d.bool(forKey: "cheeky") } set { d.set(newValue, forKey: "cheeky") } }
    var follow: Bool { get { d.bool(forKey: "follow") } set { d.set(newValue, forKey: "follow") } }
    var study: Int { get { max(1, d.integer(forKey: "study")) } set { d.set(newValue, forKey: "study") } }
    var short: Int { max(1, d.integer(forKey: "short")) }
    var long: Int { max(1, d.integer(forKey: "long")) }
    var place: CGPoint? {
        get { d.object(forKey: "x") == nil ? nil : CGPoint(x: d.double(forKey: "x"), y: d.double(forKey: "y")) }
        set { if let p = newValue { d.set(Double(p.x), forKey: "x"); d.set(Double(p.y), forKey: "y") } }
    }
    private var choices: [String: Bool] { get { d.dictionary(forKey: "distracting") as? [String: Bool] ?? [:] } set { d.set(newValue, forKey: "distracting") } }
    func distracting(_ id: String) -> Bool { choices[id] ?? Settings.suggested.contains(id) }
    func setDistracting(_ id: String, _ on: Bool) { choices[id] = on }
}
