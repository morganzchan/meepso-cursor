import AppKit

/// What stands in for the pointer: a shape in any color, or a little picture.
enum DotLook: String, CaseIterable {
    case circle, ring, square, diamond, triangle, hexagon, star, heart, flower, plus
    case pill, pentagon, octagon, semicircle, crescent, teardrop, cloud, bolt, chevron, cross, sparkle, sixPointStar, burst, gear, leaf, clover, paw, fish, kitty, bunny
    case bear, butterfly, bone, crown, house, tree, apple, bell, kite, trapezoid, hourglass, shield, ghost, spade, club, snowflake, flame, squircle, target, musicNote
    // Icons from here on
    case strawberry, cherries, orange, watermelon, donut, cookie, egg, mushroom, daisy, sun, moon, planet, bee, ladybug, smiley
    case avocado, banana, bubbleTea, burger, cactus, cake, candy, carrot, chick, coffee, crab, cupcake, frog, fries, gem, gift, goldfish, grapes, iceCream, kitten
    case lemon, lollipop, octopus, panda, peach, penguin, pineapple, pizza, puppy, rainbow, rocket, snowman, sushi, tulip, ufo

    static let shapes = allCases.filter { !$0.isIcon }.byName(\.title), icons = allCases.filter(\.isIcon).byName(\.title)
    private static let iconSet = Set(allCases.drop { $0 != .strawberry })
    var isIcon: Bool { DotLook.iconSet.contains(self) }
    /// `iceCream` is "Ice cream".
    var title: String {
        if self == .ufo { return "UFO" }; if self == .sixPointStar { return "Six-point star" }
        let words = rawValue.reduce("") { $0 + ($1.isUppercase ? " " + $1.lowercased() : String($1)) }; return words.prefix(1).uppercased() + words.dropFirst()
    }
    /// How much wider than the plain dot it is drawn, so that it looks about as big and can be made out.
    var scale: Double {
        if isIcon { return 2 }
        switch self {
        case .circle: return 1
        case .square: return 0.95
        case .squircle: return 1.05
        case .ring, .hexagon, .octagon, .pentagon: return 1.15
        case .star, .heart, .flower, .plus, .diamond, .triangle, .pill, .cross, .trapezoid, .crescent, .target: return 1.4
        case .teardrop, .semicircle, .shield, .chevron, .sixPointStar, .burst, .hourglass, .cloud, .bolt, .apple, .flame: return 1.55
        default: return 1.75      // the ones with more to make out
        }
    }

    static let colors: [(name: String, hex: Int)] = [("White", 0xFFFFFF), ("Gray", 0x9AA0AA), ("Black", 0x16161A), ("Red", 0xF0424E), ("Orange", 0xFF8A2E), ("Yellow", 0xFFD93D), ("Lime", 0xB4E33D), ("Green", 0x3DB85C),
        ("Mint", 0x7FE3C4), ("Sky", 0x6CC8FF), ("Blue", 0x2F6BFF), ("Purple", 0x8E5BF0), ("Lilac", 0xCDB4FF), ("Pink", 0xFFA6CB), ("Hot pink", 0xFF3D94)]
    static func color(_ hex: Int, _ a: Double = 1) -> CGColor { CGColor(srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: a) }
    /// The thin border: black, or white round a color too dark for black to show.
    static func edge(_ hex: Int) -> CGColor { 0.3 * Double(hex >> 16 & 255) + 0.59 * Double(hex >> 8 & 255) + 0.11 * Double(hex & 255) < 60 ? .white : .black }

