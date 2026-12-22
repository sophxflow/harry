import AppKit

/// A small gruff "wuff-wuff", worked out in code so no recording is needed.
@MainActor enum Bark {
    private static let sound: NSSound? = NSSound(data: wav())
    static func play(volume: Float) { guard let s = sound else { return }; s.stop(); s.volume = volume; s.play() }
    private static func wav() -> Data {
        let rate = 22050.0, total = Int(rate * 0.62); var pcm = [Int16](repeating: 0, count: total), low = 0.0, phase = 0.0
        for start in [0.02, 0.33] {
            for i in 0..<Int(rate * 0.2) {
                let t = Double(i) / rate, k = t / 0.2, pitch = 330 * pow(0.45, k); phase += pitch / rate
                let env = min(1, t / 0.012) * pow(1 - k, 1.7), buzz = (phase.truncatingRemainder(dividingBy: 1) * 2 - 1) * 0.6 + Double.random(in: -1...1) * 0.4
                low += (buzz - low) * (0.34 - 0.2 * k)
                let n = Int(start * rate) + i; if n < total { pcm[n] = Int16(max(-1, min(1, low * env * 1.5)) * 30000) }
            }
        }
        var d = Data(); func u32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { d.append(contentsOf: $0) } }; func u16(_ v: Int) { withUnsafeBytes(of: UInt16(v).littleEndian) { d.append(contentsOf: $0) } }
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + total * 2); d.append(contentsOf: Array("WAVEfmt ".utf8)); u32(16); u16(1); u16(1); u32(Int(rate)); u32(Int(rate) * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(total * 2); pcm.withUnsafeBytes { d.append(contentsOf: $0) }
        return d
    }
}
