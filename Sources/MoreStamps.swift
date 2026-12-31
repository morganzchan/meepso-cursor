import AppKit

/// The pictures of the newer footprints and contrails, each a short list of flat shapes on a 64 by 64 square with y up.
enum MoreStamps {
    private struct Piece { var path: CGPath, hex: Int, line = 0.0, ink = true, alpha = 1.0 }
    private static func color(_ h: Int, _ a: Double = 1) -> CGColor { CGColor(srgbRed: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255, alpha: a) }

    /// A path in the letters SVG uses: M L Q C Z, all absolute.
    private static func path(_ t: String) -> CGPath {
        let p = CGMutablePath(), s = Scanner(string: t); s.charactersToBeSkipped = CharacterSet(charactersIn: " ,")
        var op: Character = "M"
        func n() -> Double { s.scanDouble() ?? 0 }
        func pt() -> CGPoint { let x = n(); return CGPoint(x: x, y: n()) }
        while !s.isAtEnd {
            if let c = s.scanCharacter(), c.isLetter { op = c } else { s.currentIndex = t.index(before: s.currentIndex) }
            switch op {
            case "M": p.move(to: pt()); op = "L"
            case "L": p.addLine(to: pt())
            case "Q": let c = pt(); p.addQuadCurve(to: pt(), control: c)
            case "C": let a = pt(), b = pt(); p.addCurve(to: pt(), control1: a, control2: b)
            case "Z": p.closeSubpath()
            default: return p
            }
        }
        return p
    }
    private static func dot(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: Int, _ ink: Bool = true, turn: Double = 0) -> Piece {
        var t = CGAffineTransform(translationX: x, y: y).rotated(by: turn * .pi / 180); return Piece(path: CGPath(ellipseIn: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), transform: &t), hex: c, ink: ink)
    }
    private static func bar(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ c: Int, _ ink: Bool = true, turn: Double = 0) -> Piece {
        var t = CGAffineTransform(translationX: x, y: y).rotated(by: turn * .pi / 180); return Piece(path: CGPath(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerWidth: min(r, w / 2), cornerHeight: min(r, h / 2), transform: &t), hex: c, ink: ink)
    }
    private static func cut(_ t: String, _ c: Int, _ ink: Bool = true) -> Piece { Piece(path: path(t), hex: c, ink: ink) }
    private static func line(_ t: String, _ w: Double, _ c: Int) -> Piece { Piece(path: path(t), hex: c, line: w, ink: false) }
    private static let ink = 0x3A2436, white = 0xFFFFFF

    /// Stripes that join up into a ribbon, from the bottom.
    static let ribbons: [Stamp: [Int]] = [.pastel: [0xC9B6FF, 0xA9D4FF, 0xB9F0D0, 0xFFF3B0, 0xFFD0A8, 0xFFB3CF], .galaxy: [0x1C1440, 0x3A2A80, 0x6B3FC0, 0xB45CE0, 0x6B3FC0, 0x2A1E60], .aurora: [0x1FA88F, 0x3FD99A, 0x9CF5B0, 0x6FE0E8, 0x7C8CF5, 0xA86BE8],
        .candyStripe: [0xE8364E, 0xFFFFFF, 0xE8364E, 0xFFFFFF, 0xE8364E, 0xFFFFFF], .lava: [0x4A1620, 0xC42A1E, 0xFF6A1E, 0xFFC93C, 0xFF6A1E, 0x7A1A20], .gold: [0xB87A1E, 0xE8B030, 0xFFD85A, 0xFFF4B8, 0xFFD040, 0xD09428],
        .ice: [0x6FB4F0, 0x9FD4FA, 0xD4F0FF, 0xFFFFFF, 0xC4E8FF, 0x84C4F5], .bumble: [0x33222E, 0xFFC93C, 0x33222E, 0xFFC93C, 0x33222E, 0xFFC93C], .ocean: [0x123C78, 0x1F62B0, 0x2F93D8, 0x5CC8E8, 0xA8ECF0, 0xF4FFFF]]
    static let puffs: [Stamp: [Int]] = [.smoke: [0x8A8794, 0x6A6676, 0x4A4658], .cottonCandy: [0xFFE3F0, 0xFFB8D6, 0xE89AD0]]

    /// False when it isn't one of these.
    static func draw(_ s: Stamp, _ c: CGContext, _ size: CGSize) -> Bool {
        if let r = ribbons[s] {
            let h = size.height / Double(r.count); for (n, x) in r.enumerated() { c.setFillColor(color(x)); c.fill(CGRect(x: 0, y: Double(n) * h, width: size.width, height: h + 0.5)) }
            if s == .galaxy { c.setFillColor(color(white)); for (x, y, d) in [(10.0, 20.0, 5.0), (30, 62, 6), (22, 40, 4), (40, 30, 5), (8, 72, 4)] { c.fillEllipse(in: CGRect(x: x, y: y, width: d, height: d)) } }
            return true
        }
        if let p = puffs[s] {
            let g = CGGradient(colorsSpace: nil, colors: [color(p[0]), color(p[1], 0.9), color(p[2], 0)] as CFArray, locations: [0, 0.6, 1])!
            c.drawRadialGradient(g, startCenter: CGPoint(x: 32, y: 32), startRadius: 0, endCenter: CGPoint(x: 32, y: 32), endRadius: 32, options: []); return true
        }
        let all = pieces(s); guard !all.isEmpty else { return false }
        let foot = feet.contains(s); c.setLineJoin(.round); c.setLineCap(.round)
        for p in all where p.ink { c.setLineWidth(foot ? 6 : 5); c.setStrokeColor(foot ? color(white, 0.8) : color(ink)); c.addPath(p.path); c.strokePath() }
        for p in all {
            c.addPath(p.path); if p.line > 0 { c.setLineWidth(p.line); c.setStrokeColor(color(p.hex, p.alpha)); c.strokePath() } else { c.setFillColor(color(p.hex, p.alpha)); c.fillPath() }
        }
        return true
    }
    private static let feet: Set<Stamp> = [.bunnyFoot, .bearFoot, .birdFoot, .elephantFoot, .bareFoot, .boot, .heel, .tire, .ski]

    private static func pieces(_ s: Stamp) -> [Piece] {
        switch s {
        // Feet: up is the way they are going
        case .bunnyFoot: let c = 0x9A7B6A; return [dot(20, 42, 13, 34, c), dot(44, 42, 13, 34, c), dot(27, 12, 11, 13, c), dot(39, 12, 11, 13, c)]
        case .bearFoot: let c = 0x5E4234; return [dot(32, 21, 40, 28, c), dot(10, 40, 10, 12, c), dot(21, 47, 10, 13, c), dot(32, 50, 10, 13, c), dot(43, 47, 10, 13, c), dot(54, 40, 10, 12, c)] + [(9, 51), (20, 59), (32, 61), (44, 59), (55, 51)].map { dot($0.0, $0.1, 4, 6, c) }
        case .birdFoot: return [line("M32 6 L32 58 M32 30 L10 50 M32 30 L54 50", 14, 0xFFFFFF), line("M32 6 L32 58 M32 30 L10 50 M32 30 L54 50", 7, 0xE08A2E)]
        case .elephantFoot: let c = 0x8A88A0; return [dot(32, 28, 46, 46, c), dot(14, 50, 12, 9, 0xD8D6E4), dot(32, 56, 13, 9, 0xD8D6E4), dot(50, 50, 12, 9, 0xD8D6E4)]
        case .bareFoot: let c = 0xE8A07C; return [cut("M22 10 C22 0 42 0 42 10 C42 22 52 30 48 42 C44 50 20 50 16 40 C14 30 22 24 22 10 Z", c), dot(16, 52, 10, 12, c), dot(27, 57, 8, 9, c), dot(36, 57, 7, 8, c), dot(44, 54, 6, 7, c), dot(51, 48, 6, 7, c)]
        case .boot: let c = 0x6E4A32; return [cut("M20 26 Q14 60 32 60 Q50 60 44 26 Z", c), bar(32, 11, 23, 16, 5, c)] + [34, 42, 50].map { bar(32, $0, 19, 3.5, 1, 0xE0C4A0, false) }
        case .heel: let c = 0xD9304E; return [cut("M32 62 Q12 50 22 30 Q32 22 42 30 Q52 50 32 62 Z", c), dot(32, 9, 9, 11, c), dot(28, 47, 6, 12, 0xFF9CB0, false)]
        case .tire: let c = 0x3A3845; return [15, 49].flatMap { x in [8, 24, 40, 56].map { bar(Double(x), Double($0), 17, 9, 2, c, turn: x == 15 ? 24 : -24) } }
        case .ski: return [bar(20, 32, 10, 58, 5, 0x5B8FE0), bar(44, 32, 10, 58, 5, 0x5B8FE0), bar(20, 32, 3, 46, 1, 0xCFE2FF, false), bar(44, 32, 3, 46, 1, 0xCFE2FF, false)]
        // Fruit and plants
        case .cherry: return [line("M20 20 Q24 46 42 56 M46 20 Q46 44 42 56", 9, ink), line("M20 20 Q24 46 42 56 M46 20 Q46 44 42 56", 4, 0x5C9A4C), dot(19, 17, 23, 23, 0xE0304A), dot(45, 17, 23, 23, 0xE0304A), cut("M42 56 Q54 64 60 54 Q50 48 42 56 Z", 0x6FBF5A), dot(15, 21, 6, 6, 0xFFB0BC, false), dot(41, 21, 6, 6, 0xFFB0BC, false)]
        case .strawberry: return [cut("M32 5 C6 20 4 46 18 48 Q32 52 46 48 C60 46 58 20 32 5 Z", 0xF0405A), cut("M32 44 L16 54 L26 54 L32 62 L38 54 L48 54 Z", 0x5CB85A)] + [(20, 36), (32, 38), (44, 36), (26, 25), (38, 25), (32, 14)].map { dot($0.0, $0.1, 3.5, 5, 0xFFE08A, false) }
        case .lemon: return [dot(32, 32, 52, 52, 0xFFD93D), dot(32, 32, 42, 42, 0xFFF9D0, false)] + (0..<6).map { n in let a = Double(n) * 60 * .pi / 180; return dot(32 + cos(a) * 12, 32 + sin(a) * 12, 15, 11, 0xFFE566, false, turn: Double(n) * 60) }
        case .watermelon: return [cut("M4 44 Q32 -16 60 44 Z", 0x3FA35B), cut("M10 44 Q32 -4 54 44 Z", 0xE6F8D0, false), cut("M14 44 Q32 4 50 44 Z", 0xF2485E, false)] + [(24, 36), (40, 36), (32, 28)].map { dot($0.0, $0.1, 4, 6, 0x33222E, false) }
        case .mushroom: return [bar(32, 17, 22, 26, 9, 0xFFF0DC), cut("M5 30 C5 68 59 68 59 30 Q32 22 5 30 Z", 0xE8404C), dot(20, 41, 11, 10, white, false), dot(38, 48, 12, 10, white, false), dot(47, 35, 8, 7, white, false)]
        case .clover: return [line("M32 30 Q32 14 42 5", 10, ink), line("M32 30 Q32 14 42 5", 5, 0x3F8A4A)] + [45, 135, 225, 315].map { d in let a = Double(d) * .pi / 180; return dot(32 + cos(a) * 14, 35 + sin(a) * 14, 23, 23, 0x5CBF5E) } + [dot(32, 35, 8, 8, 0x3F9A4E, false)]
        case .tulip: return [line("M32 34 L32 4", 10, ink), line("M32 34 L32 4", 5, 0x4F9A55), cut("M32 6 Q8 8 10 28 Q26 24 32 6 Z", 0x6FBF5A), cut("M16 58 Q10 28 32 26 Q54 28 48 58 L40 48 L32 60 L24 48 Z", 0xFF6F9C)]
        case .sunflower: return (0..<10).map { n in let a = Double(n) * 36 * .pi / 180; return dot(32 + cos(a) * 19, 32 + sin(a) * 19, 19, 12, 0xFFC93C, turn: Double(n) * 36) } + [dot(32, 32, 25, 25, 0x7A4A2E, false), dot(32, 32, 16, 16, 0x9A6440, false)]
        // Creatures
        case .butterfly: return [dot(17, 43, 27, 27, 0xFF9A3C, turn: 30), dot(47, 43, 27, 27, 0xFF9A3C, turn: -30), dot(20, 20, 21, 20, 0xFFB95C), dot(44, 20, 21, 20, 0xFFB95C), dot(17, 44, 11, 11, 0xFFE8B0, false), dot(47, 44, 11, 11, 0xFFE8B0, false), bar(32, 32, 6, 42, 3, 0x4A2F40, false)]
        case .ladybug: return [dot(32, 50, 24, 18, 0x33222E), dot(32, 28, 46, 44, 0xE8364E), bar(32, 28, 3.5, 42, 1, 0x33222E, false)] + [(20, 36), (44, 36), (21, 20), (43, 20)].map { dot($0.0, $0.1, 9, 9, 0x33222E, false) } + [dot(26, 53, 5, 5, white, false), dot(38, 53, 5, 5, white, false)]
        case .bee: return [dot(24, 47, 18, 25, 0xE4F4FF, turn: 24), dot(40, 47, 18, 25, 0xE4F4FF, turn: -24), dot(32, 27, 50, 34, 0xFFC93C), bar(25, 27, 7, 31, 2, 0x33222E, false), bar(39, 27, 7, 31, 2, 0x33222E, false), dot(50, 31, 5, 6, 0x33222E, false)]
        case .fish: return [cut("M44 32 L61 48 L57 32 L61 16 Z", 0xFF8A3C), dot(28, 32, 46, 34, 0xFF9F4A), cut("M30 48 Q36 60 44 52 Q42 46 36 44 Z", 0xFF8A3C), dot(16, 36, 7, 8, 0x33222E, false), line("M30 22 Q36 32 30 42", 3.5, 0xFFE0B0)]
        case .ghost: return [cut("M10 8 Q8 60 32 60 Q56 60 54 8 Q47 18 40 8 Q32 18 24 8 Q17 18 10 8 Z", 0xFBF8FF), dot(23, 38, 7, 10, 0x33222E, false), dot(41, 38, 7, 10, 0x33222E, false), dot(32, 27, 8, 7, 0x5A3A58, false), dot(16, 30, 7, 4, 0xFFB8CC, false), dot(48, 30, 7, 4, 0xFFB8CC, false)]
        case .skull: return [bar(32, 15, 28, 18, 5, 0xFFFDF6), dot(32, 37, 50, 42, 0xFFFDF6), dot(21, 34, 13, 14, 0x3A2A40, false), dot(43, 34, 13, 14, 0x3A2A40, false), cut("M32 28 L28 21 L36 21 Z", 0x3A2A40, false), line("M26 14 L26 8 M32 14 L32 8 M38 14 L38 8", 2.5, 0x3A2A40)]
        // Sky
        case .moon: return [cut("M42 60 C4 58 2 8 40 4 C24 18 26 46 42 60 Z", 0xFFE27A), dot(20, 38, 6, 6, 0xF2C552, false), dot(17, 26, 4, 4, 0xF2C552, false)]
        case .sun: return (0..<8).map { n in bar(32 + cos(Double(n) * .pi / 4) * 25, 32 + sin(Double(n) * .pi / 4) * 25, 11, 6, 3, 0xFFB02E, turn: Double(n) * 45) } + [dot(32, 32, 34, 34, 0xFFD53D), dot(26, 34, 4, 6, 0x4A2F20, false), dot(38, 34, 4, 6, 0x4A2F20, false), line("M27 27 Q32 22 37 27", 3, 0x4A2F20)]
        case .planet: return [dot(32, 32, 40, 40, 0xA87BF0), line("M16 40 Q32 34 50 40", 5, 0xC9A8FF), line("M4 22 Q32 14 60 44", 10, ink), line("M4 22 Q32 14 60 44", 5.5, 0xFFC96B)]
        // Treasure and sweets
        case .gem: return [cut("M16 54 L48 54 L61 38 L32 5 L3 38 Z", 0x5CD6F0), cut("M16 54 L22 38 L3 38 Z", 0x9CEBFA, false), cut("M48 54 L42 38 L61 38 Z", 0x3FB8E0, false), cut("M22 38 L42 38 L32 5 Z", 0x86E4F8, false), cut("M16 54 L48 54 L42 38 L22 38 Z", 0xD0F8FF, false)]
        case .crown: return [cut("M8 12 L4 50 L20 34 L32 58 L44 34 L60 50 L56 12 Z", 0xFFCB3C), bar(32, 14, 46, 9, 2, 0xF2A92E, false), dot(32, 25, 9, 9, 0xE8364E, false), dot(17, 24, 6, 6, 0x3C9CF0, false), dot(47, 24, 6, 6, 0x3C9CF0, false)]
        case .pumpkin: return [bar(33, 55, 8, 13, 3, 0x5C8A3C), dot(17, 28, 27, 40, 0xF28A2E), dot(47, 28, 27, 40, 0xF28A2E), dot(32, 28, 28, 44, 0xFF9F45), cut("M18 32 L25 42 L30 32 Z", 0x4A2230, false), cut("M34 32 L39 42 L46 32 Z", 0x4A2230, false), cut("M15 24 Q32 8 49 24 L41 20 L36 25 L30 19 L24 25 Z", 0x4A2230, false)]
        case .candy: return [cut("M20 32 L3 50 L5 32 L3 14 Z", 0xFF9CC2), cut("M44 32 L61 50 L59 32 L61 14 Z", 0xFF9CC2), dot(32, 32, 32, 32, 0xFF5B9C), line("M24 22 Q36 28 30 45 M36 19 Q46 28 40 43", 4.5, 0xFFFFFF)]
        case .donut: return [dot(32, 32, 54, 54, 0xE0A860), cut("M7 34 C6 66 58 66 57 34 C58 24 52 26 48 18 Q42 6 34 13 Q26 4 18 14 Q10 20 7 34 Z", 0xFF9CC8, false), dot(32, 33, 17, 17, ink, false), dot(32, 33, 13, 13, 0x7A5A70, false)] + [(16, 38, 0xFFFFFF, 30), (24, 50, 0x5BC0F0, -40), (42, 49, 0xFFE27A, 50), (49, 36, 0xFFFFFF, -20), (44, 21, 0x5BC0F0, 40), (21, 21, 0xFFE27A, -50)].map { bar($0.0, $0.1, 8, 3.5, 2, $0.2, false, turn: $0.3) }
        case .cookie: return [dot(32, 32, 54, 52, 0xD9A05C)] + [(20, 42, 10), (40, 46, 8), (46, 30, 10), (30, 28, 9), (18, 24, 7), (36, 14, 9)].map { dot($0.0, $0.1, $0.2, $0.2, 0x6E3E28, false) }
        case .cupcake: return [cut("M14 28 L20 5 L44 5 L50 28 Z", 0x7EC4F5), line("M25 8 L23 24 M32 8 L32 24 M39 8 L41 24", 3, 0xFFFFFF), dot(32, 30, 50, 20, 0xFFB3CF), dot(32, 40, 36, 19, 0xFFC4DA), dot(32, 49, 21, 15, 0xFFD6E6), dot(32, 58, 9, 9, 0xE8364E)]
        case .iceCream: return [cut("M16 32 L32 2 L48 32 Z", 0xE0A458), line("M24 28 L36 12 M40 28 L28 12", 2.5, 0xB87A3C), dot(32, 42, 40, 36, 0xFFB3CF), dot(32, 28, 40, 9, 0xFFB3CF, false), dot(24, 49, 9, 7, 0xFFE8F2, false)]
        // Bits and pieces
        case .shell: return [cut("M32 6 C-2 24 4 58 32 58 C60 58 66 24 32 6 Z", 0xFFC2B0), line("M32 12 L14 42 M32 12 L24 50 M32 12 L40 50 M32 12 L50 42", 3.5, 0xF28A80), bar(32, 8, 18, 9, 4, 0xF29A90)]
        case .bone: return [dot(14, 50, 16, 16, 0xFFFAEE), dot(22, 56, 14, 14, 0xFFFAEE), dot(42, 8, 14, 14, 0xFFFAEE), dot(50, 14, 16, 16, 0xFFFAEE), bar(32, 32, 14, 48, 3, 0xFFFAEE, turn: 38), dot(15, 50, 14, 14, 0xFFFAEE, false), dot(49, 14, 14, 14, 0xFFFAEE, false)]
        case .pixelHeart: return ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"].enumerated().flatMap { r, t in t.enumerated().compactMap { x, v in v == "1" ? bar(8 + Double(x) * 8, 52 - Double(r) * 8, 8.4, 8.4, 0, r == 1 && x == 1 ? 0xFFD0DA : 0xF0405A) : nil } }
        case .balloon: return [line("M32 14 Q26 8 32 2", 3, 0xFFFFFF), cut("M28 12 L36 12 L32 18 Z", 0xE0304A), dot(32, 38, 38, 44, 0xF0485E), dot(24, 46, 8, 13, 0xFFC0CC, false, turn: -20)]
        case .envelope: return [bar(32, 32, 54, 38, 5, 0xFFF8EA), line("M8 48 L32 28 L56 48", 4, 0xD8B898), dot(32, 28, 13, 13, 0xE8506A, false)]
        case .paperPlane: return [cut("M3 34 L61 58 L46 6 L32 22 Z", 0xFFFFFF), cut("M61 58 L32 22 L28 6 L23 27 Z", 0xC4D4EC), cut("M61 58 L23 27 L3 34 Z", 0xF2F7FF, false)]
        case .gift: return [bar(32, 24, 44, 36, 4, 0x6FCF97), bar(32, 42, 52, 12, 3, 0x7EDDA6), bar(32, 26, 9, 42, 0, 0xFF6F91, false), dot(22, 54, 17, 11, 0xFF6F91, turn: 20), dot(42, 54, 17, 11, 0xFF6F91, turn: -20), dot(32, 51, 8, 8, 0xFF9CB4, false)]
        default: return []
        }
    }
}