    /// The outline of a shape for a dot of size `d`, around the exact spot it points at.
    func path(_ d: Double) -> CGPath {
        let w = d * scale, r = w / 2, p = CGMutablePath()
        func round(_ x: Double, _ y: Double, _ r: Double) -> CGPath { CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2), transform: nil) }
        func points(_ n: Int, _ r: (Int) -> Double, from a: Double = .pi / 2) { p.addLines(between: (0..<n).map { let t = a + Double($0) / Double(n) * 2 * .pi; return CGPoint(x: cos(t) * r($0), y: sin(t) * r($0)) }); p.closeSubpath() }
        switch self {
        case .ring: p.addPath(round(0, 0, r)); p.addPath(round(0, 0, r * 0.45))
        case .square: return CGPath(roundedRect: CGRect(x: -r, y: -r, width: w, height: w), cornerWidth: w * 0.2, cornerHeight: w * 0.2, transform: nil)
        case .diamond: points(4) { _ in r }
        case .triangle: points(3) { _ in r }
        case .hexagon: points(6) { _ in r }
        case .star: points(10) { $0 % 2 == 0 ? r * 1.05 : r * 0.5 }
        case .heart:
            p.move(to: CGPoint(x: 0, y: -r * 0.9)); p.addCurve(to: CGPoint(x: 0, y: r * 0.5), control1: CGPoint(x: -r * 1.75, y: r * 0.25), control2: CGPoint(x: -r * 0.6, y: r * 1.4))
            p.addCurve(to: CGPoint(x: 0, y: -r * 0.9), control1: CGPoint(x: r * 0.6, y: r * 1.4), control2: CGPoint(x: r * 1.75, y: r * 0.25)); p.closeSubpath()
        case .flower: return (0..<5).reduce(round(0, 0, r * 0.5)) { let t = Double($1) / 5 * 2 * .pi + .pi / 2; return $0.union(round(cos(t) * r * 0.56, sin(t) * r * 0.56, r * 0.42)) }
        case .plus:
            let a = CGPath(roundedRect: CGRect(x: -r * 0.9, y: -r * 0.3, width: r * 1.8, height: r * 0.6), cornerWidth: r * 0.14, cornerHeight: r * 0.14, transform: nil)
            var turn = CGAffineTransform(rotationAngle: .pi / 2); return a.union(a.copy(using: &turn)!)
        case .circle: return round(0, 0, r)
        default: return fitted(w)
        }
        return p
    }

    /// A picture of it for the window: shapes in the color, icons as they are.
    func picture(_ hex: Int) -> CGImage {
        if isIcon { return icon }
        if hex != DotLook.drawnIn { DotLook.drawnIn = hex; DotLook.drawn = [:] }; if let i = DotLook.drawn[self] { return i }
        let c = DotLook.canvas(); c.translateBy(x: 128, y: 128); c.setLineJoin(.round); c.setLineWidth(12)
        let p = path(190 / scale); c.addPath(p); c.setFillColor(DotLook.color(hex)); c.fillPath(using: .evenOdd); c.addPath(p); c.setStrokeColor(DotLook.edge(hex)); c.strokePath()
        let i = c.makeImage()!; DotLook.drawn[self] = i; return i
    }
    private static func canvas() -> CGContext { CGContext(data: nil, width: 256, height: 256, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)! }

    private static var cache: [DotLook: CGImage] = [:], drawn: [DotLook: CGImage] = [:], drawnIn = -1
    var icon: CGImage {
        if let i = DotLook.cache[self] { return i }
        let c = DotLook.canvas(); Pen(c: c).draw(self); let i = c.makeImage()!; DotLook.cache[self] = i; return i
    }
}

