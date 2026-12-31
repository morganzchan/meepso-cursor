import AppKit

/// Works out what pointer the window underneath is asking for, from its picture, so the dot can show the same thing.
/// Needs no permissions: macOS tells every app which pointer is up.
enum Pointer {
    private static let grid = 20
    /// How solid the picture is in each square of a small grid. Works whatever size the pointer has been set to.
    private static func print(_ image: NSImage) -> [UInt8]? {
        // Always from its sharpest picture, so that thin ones compare the same at any size
        var out = [UInt8](repeating: 0, count: grid * grid)
        guard let sharp = image.representations.max(by: { $0.pixelsWide < $1.pixelsWide }), let im = sharp.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let ok = out.withUnsafeMutableBytes { b -> Bool in
            guard let c = CGContext(data: b.baseAddress, width: grid, height: grid, bitsPerComponent: 8, bytesPerRow: grid, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return false }
            c.interpolationQuality = .high; c.draw(im, in: CGRect(x: 0, y: 0, width: grid, height: grid)); return true
        }
        return ok ? out : nil
    }
    /// Every pointer it knows. The ones on window edges have no public name before macOS 15, so they are asked for politely and left out if missing.
    static let known: [(name: String, cursor: NSCursor, shape: DotShape)] = {
        let q = Double.pi / 4
        var all: [(String, NSCursor, DotShape)] = [("arrow", .arrow, .dot), ("cross", .crosshair, .dot), ("open hand", .openHand, .dot), ("closed hand", .closedHand, .dot), ("text", .iBeam, .text), ("link", .pointingHand, .link),
            ("left right", .resizeLeftRight, .resize(angle: 0, both: true)), ("up down", .resizeUpDown, .resize(angle: 2 * q, both: true)),
            ("right", .resizeRight, .resize(angle: 0, both: false)), ("up", .resizeUp, .resize(angle: 2 * q, both: false)), ("left", .resizeLeft, .resize(angle: 4 * q, both: false)), ("down", .resizeDown, .resize(angle: -2 * q, both: false))]
        for (n, turn, both) in [("EastWest", 0.0, true), ("NorthSouth", 2, true), ("NorthEastSouthWest", 1, true), ("NorthWestSouthEast", 3, true),
                                ("East", 0, false), ("NorthEast", 1, false), ("North", 2, false), ("NorthWest", 3, false), ("West", 4, false), ("SouthWest", -3, false), ("South", -2, false), ("SouthEast", -1, false)] {
            let s = NSSelectorFromString("_windowResize\(n)Cursor")
            if NSCursor.responds(to: s), let c = NSCursor.perform(s)?.takeUnretainedValue() as? NSCursor { all.append(("window " + n, c, .resize(angle: turn * q, both: both))) }
        }
        return all
    }()
    private static let prints: [([UInt8], DotShape)] = known.compactMap { k in print(k.cursor.image).map { ($0, k.shape) } }

    static func shape(of image: NSImage) -> DotShape {
        guard let p = print(image) else { return .dot }
        var best = DotShape.dot, least = 0.16
        for (q, s) in prints {
            var off = 0, all = 1
            for n in p.indices { off += abs(Int(p[n]) - Int(q[n])); all += max(Int(p[n]), Int(q[n])) }
            let d = Double(off) / Double(all); if d < least { least = d; best = s }
        }
        return best
    }
}
