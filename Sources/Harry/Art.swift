import AppKit
import ImageIO

/// The painted layers. Any of them can be replaced by a PNG of the same name in the Artwork folder.
@MainActor final class Art {
    struct Piece { let image: CGImage; let rect: CGRect }
    private var pieces: [String: [Piece]] = [:]
    static let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Harry/Artwork")

    init() {
        try? FileManager.default.createDirectory(at: Art.folder, withIntermediateDirectories: true)
        guard let res = Bundle.main.resourceURL, let data = try? Data(contentsOf: res.appendingPathComponent("layout.json")),
              let layout = try? JSONDecoder().decode([String: [[Double]]].self, from: data) else { NSLog("Harry: artwork missing"); return }
        for (name, frames) in layout {
            pieces[name] = frames.enumerated().compactMap { i, r in
                let file = "\(name)_\(i).png", mine = Art.folder.appendingPathComponent(file)
                guard let img = Art.load(mine) ?? Art.load(res.appendingPathComponent("Art/\(file)")) else { return nil }
                return Piece(image: img, rect: CGRect(x: r[0], y: r[1], width: r[2], height: r[3]))
            }
        }
    }
    var isReady: Bool { !pieces.isEmpty }
    private static func load(_ url: URL) -> CGImage? {
        guard let s = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(s, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
    }
    /// Draws a layer in a context whose y axis points down. `boil` picks one of the slightly re-traced versions.
    func draw(_ name: String, _ c: CGContext, boil: Int, alpha: CGFloat = 1) {
        guard let p = pieces[name], !p.isEmpty else { return }
        let q = p[boil % p.count]
        c.saveGState(); c.setAlpha(alpha); c.translateBy(x: q.rect.minX, y: q.rect.maxY); c.scaleBy(x: 1, y: -1)
        c.draw(q.image, in: CGRect(origin: .zero, size: q.rect.size)); c.restoreGState()
    }
}