/// Icons are drawn boldly, because they are seen about 24 points wide.
struct Pen {
    let c: CGContext, dark = DotLook.color(0x4A1A40), thick = 17.0
    func rgb(_ hex: Int, _ a: Double) -> CGColor { DotLook.color(hex, a) }
    func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGPath { CGPath(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), transform: nil) }
    func fill(_ p: CGPath, _ hex: Int, _ a: Double = 1) { c.setFillColor(rgb(hex, a)); c.addPath(p); c.fillPath() }
    func line(_ p: CGPath, _ col: CGColor, _ width: Double) { c.setLineCap(.round); c.setLineJoin(.round); c.setLineWidth(width); c.setStrokeColor(col); c.addPath(p); c.strokePath() }
    func inside(_ p: CGPath, _ draw: () -> Void) { c.saveGState(); c.addPath(p); c.clip(); draw(); c.restoreGState() }
    func curve(_ a: (Double, Double), _ b: (Double, Double), _ k: (Double, Double)) -> CGPath { let p = CGMutablePath(); p.move(to: CGPoint(x: a.0, y: a.1)); p.addQuadCurve(to: CGPoint(x: b.0, y: b.1), control: CGPoint(x: k.0, y: k.1)); return p }
    func turned(_ p: CGPath, _ a: Double, about x: Double, _ y: Double) -> CGPath { var t = CGAffineTransform(translationX: x, y: y).rotated(by: a).translatedBy(x: -x, y: -y); return p.copy(using: &t)! }
    /// Outline behind, color in front, so the outline is only ever outside.
    func solid(_ p: CGPath, _ hex: Int) { line(p, dark, thick * 1.5); fill(p, hex) }
    func face(_ x: Double, _ y: Double, _ gap: Double, _ s: Double) {
        for d in [-1.0, 1] { c.setFillColor(dark); c.addPath(oval(x + d * gap, y, 20 * s, 28 * s)); c.fillPath() }
        line(curve((x - 20 * s, y - 20 * s), (x + 20 * s, y - 20 * s), (x, y - 46 * s)), dark, 10 * s)
    }

    func draw(_ look: DotLook) {
        switch look {
        case .strawberry:
            let b = CGMutablePath(); b.move(to: CGPoint(x: 128, y: 20)); b.addCurve(to: CGPoint(x: 128, y: 190), control1: CGPoint(x: 40, y: 50), control2: CGPoint(x: -20, y: 212)); b.addCurve(to: CGPoint(x: 128, y: 20), control1: CGPoint(x: 276, y: 212), control2: CGPoint(x: 216, y: 50)); b.closeSubpath()
            solid(b, 0xF23B4C); inside(b) { fill(oval(82, 146, 60, 70), 0xFF7A80) }
            for (x, y) in [(88.0, 122.0), (128, 142), (168, 122), (108, 82), (148, 82), (128, 48), (196, 150), (60, 156)] { fill(oval(x, y, 13, 20), 0xFFE58A) }
            let leaves = [-1.15, -0.55, 0, 0.55, 1.15].reduce(oval(128, 190, 50, 34)) { $0.union(turned(oval(128, 160, 34, 74), $1, about: 128, 196)) }
            line(leaves, dark, thick); fill(leaves, 0x55B84F); line(curve((128, 196), (142, 236), (128, 220)), dark, 28); line(curve((128, 196), (142, 236), (128, 220)), rgb(0x55B84F, 1), 13)
        case .cherries:
            for a in [curve((76, 80), (150, 232), (84, 180)), curve((184, 70), (150, 232), (184, 170))] { line(a, dark, 27); line(a, rgb(0x55A84F, 1), 11) }
            let l = turned(oval(196, 214, 92, 46), -0.25, about: 196, 214); solid(l, 0x6CCB5F)
            for (x, y) in [(74.0, 76.0), (182, 68)] { solid(oval(x, y, 100, 98), 0xE8283F); fill(oval(x - 20, y + 20, 28, 24), 0xFFB0B5) }
        case .orange:
            solid(oval(128, 112, 194, 186), 0xFF9327); fill(oval(84, 150, 48, 36), 0xFFC274); for (x, y) in [(150.0, 90.0), (180, 124), (120, 60), (100, 100)] { fill(oval(x, y, 11, 11), 0xE87410) }
            solid(turned(oval(164, 218, 90, 42), 0.3, about: 164, 218), 0x5DBE55); line(curve((124, 196), (122, 218), (124, 208)), dark, 18)
        case .watermelon:
            func half(_ r: Double) -> CGPath { let p = CGMutablePath(); p.addArc(center: CGPoint(x: 128, y: 188), radius: r, startAngle: .pi, endAngle: 0, clockwise: false); p.closeSubpath(); return turned(p, 0.32, about: 128, 128) }
            solid(half(112), 0x3FA653); fill(half(94), 0xE9F8C8); fill(half(80), 0xFF5468)
            for (x, y) in [(92.0, 140.0), (136, 158), (112, 100), (154, 112), (178, 164)] { c.setFillColor(dark); c.addPath(oval(x, y, 14, 22)); c.fillPath() }
        case .donut:
            let all = oval(128, 128, 214, 206); solid(all, 0xE3A55C)
            let ice = CGMutablePath(); for n in 0...90 { let a = Double(n) / 90 * 2 * .pi, k = 92 + 7 * sin(a * 7), q = CGPoint(x: 128 + cos(a) * k, y: 132 + sin(a) * k * 0.95); n == 0 ? ice.move(to: q) : ice.addLine(to: q) }; ice.closeSubpath()
            fill(ice, 0xFF8FC0); for (n, h) in [0xFFFFFF, 0xFFE15A, 0x6CC8FF, 0xFFFFFF, 0x9CEB7A, 0xFFE15A, 0x6CC8FF, 0xFFFFFF].enumerated() { let a = Double(n) / 8 * 2 * .pi + 0.2, x = 128 + cos(a) * 64, y = 132 + sin(a) * 62; line(curve((x - 8, y - 5), (x + 8, y + 5), (x, y)), rgb(h, 1), 13) }
            c.setBlendMode(.clear); fill(oval(128, 128, 56, 54), 0); c.setBlendMode(.normal); line(oval(128, 128, 62, 60), dark, 13)
        case .cookie:
            solid(oval(128, 128, 210, 206), 0xDDA05A); fill(oval(112, 144, 150, 140), 0xEBB873)
            for (x, y, s) in [(86.0, 168.0, 36.0), (150, 180, 30), (182, 124, 36), (112, 112, 32), (76, 100, 24), (142, 70, 36)] { fill(oval(x, y, s, s * 0.92), 0x5B2F22) }
        case .egg:
            let w = CGMutablePath(); for n in 0...90 { let a = Double(n) / 90 * 2 * .pi, k = 100 + 9 * sin(a * 3 + 0.5) + 6 * sin(a * 5), q = CGPoint(x: 128 + cos(a) * k, y: 126 + sin(a) * k * 0.93); n == 0 ? w.move(to: q) : w.addLine(to: q) }; w.closeSubpath()
            solid(w, 0xFFFFFF); fill(oval(132, 122, 100, 96), 0xF5A21B); fill(oval(132, 126, 90, 84), 0xFFC533); fill(oval(112, 146, 28, 20), 0xFFF0B0)
        case .mushroom:
            let stem = CGPath(roundedRect: CGRect(x: 86, y: 20, width: 84, height: 110), cornerWidth: 34, cornerHeight: 34, transform: nil); solid(stem, 0xFFF0DC)
            let cap = CGMutablePath(); cap.move(to: CGPoint(x: 22, y: 106)); cap.addCurve(to: CGPoint(x: 234, y: 106), control1: CGPoint(x: 20, y: 280), control2: CGPoint(x: 236, y: 280)); cap.addQuadCurve(to: CGPoint(x: 22, y: 106), control: CGPoint(x: 128, y: 78)); cap.closeSubpath()
            solid(cap, 0xEE3F4A); inside(cap) { for (x, y, s) in [(128.0, 182.0, 56.0), (64, 136, 42), (194, 138, 44)] { fill(oval(x, y, s, s * 0.9), 0xFFFFFF) } }; for d in [-1.0, 1] { c.setFillColor(dark); c.addPath(oval(128 + d * 17, 66, 13, 21)); c.fillPath() }
        case .daisy:
            let petals = (0..<8).map { turned(oval(128, 196, 58, 88), Double($0) / 8 * 2 * .pi, about: 128, 128) }; for p in petals { line(p, dark, thick * 1.4) }; for p in petals { fill(p, 0xFFFFFF); line(p, rgb(0xD9CBE8, 1), 4) }
            line(oval(128, 128, 78, 78), dark, 9); fill(oval(128, 128, 78, 78), 0xFFC933)
        case .sun:
            let rays = (0..<8).map { n -> CGPath in let p = CGMutablePath(); p.addLines(between: [CGPoint(x: 104, y: 190), CGPoint(x: 152, y: 190), CGPoint(x: 128, y: 238)]); p.closeSubpath(); return turned(p, Double(n) / 8 * 2 * .pi, about: 128, 128) }
            for p in rays { line(p, dark, thick * 1.5) }; for p in rays { fill(p, 0xFF9A2E) }; solid(oval(128, 128, 136, 136), 0xFFD23D); face(128, 138, 26, 0.9)
        case .moon:
            let m = oval(120, 128, 206, 206).subtracting(oval(178, 160, 168, 168)); solid(m, 0xFFE27A); inside(m) { for (x, y, s) in [(66.0, 110.0, 26.0), (104, 62, 32), (52, 150, 18)] { fill(oval(x, y, s, s), 0xF0BE4A) } }
        case .planet:
            let ring = turned(oval(128, 128, 236, 74), 0.35, about: 128, 128), ball = oval(128, 128, 144, 144)
            line(ring, dark, 42); line(ring, rgb(0xFFCF6B, 1), 17); solid(ball, 0x9B7BF2); inside(ball) { fill(turned(oval(128, 160, 180, 26), 0.35, about: 128, 128), 0xC2ABFF); fill(turned(oval(128, 92, 180, 18), 0.35, about: 128, 128), 0x7C5AD8) }
            c.saveGState(); c.addPath(turned(CGPath(rect: CGRect(x: -40, y: -80, width: 340, height: 208), transform: nil), 0.35, about: 128, 128)); c.clip(); line(ring, dark, 42); line(ring, rgb(0xFFCF6B, 1), 17); c.restoreGState()
        case .bee:
            for a in [-0.45, 0.45] { let w = turned(oval(128, 192, 66, 100), a, about: 128, 140); solid(w, 0xCFEFFF) }
            let b = oval(128, 96, 200, 140); solid(b, 0xFFCB2E); inside(b) { for x in [84.0, 134] { c.setFillColor(dark); c.addPath(CGPath(rect: CGRect(x: x - 14, y: 0, width: 28, height: 200), transform: nil)); c.fillPath() } }
            c.setFillColor(dark); c.addPath(oval(186, 108, 20, 28)); c.fillPath(); fill(oval(196, 82, 24, 14), 0xFF8F6B)
        case .ladybug:
            solid(oval(128, 196, 100, 78), 0x3A2238); let b = oval(128, 108, 206, 182); solid(b, 0xF0394A); line(curve((128, 194), (128, 22), (128, 108)), dark, 13)
            for d in [-1.0, 1] { for (x, y, s) in [(50.0, 142.0, 40.0), (62, 84, 38), (28, 46, 26)] { c.setFillColor(dark); c.addPath(oval(128 + d * x, y, s, s)); c.fillPath() }; fill(oval(128 + d * 24, 212, 20, 22), 0xFFFFFF) }
        case .smiley:
            solid(oval(128, 128, 212, 212), 0xFFD633); for d in [-1.0, 1] { fill(oval(128 + d * 66, 104, 34, 22), 0xFF9F70); c.setFillColor(dark); c.addPath(oval(128 + d * 36, 154, 25, 38)); c.fillPath() }; line(curve((82, 104), (174, 104), (128, 40)), dark, 16)
        default: drawMore(look)
        }
    }
}
