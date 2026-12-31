import AppKit

/// Forty more shapes for the dot. Each is drawn about -1...1 with y up, then made to fit exactly round the spot it points at.
extension DotLook {
    var outline: CGPath {
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        func ell(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ turn: Double = 0) -> CGPath { spun(CGPath(ellipseIn: CGRect(x: -a, y: -b, width: a * 2, height: b * 2), transform: nil), turn, x, y) }
        func ball(_ x: Double, _ y: Double, _ r: Double) -> CGPath { ell(x, y, r, r) }
        func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ turn: Double = 0) -> CGPath { spun(CGPath(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil), turn, x, y) }
        func spun(_ p: CGPath, _ a: Double, _ x: Double = 0, _ y: Double = 0) -> CGPath { var t = CGAffineTransform(translationX: x, y: y).rotated(by: a); return p.copy(using: &t)! }
        /// Straight sides with softened corners.
        func poly(_ v: [(Double, Double)], _ soft: Double = 0.16) -> CGPath {
            let p = CGMutablePath(), n = v.count; p.move(to: at((v[0].0 + v[n - 1].0) / 2, (v[0].1 + v[n - 1].1) / 2))
            for i in 0..<n { let a = v[i], b = v[(i + 1) % n]; p.addArc(tangent1End: at(a.0, a.1), tangent2End: at(b.0, b.1), radius: soft * 0.6) }
            p.closeSubpath(); return p
        }
        func wheel(_ n: Int, _ inner: Double = 1, soft: Double = 0.16) -> CGPath { poly((0..<n).map { let a = Double($0) / Double(n) * 2 * .pi + .pi / 2, r = $0 % 2 == 0 ? 1 : inner; return (cos(a) * r, sin(a) * r) }, soft) }
        func line(_ v: [(Double, Double)], _ w: Double) -> CGPath { let p = CGMutablePath(); p.addLines(between: v.map { at($0.0, $0.1) }); return p.copy(strokingWithWidth: w, lineCap: .round, lineJoin: .round, miterLimit: 2) }
        func all(_ p: [CGPath]) -> CGPath { p.dropFirst().reduce(p[0]) { $0.union($1) } }
        /// A closed curve: a start, then for each piece two controls and an end.
        func curve(_ s: (Double, Double), _ v: [(Double, Double, Double, Double, Double, Double)]) -> CGPath { let p = CGMutablePath(); p.move(to: at(s.0, s.1)); for c in v { p.addCurve(to: at(c.4, c.5), control1: at(c.0, c.1), control2: at(c.2, c.3)) }; p.closeSubpath(); return p }
        let heart = curve((0, -0.9), [(-1.75, 0.25, -0.6, 1.4, 0, 0.5), (0.6, 1.4, 1.75, 0.25, 0, -0.9)])
        switch self {
        case .pill: return box(0, 0, 2, 1.1, 0.55)
        case .pentagon: return wheel(5)
        case .octagon: return spun(wheel(8), .pi / 8)
        case .semicircle: return ball(0, 0, 1).intersection(box(0, 0.6, 3, 1.2, 0))
        case .crescent: return ball(0, 0, 1).subtracting(ball(0.52, 0.22, 0.78))
        case .teardrop: return curve((0, 1.15), [(0.12, 0.60, 0.75, 0.20, 0.75, -0.40), (0.75, -0.85, 0.40, -1.10, 0, -1.10), (-0.40, -1.10, -0.75, -0.85, -0.75, -0.40), (-0.75, 0.20, -0.12, 0.60, 0, 1.15)])
        case .cloud: return all([ball(-0.58, -0.12, 0.42), ball(-0.12, 0.20, 0.56), ball(0.56, -0.10, 0.44), box(0, -0.34, 1.16, 0.40, 0)])
        case .bolt: return poly([(0.22, 1), (-0.62, -0.12), (-0.10, -0.12), (-0.22, -1), (0.62, 0.18), (0.10, 0.18)], 0.14)
        case .chevron: return poly([(-0.9, -0.05), (0, 0.72), (0.9, -0.05), (0.9, -0.62), (0, 0.15), (-0.9, -0.62)], 0.14)
        case .cross: return spun(box(0, 0, 2, 0.62, 0.16).union(box(0, 0, 0.62, 2, 0.16)), .pi / 4)
        case .sparkle: let p = CGMutablePath(); p.move(to: at(0, 1)); for (x, y) in [(1.0, 0.0), (0, -1), (-1, 0), (0, 1)] { p.addQuadCurve(to: at(x, y), control: at((x + p.currentPoint.x) * 0.17, (y + p.currentPoint.y) * 0.17)) }; p.closeSubpath(); return p
        case .sixPointStar: return wheel(12, 0.56, soft: 0.10)
        case .burst: return wheel(24, 0.76, soft: 0.06)
        case .gear: return all([ball(0, 0, 0.74)] + (0..<4).map { box(0, 0, 0.42, 2, 0.10, Double($0) * .pi / 4) }).subtracting(ball(0, 0, 0.32))
        case .leaf: return curve((-0.85, -0.85), [(-1.15, 0.35, -0.35, 1.05, 0.95, 0.95), (1.05, -0.35, 0.35, -1.15, -0.85, -0.85)]).union(line([(-1.05, -1.05), (-0.6, -0.6)], 0.2)).subtracting(line([(-0.45, -0.45), (0.35, 0.35)], 0.13))
        case .clover: return all((0..<4).map { n in var t = CGAffineTransform(rotationAngle: Double(n) * .pi / 2 + .pi / 4).translatedBy(x: 0, y: 0.52).scaledBy(x: 0.55, y: 0.55); return heart.copy(using: &t)! } + [ball(0, 0, 0.28), line([(0, 0), (0.12, -0.6), (0.34, -1.05)], 0.2)])
        case .paw: return all([curve((0, 0.12), [(0.45, 0.12, 0.80, -0.35, 0.72, -0.68), (0.62, -1.02, 0.25, -0.82, 0, -0.82), (-0.25, -0.82, -0.62, -1.02, -0.72, -0.68), (-0.80, -0.35, -0.45, 0.12, 0, 0.12)]), ell(-0.82, 0.10, 0.22, 0.30, 0.35), ell(-0.32, 0.60, 0.24, 0.34, 0.10), ell(0.32, 0.60, 0.24, 0.34, -0.10), ell(0.82, 0.10, 0.22, 0.30, -0.35)])
        case .fish: return ell(0.22, 0, 0.82, 0.56).union(poly([(-0.45, 0), (-1.05, 0.50), (-0.92, 0), (-1.05, -0.50)], 0.14)).subtracting(ball(0.62, 0.14, 0.11))
        case .kitty: return all([ell(0, -0.12, 1, 0.80), poly([(-0.84, 0.05), (-0.80, 0.88), (-0.15, 0.50)], 0.14), poly([(0.84, 0.05), (0.80, 0.88), (0.15, 0.50)], 0.14)])
        case .bunny: return all([ell(0, -0.50, 0.72, 0.60), ell(-0.32, 0.48, 0.21, 0.62, 0.14), ell(0.32, 0.48, 0.21, 0.62, -0.14)])
        case .bear: return all([ell(0, -0.10, 0.94, 0.82), ball(-0.66, 0.58, 0.34), ball(0.66, 0.58, 0.34)])
        case .butterfly: return all([ell(-0.56, 0.36, 0.52, 0.42, -0.55), ell(0.56, 0.36, 0.52, 0.42, 0.55), ell(-0.44, -0.42, 0.40, 0.33, 0.60), ell(0.44, -0.42, 0.40, 0.33, -0.60), ell(0, -0.02, 0.24, 0.60), ell(0, 0, 0.38, 0.30), line([(-0.06, 0.45), (-0.26, 0.92)], 0.10), line([(0.06, 0.45), (0.26, 0.92)], 0.10)])
        case .bone: return spun(all([box(0, 0, 1.6, 0.42, 0.1), ball(-0.82, 0.24, 0.29), ball(-0.82, -0.24, 0.29), ball(0.82, 0.24, 0.29), ball(0.82, -0.24, 0.29)]), 0.6)
        case .crown: return all([poly([(-0.85, -0.65), (0.85, -0.65), (0.95, 0.38), (0.45, -0.06), (0, 0.68), (-0.45, -0.06), (-0.95, 0.38)], 0.10), ball(0, 0.74, 0.17), ball(-0.95, 0.46, 0.15), ball(0.95, 0.46, 0.15)])
        case .house: return all([poly([(-0.95, 0.12), (0, 0.92), (0.95, 0.12)], 0.14), box(0, -0.42, 1.44, 1.1, 0.08), box(0.52, 0.55, 0.24, 0.6, 0.04)]).subtracting(box(0, -0.66, 0.40, 0.66, 0.08))
        case .tree: return all([poly([(-0.48, 0.38), (0.48, 0.38), (0, 1)], 0.12), poly([(-0.66, -0.12), (0.66, -0.12), (0, 0.62)], 0.12), poly([(-0.84, -0.66), (0.84, -0.66), (0, 0.18)], 0.12), box(0, -0.86, 0.32, 0.46, 0.06)])
        case .apple: return all([ell(-0.33, -0.16, 0.58, 0.76, 0.10), ell(0.33, -0.16, 0.58, 0.76, -0.10), ell(0.26, 0.84, 0.32, 0.15, 0.6), line([(0, 0.45), (0.04, 0.78)], 0.14)])
        case .bell: return all([curve((-0.95, -0.58), [(-0.45, -0.20, -0.85, 0.80, 0, 0.80), (0.85, 0.80, 0.45, -0.20, 0.95, -0.58)]), box(0, -0.58, 2, 0.22, 0.11), ball(0, -0.78, 0.25), ball(0, 0.84, 0.16)])
        case .kite: return all([poly([(0, 1), (0.66, 0.30), (0, -0.62), (-0.66, 0.30)], 0.10), line([(0, -0.5), (0, -0.9)], 0.16), poly([(0.06, -0.86), (-0.44, -0.62), (-0.44, -1.10)], 0.08), poly([(-0.06, -0.86), (0.44, -0.62), (0.44, -1.10)], 0.08)])
        case .trapezoid: return poly([(-0.52, 0.52), (0.52, 0.52), (0.92, -0.52), (-0.92, -0.52)])
        case .hourglass: return poly([(-0.68, 0.92), (0.68, 0.92), (0.10, 0), (0.68, -0.92), (-0.68, -0.92), (-0.10, 0)])
        case .shield: return curve((0, 1), [(0.28, 0.80, 0.60, 0.74, 0.86, 0.74), (0.92, -0.20, 0.58, -0.78, 0, -1.05), (-0.58, -0.78, -0.92, -0.20, -0.86, 0.74), (-0.60, 0.74, -0.28, 0.80, 0, 1)])
        case .ghost: return all([ball(0, 0.22, 0.78), box(0, -0.26, 1.56, 0.96, 0), ball(-0.52, -0.74, 0.26), ball(0, -0.74, 0.26), ball(0.52, -0.74, 0.26)]).subtracting(ell(-0.28, 0.22, 0.13, 0.19)).subtracting(ell(0.28, 0.22, 0.13, 0.19))
        case .spade: return spun(heart, .pi).union(poly([(0, -0.10), (0.34, -0.98), (-0.34, -0.98)], 0.10))
        case .club: return all([ball(0, 0.48, 0.46), ball(-0.50, -0.20, 0.46), ball(0.50, -0.20, 0.46), ball(0, 0.02, 0.3), poly([(0, 0.0), (0.32, -0.92), (-0.32, -0.92)], 0.10)])
        case .snowflake: return all((0..<6).flatMap { n -> [CGPath] in let a = Double(n) * .pi / 3; return [line([(0, 0), (0, 0.92)], 0.20), line([(-0.30, 0.82), (0, 0.50), (0.30, 0.82)], 0.17)].map { spun($0, a) } })
        case .flame: return curve((0.08, 1.12), [(0.12, 0.62, 0.78, 0.30, 0.78, -0.36), (0.78, -0.82, 0.42, -1.05, 0, -1.05), (-0.42, -1.05, -0.78, -0.82, -0.78, -0.36), (-0.78, 0.02, -0.60, 0.22, -0.46, 0.46), (-0.38, 0.28, -0.30, 0.20, -0.18, 0.18), (-0.22, 0.60, -0.10, 0.92, 0.08, 1.12)]).subtracting(curve((0.02, -0.12), [(0.10, -0.34, 0.32, -0.42, 0.32, -0.66), (0.32, -0.84, 0.16, -0.92, 0, -0.92), (-0.16, -0.92, -0.32, -0.84, -0.32, -0.66), (-0.32, -0.42, -0.08, -0.34, 0.02, -0.12)]))
        case .squircle: let p = CGMutablePath(); p.addLines(between: (0..<72).map { n in let a = Double(n) / 36 * .pi, x = cos(a), y = sin(a); return at((x < 0 ? -1 : 1) * abs(x).squareRoot(), (y < 0 ? -1 : 1) * abs(y).squareRoot()) }); p.closeSubpath(); return p
        case .target: return ball(0, 0, 1).subtracting(ball(0, 0, 0.70)).union(ball(0, 0, 0.38))
        case .musicNote: return all([ell(-0.58, -0.66, 0.36, 0.27, 0.35), ell(0.56, -0.44, 0.36, 0.27, 0.35), box(-0.31, 0.02, 0.18, 1.4, 0.04), box(0.83, 0.24, 0.18, 1.4, 0.04), poly([(-0.36, 0.72), (0.88, 0.94), (0.88, 0.56), (-0.36, 0.34)], 0.06)])
        default: return ball(0, 0, 1)
        }
    }
    /// The same, in the middle and `w` across its longer side.
    func fitted(_ w: Double) -> CGPath {
        let p = outline, b = p.boundingBoxOfPath, k = w / max(b.width, b.height)
        var t = CGAffineTransform(scaleX: k, y: k).translatedBy(x: -b.midX, y: -b.midY); return p.copy(using: &t)!
    }
}

/// Thirty-five more icons.
extension Pen {
    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> CGPath { CGPath(roundedRect: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), cornerWidth: min(r, w / 2), cornerHeight: min(r, h / 2), transform: nil) }
    func poly(_ v: [(Double, Double)]) -> CGPath { let p = CGMutablePath(); p.addLines(between: v.map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath(); return p }
    /// A closed curve: a start, then for each piece two controls and an end.
    func blob(_ s: (Double, Double), _ v: [(Double, Double, Double, Double, Double, Double)]) -> CGPath {
        let p = CGMutablePath(); p.move(to: CGPoint(x: s.0, y: s.1)); for c in v { p.addCurve(to: CGPoint(x: c.4, y: c.5), control1: CGPoint(x: c.0, y: c.1), control2: CGPoint(x: c.2, y: c.3)) }; p.closeSubpath(); return p
    }
    func ink(_ p: CGPath) { c.setFillColor(dark); c.addPath(p); c.fillPath() }
    /// A line of color with an outline.
    func stalk(_ p: CGPath, _ hex: Int, _ w: Double) { line(p, dark, w + thick); line(p, rgb(hex, 1), w) }
    func cheeks(_ x: Double, _ y: Double, _ gap: Double, _ hex: Int = 0xFF9FB0) { for d in [-1.0, 1] { fill(oval(x + d * gap, y, 32, 20), hex) } }
    func shine(_ x: Double, _ y: Double, _ w: Double = 28, _ h: Double = 20) { fill(oval(x, y, w, h), 0xFFFFFF, 0.65) }

    func drawMore(_ look: DotLook) {
        if [.crab, .puppy, .sushi, .rainbow, .penguin, .goldfish, .pizza, .kitten].contains(look) { c.translateBy(x: 9, y: 9); c.scaleBy(x: 0.93, y: 0.93) }      // the widest ones, with their outline
        switch look {
        case .avocado:
            solid(blob((128, 236), [(176, 236, 176, 170, 198, 130), (228, 70, 190, 18, 128, 18), (66, 18, 28, 70, 58, 130), (80, 170, 80, 236, 128, 236)]), 0x4F8A3C)
            fill(blob((128, 216), [(160, 216, 158, 162, 178, 124), (202, 74, 172, 38, 128, 38), (84, 38, 54, 74, 78, 124), (98, 162, 96, 216, 128, 216)]), 0xE4F2A0); fill(oval(128, 90, 84, 86), 0x8A5630); fill(oval(114, 106, 26, 22), 0xB9814F)
        case .banana:
            solid(blob((50, 212), [(40, 100, 110, 30, 226, 62), (240, 70, 238, 92, 222, 94), (150, 92, 104, 130, 84, 212), (78, 230, 54, 230, 50, 212)]), 0xFFD93B)
            line(curve((66, 196), (208, 78), (84, 84)), rgb(0xE8B020, 1), 9); fill(oval(67, 218, 30, 20), 0x6B4A2A); fill(oval(226, 78, 20, 26), 0x6B4A2A)
        case .bubbleTea:
            stalk(curve((140, 150), (168, 240), (154, 200)), 0xFF6FA5, 17); let cup = poly([(58, 176), (198, 176), (178, 20), (78, 20)]); solid(cup, 0xF3D9B8); inside(cup) { fill(box(128, 150, 200, 30, 0), 0xFFF3E2) }
            for (x, y) in [(94.0, 40.0), (122, 34), (152, 40), (106, 66), (138, 62), (166, 68), (86, 78)] { ink(oval(x, y, 25, 25)) }; solid(box(128, 180, 172, 28, 14), 0xFFFFFF)
        case .burger:
            solid(box(128, 56, 204, 62, 28), 0xE9A24C); solid(box(128, 94, 214, 40, 20), 0x7A4128); fill(poly([(40, 112), (216, 112), (182, 84), (150, 108), (118, 82), (92, 106)]), 0xFFC83A)
            let leaf = CGMutablePath(); leaf.move(to: CGPoint(x: 20, y: 126)); for n in 0..<6 { leaf.addQuadCurve(to: CGPoint(x: 20 + Double(n + 1) * 36, y: 126), control: CGPoint(x: 38 + Double(n) * 36, y: n % 2 == 0 ? 102 : 142)) }; line(leaf, dark, 30); line(leaf, rgb(0x7ACB4F, 1), 15)
            solid(blob((24, 142), [(24, 250, 232, 250, 232, 142), (232, 134, 24, 134, 24, 142)]), 0xF0AE58); for (x, y) in [(84.0, 184.0), (128, 202), (172, 184), (108, 168), (152, 168)] { fill(turned(oval(x, y, 20, 11), 0.3, about: x, y), 0xFFF0C4) }
        case .cactus:
            for p in [curve((128, 104), (50, 164), (46, 96)), curve((128, 86), (206, 144), (212, 80))] { line(p, dark, 58) }; line(curve((128, 60), (128, 192), (128, 128)), dark, 98)
            for p in [curve((128, 104), (50, 164), (46, 96)), curve((128, 86), (206, 144), (212, 80))] { line(p, rgb(0x57B567, 1), 34) }; line(curve((128, 60), (128, 192), (128, 128)), rgb(0x57B567, 1), 74)
            for (x, y) in [(110.0, 192.0), (146, 176), (106, 112), (150, 118)] { fill(oval(x, y, 8, 16), 0xE4F7D0) }; solid(poly([(74, 74), (182, 74), (166, 20), (90, 20)]), 0xE27B4F); fill(box(128, 66, 104, 16, 4), 0xF29A6C); solid(oval(128, 226, 42, 32), 0xFF7FB2)
        case .cake:
            let side = poly([(28, 34), (228, 34), (228, 128), (28, 128)]); solid(side, 0xF7C98A); inside(side) { fill(box(128, 82, 220, 18, 0), 0xF5566B) }
            solid(blob((26, 124), [(26, 176, 230, 176, 230, 124), (228, 88, 200, 90, 194, 118), (186, 92, 160, 82, 150, 114), (140, 82, 112, 82, 104, 114), (94, 84, 66, 86, 60, 116), (52, 90, 26, 94, 26, 124)]), 0xFFF6F0)
            solid(blob((128, 152), [(84, 172, 78, 226, 128, 216), (178, 226, 172, 172, 128, 152)]), 0xF23B4C); fill(oval(110, 194, 14, 12), 0xFF9BA2); solid(turned(oval(146, 224, 48, 22), 0.4, about: 146, 224), 0x55B84F)
        case .candy:
            for d in [-1.0, 1] { solid(poly([(128 + d * 48, 128), (128 + d * 108, 178), (128 + d * 94, 128), (128 + d * 108, 78)]), 0xFF9CC8) }
            let b = oval(128, 128, 136, 136); solid(b, 0xFF5E9C); inside(b) { for x in [-60.0, 0, 60] { line(curve((100 + x, 40), (156 + x, 216), (176 + x, 120)), rgb(0xFFFFFF, 0.92), 18) } }
        case .carrot:
            for a in [-0.55, 0, 0.55] { solid(turned(oval(170, 212, 34, 78), a - 0.7, about: 164, 176), 0x5DBE55) }
            solid(blob((30, 28), [(40, 96, 80, 168, 126, 192), (170, 206, 206, 168, 192, 126), (168, 80, 98, 38, 30, 28)]), 0xFF8A2E); for (a, b) in [((92.0, 136.0), (118.0, 124.0)), ((146, 94), (132, 112)), ((78, 74), (90, 88)), ((152, 166), (160, 148))] { line(curve(a, b, ((a.0 + b.0) / 2, (a.1 + b.1) / 2)), rgb(0xD9661A, 1), 9) }
        case .chick:
            for x in [104.0, 152] { stalk(curve((x, 40), (x, 26), (x, 30)), 0xFF9A2E, 11) }; solid(oval(128, 126, 202, 188), 0xFFDE4A); line(curve((128, 216), (146, 238), (128, 234)), dark, 13)
            for d in [-1.0, 1] { fill(turned(oval(128 + d * 84, 106, 36, 66), d * 0.35, about: 128 + d * 84, 106), 0xF5BE2C); ink(oval(128 + d * 40, 150, 22, 30)); fill(oval(128 + d * 40 - 4, 158, 8, 9), 0xFFFFFF) }; cheeks(128, 122, 64); solid(poly([(108, 128), (148, 128), (128, 106)]), 0xFF9A2E)
        case .coffee:
            line(oval(194, 102, 66, 70), dark, 38); line(oval(194, 102, 66, 70), rgb(0xFFFFFF, 1), 18); solid(blob((36, 156), [(36, 20, 60, 24, 112, 24), (164, 24, 188, 20, 188, 156), (188, 158, 36, 158, 36, 156)]), 0xFFFFFF)
            solid(oval(112, 156, 152, 46), 0xFFFFFF); fill(oval(112, 154, 124, 28), 0x7A4A2C); for x in [84.0, 138] { let s = CGMutablePath(); s.move(to: CGPoint(x: x, y: 192)); s.addCurve(to: CGPoint(x: x, y: 240), control1: CGPoint(x: x - 26, y: 210), control2: CGPoint(x: x + 26, y: 222)); line(s, dark, 13) }
            fill(blob((112, 58), [(68, 86, 86, 116, 112, 98), (138, 116, 156, 86, 112, 58)]), 0xFF7F9E)
        case .crab:
            for d in [-1.0, 1] { for (y, a) in [(66.0, 38.0), (44, 24)] { stalk(curve((128 + d * 60, y + 16), (128 + d * 104, a), (128 + d * 98, y + 22)), 0xE8432F, 10) }; stalk(curve((128 + d * 70, 106), (128 + d * 92, 164), (128 + d * 104, 128)), 0xF0533A, 15)
                solid(oval(128 + d * 84, 194, 70, 66).subtracting(poly([(128 + d * 84, 192), (128 + d * 66, 250), (128 + d * 102, 250)])), 0xF0533A); stalk(curve((128 + d * 28, 130), (128 + d * 28, 160), (128 + d * 28, 150)), 0xF0533A, 10) }
            solid(oval(128, 88, 176, 116), 0xF0533A); for d in [-1.0, 1] { solid(oval(128 + d * 28, 172, 34, 36), 0xFFFFFF); ink(oval(128 + d * 26, 170, 17, 20)) }; line(curve((104, 82), (152, 82), (128, 58)), dark, 11); cheeks(128, 92, 56, 0xFF9A85)
        case .cupcake:
            let cup = poly([(50, 116), (206, 116), (178, 20), (78, 20)]); solid(cup, 0x7CCBEF); inside(cup) { for x in [84.0, 128, 172] { line(curve((x, 120), (128 + (x - 128) * 0.7, 14), (x * 0.9 + 12.8, 66)), rgb(0x4FA6D8, 1), 9) } }
            let ice = [oval(128, 124, 206, 62), oval(128, 160, 152, 60), oval(128, 192, 94, 52)]; for p in ice { line(p, dark, thick * 1.5) }; for (p, h) in zip(ice, [0xFFA0CB, 0xFFB4D6, 0xFFC8E1]) { fill(p, h) }
            for (x, y, h) in [(64.0, 128.0, 0xFFE15A), (108, 118, 0xFFFFFF), (160, 126, 0x6CC8FF), (188, 134, 0xFFE15A), (96, 160, 0x6CC8FF), (150, 164, 0xFFFFFF)] { fill(oval(x, y, 15, 15), h) }; solid(oval(128, 220, 42, 40), 0xE8283F)
        case .frog:
            let head = oval(128, 98, 220, 164).union(oval(70, 176, 82, 82)).union(oval(186, 176, 82, 82)); solid(head, 0x74C94F); fill(oval(128, 64, 150, 70), 0xD6F2A8)
            for x in [70.0, 186] { fill(oval(x, 180, 58, 58), 0xFFFFFF); ink(oval(x, 180, 32, 36)); fill(oval(x - 6, 190, 11, 12), 0xFFFFFF) }; line(curve((76, 104), (180, 104), (128, 60)), dark, 12); cheeks(128, 104, 82)
        case .fries:
            for (x, y, a) in [(70.0, 156.0, 0.18), (186, 156, -0.18), (94, 170, 0.08), (162, 172, -0.08), (128, 178, 0.0), (112, 150, 0.03), (146, 152, -0.03)] { solid(turned(box(x, y, 24, 116, 5), a, about: x, y), 0xFFD257) }
            solid(blob((48, 132), [(80, 104, 176, 104, 208, 132), (206, 110, 192, 40, 188, 20), (180, 18, 76, 18, 68, 20), (64, 40, 50, 110, 48, 132)]), 0xE8323F); fill(blob((128, 38), [(82, 66, 96, 98, 128, 82), (160, 98, 174, 66, 128, 38)]), 0xFFD93B)
        case .gem:
            solid(poly([(66, 214), (190, 214), (238, 152), (128, 26), (18, 152)]), 0x5CC8F5); fill(poly([(66, 214), (92, 152), (18, 152)]), 0x9BE3FF); fill(poly([(66, 214), (190, 214), (164, 152), (92, 152)]), 0xC9F2FF); fill(poly([(190, 214), (238, 152), (164, 152)]), 0x7ED6FA)
            fill(poly([(92, 152), (164, 152), (128, 26)]), 0x7ED6FA); fill(poly([(164, 152), (238, 152), (128, 26)]), 0x3BA6DE); line(poly([(92, 152), (128, 214), (164, 152)]), rgb(0xFFFFFF, 0.7), 5)
        case .gift:
            solid(box(128, 84, 184, 126, 10), 0xFF6B8E); fill(box(128, 84, 36, 126, 0), 0xFFE07A); solid(box(128, 158, 214, 46, 10), 0xFF87A4); fill(box(128, 158, 40, 46, 0), 0xFFE07A)
            for d in [-1.0, 1] { solid(turned(oval(128 + d * 38, 208, 74, 42), d * 0.42, about: 128 + d * 38, 208), 0xFFD257); ink(turned(oval(128 + d * 40, 208, 30, 13), d * 0.42, about: 128 + d * 40, 208)) }; solid(oval(128, 192, 32, 30), 0xFFD257)
        case .goldfish:
            solid(blob((78, 128), [(50, 150, 40, 204, 18, 206), (30, 160, 30, 96, 18, 50), (40, 52, 50, 106, 78, 128)]), 0xFFB347); solid(blob((116, 186), [(132, 228, 170, 230, 184, 214), (176, 200, 170, 190, 168, 176), (150, 180, 130, 184, 116, 186)]), 0xFFB347)
            let b = oval(154, 122, 170, 138); solid(b, 0xFF8A2E); inside(b) { fill(oval(160, 66, 170, 56), 0xFFC98A); for x in [96.0, 128] { line(curve((x, 160), (x, 92), (x + 26, 126)), rgb(0xE86A14, 1), 8) } }; fill(oval(196, 142, 36, 38), 0xFFFFFF); ink(oval(200, 142, 21, 25)); line(curve((212, 104), (232, 110), (220, 100)), dark, 9)
        case .grapes:
            stalk(curve((128, 190), (140, 240), (126, 220)), 0x8A5E3A, 11); let all = [(66.0, 170.0), (128, 176), (190, 170), (96, 122), (160, 122), (128, 72)]; for (x, y) in all { line(oval(x, y, 72, 72), dark, thick * 1.5) }
            for (x, y) in all { fill(oval(x, y, 72, 72), 0x9A5BE0); line(oval(x, y, 72, 72), rgb(0x6E34B0, 1), 6); fill(oval(x - 13, y + 14, 22, 18), 0xD9B8FF) }; solid(blob((138, 206), [(160, 246, 206, 244, 226, 222), (206, 198, 164, 190, 138, 206)]), 0x6CCB5F)
        case .iceCream:
            let cone = poly([(62, 128), (194, 128), (128, 14)]); solid(cone, 0xE8AC5E); inside(cone) { for n in -3...3 { let x = 128 + Double(n) * 34; line(curve((x - 60, 14), (x + 60, 134), (x, 74)), rgb(0xBE7C34, 1), 6); line(curve((x + 60, 14), (x - 60, 134), (x, 74)), rgb(0xBE7C34, 1), 6) } }
            let s = oval(128, 170, 154, 134).union(oval(76, 132, 52, 40)).union(oval(180, 132, 52, 40)).union(oval(128, 126, 56, 42)); solid(s, 0xFFA9CC); shine(92, 200, 34, 24); for (x, y, h) in [(128.0, 206.0, 0xFFE15A), (164, 184, 0x6CC8FF), (124, 164, 0xFFFFFF), (90, 158, 0x9CEB7A), (164, 144, 0xFFE15A)] { fill(oval(x, y, 14, 14), h) }
        case .kitten:
            for d in [-1.0, 1] { solid(poly([(128 + d * 96, 116), (128 + d * 92, 226), (128 + d * 26, 184)]), 0xFFB25E); fill(poly([(128 + d * 80, 150), (128 + d * 78, 200), (128 + d * 46, 180)]), 0xFF9FB0) }
            let h = oval(128, 110, 214, 176); solid(h, 0xFFB25E); inside(h) { for x in [-26.0, 0, 26] { line(curve((128 + x, 206), (128 + x * 0.7, 168), (128 + x, 186)), rgb(0xE08530, 1), 11) }; fill(oval(128, 66, 104, 72), 0xFFF3E2) }
            for d in [-1.0, 1] { ink(oval(128 + d * 50, 116, 26, 34)); fill(oval(128 + d * 50 - 5, 125, 10, 11), 0xFFFFFF) }; fill(oval(128, 92, 24, 16), 0xFF7F9E); line(curve((104, 74), (128, 82), (112, 60)), dark, 8); line(curve((128, 82), (152, 74), (144, 60)), dark, 8); cheeks(128, 84, 78)
        case .lemon:
            solid(turned(oval(128, 122, 222, 160).union(oval(26, 122, 44, 40)).union(oval(230, 122, 44, 40)), 0.45, about: 128, 122), 0xFFE23F); shine(94, 144, 48, 30); for (x, y) in [(150.0, 96.0), (180, 126), (128, 74), (110, 100), (166, 160)] { fill(oval(x, y, 10, 10), 0xE8BE1C) }
            solid(turned(oval(98, 214, 84, 38), -0.3, about: 98, 214), 0x5DBE55)
        case .lollipop:
            stalk(curve((128, 110), (128, 20), (128, 60)), 0xFFFFFF, 14); let b = oval(128, 156, 160, 160); solid(b, 0xFF6FA5)
            inside(b) { let s = CGMutablePath(); for n in 0...80 { let a = Double(n) / 80 * 5.4 * .pi, r = 2 + Double(n) * 0.98, q = CGPoint(x: 128 + cos(a) * r, y: 156 + sin(a) * r); n == 0 ? s.move(to: q) : s.addLine(to: q) }; line(s, rgb(0xFFFFFF, 1), 13) }
        case .octopus:
            for x in [44.0, 86, 128, 170, 212] { stalk(curve((128 + (x - 128) * 0.7, 96), (x, 38), (x + (x - 128) * 0.12, 70)), 0xB07BEF, 28) }; solid(oval(128, 146, 184, 172), 0xB07BEF); fill(oval(80, 194, 34, 24), 0xD9BCFF); face(128, 142, 36, 1.0); cheeks(128, 118, 62)
        case .panda:
            for x in [50.0, 206] { ink(oval(x, 194, 78, 76)) }; solid(oval(128, 116, 218, 192), 0xFFFFFF); for d in [-1.0, 1] { ink(turned(oval(128 + d * 50, 122, 56, 68), d * -0.5, about: 128 + d * 50, 122)); fill(oval(128 + d * 45, 127, 23, 26), 0xFFFFFF); ink(oval(128 + d * 44, 125, 13, 16)) }
            ink(oval(128, 88, 34, 23)); line(curve((104, 64), (152, 64), (128, 46)), dark, 10); cheeks(128, 74, 72)
        case .peach:
            let b = blob((128, 24), [(40, 44, -4, 130, 44, 180), (74, 208, 116, 200, 128, 178), (140, 200, 182, 208, 212, 180), (260, 130, 216, 44, 128, 24)]); solid(b, 0xFFA78C); inside(b) { fill(oval(200, 90, 120, 150), 0xFF8579); fill(oval(80, 146, 56, 46), 0xFFD0B8) }; line(curve((128, 180), (120, 74), (92, 126)), rgb(0xD9594F, 1), 10)
            stalk(curve((128, 184), (134, 230), (124, 212)), 0x8A5E3A, 10); solid(turned(oval(174, 216, 84, 38), 0.35, about: 174, 216), 0x5DBE55)
        case .penguin:
            for x in [96.0, 160] { solid(oval(x, 26, 54, 26), 0xFF9A2E) }; for d in [-1.0, 1] { solid(turned(oval(128 + d * 88, 104, 40, 96), d * 0.35, about: 128 + d * 88, 104), 0x3F5180) }; solid(oval(128, 130, 178, 208), 0x3F5180)
            fill(oval(128, 88, 128, 120), 0xFFFFFF); for d in [-1.0, 1] { fill(oval(128 + d * 30, 160, 72, 74), 0xFFFFFF); ink(oval(128 + d * 34, 164, 22, 29)); fill(oval(128 + d * 34 - 4, 171, 8, 9), 0xFFFFFF) }; solid(poly([(110, 142), (146, 142), (128, 122)]), 0xFF9A2E); cheeks(128, 130, 54)
        case .pineapple:
            for (a, h) in [(-0.80, 62.0), (0.80, 62), (-0.40, 74), (0.40, 74), (0, 80)] { solid(turned(oval(128, 156 + h / 2, 32, h), a, about: 128, 160), 0x55B84F) }
            let b = oval(128, 92, 152, 160); solid(b, 0xFFC52E); inside(b) { for n in -4...4 { let k = Double(n) * 36; line(curve((40 + k, 10), (216 + k, 174), (128 + k, 92)), rgb(0xD98E1A, 1), 7); line(curve((216 + k, 10), (40 + k, 174), (128 + k, 92)), rgb(0xD98E1A, 1), 7) } }
        case .pizza:
            let s = poly([(26, 196), (230, 196), (128, 20)]); solid(s, 0xFFCF5A); solid(blob((20, 190), [(60, 236, 196, 236, 236, 190), (246, 214, 226, 224, 216, 230), (160, 250, 96, 250, 40, 230), (30, 224, 10, 214, 20, 190)]), 0xDB9548)
            for (x, y, r) in [(92.0, 162.0, 42.0), (160, 156, 44), (126, 98, 40)] { fill(oval(x, y, r, r), 0xE5432F); fill(oval(x - 6, y + 6, 13, 11), 0xFF8A70) }; for (x, y) in [(126.0, 182.0), (196, 182), (124, 134), (120, 58)] { fill(turned(oval(x, y, 20, 10), 0.6, about: x, y), 0x5DAE4A) }
        case .puppy:
            let h = oval(128, 118, 196, 186); solid(h, 0xF3D3A2); fill(oval(128, 76, 104, 78), 0xFFF6E8); for d in [-1.0, 1] { solid(turned(oval(128 + d * 92, 132, 58, 124), d * -0.12, about: 128 + d * 92, 170), 0x9A6238) }
            for d in [-1.0, 1] { ink(oval(128 + d * 38, 130, 24, 32)); fill(oval(128 + d * 38 - 5, 138, 9, 10), 0xFFFFFF) }; fill(oval(128, 48, 30, 38), 0xFF7F9E); line(curve((102, 74), (128, 82), (110, 60)), dark, 9); line(curve((128, 82), (154, 74), (146, 60)), dark, 9); ink(oval(128, 98, 40, 28))
        case .rainbow:
            func arch(_ r: Double) -> CGPath { let p = CGMutablePath(); p.addArc(center: CGPoint(x: 128, y: 78), radius: r, startAngle: 0, endAngle: .pi, clockwise: false); return p }
            line(arch(78), dark, 88); for (r, h) in [(106.0, 0xFF5D6C), (91, 0xFFA63F), (77, 0xFFE15A), (63, 0x6CD078), (49, 0x5BB8FF)] { c.setLineCap(.butt); c.setLineWidth(15); c.setStrokeColor(rgb(h, 1)); c.addPath(arch(r)); c.strokePath() }
            for x in [52.0, 204] { solid(oval(x, 72, 58, 52).union(oval(x - 27, 62, 40, 36)).union(oval(x + 27, 62, 40, 36)), 0xFFFFFF) }
        case .rocket:
            c.saveGState(); c.translateBy(x: 128, y: 128); c.rotate(by: -0.7); c.translateBy(x: -128, y: -122)
            solid(blob((104, 46), [(100, 20, 120, 6, 128, -10), (136, 6, 156, 20, 152, 46)]), 0xFFB02E); for d in [-1.0, 1] { solid(blob((128 + d * 40, 108), [(128 + d * 84, 86, 128 + d * 82, 50, 128 + d * 76, 32), (128 + d * 60, 48, 128 + d * 44, 52, 128 + d * 30, 52)]), 0xF0424E) }
            let b = blob((128, 252), [(190, 204, 190, 110, 160, 46), (150, 42, 106, 42, 96, 46), (66, 110, 66, 204, 128, 252)]); solid(b, 0xF6F6FA); inside(b) { fill(box(128, 232, 140, 60, 0), 0xF0424E) }; solid(oval(128, 148, 54, 54), 0x6CC8FF); shine(119, 158, 16, 13); c.restoreGState()
        case .snowman:
            solid(oval(128, 70, 156, 118), 0xFFFFFF); solid(oval(128, 152, 116, 100), 0xFFFFFF); fill(oval(128, 112, 96, 20), 0xFFFFFF); stalk(curve((78, 116), (178, 116), (128, 94)), 0xF0424E, 17); stalk(curve((158, 104), (170, 72), (168, 92)), 0xF0424E, 14)
            for d in [-1.0, 1] { ink(oval(128 + d * 22, 160, 15, 19)) }; fill(poly([(126, 150), (126, 136), (168, 138)]), 0xFF8A2E); for y in [70.0, 44] { ink(oval(122, y, 15, 15)) }; solid(box(128, 194, 120, 16, 8), 0x4A3A66); solid(box(128, 216, 74, 42, 6), 0x4A3A66); fill(box(128, 206, 74, 12, 0), 0xF0424E)
        case .sushi:
            solid(blob((22, 82), [(22, 24, 60, 26, 128, 26), (196, 26, 234, 24, 234, 82), (234, 130, 196, 128, 128, 128), (60, 128, 22, 130, 22, 82)]), 0xFFFFFF); for (x, y) in [(56.0, 60.0), (84, 44), (176, 46), (204, 66), (190, 88), (66, 88)] { fill(turned(oval(x, y, 20, 11), 0.5, about: x, y), 0xDDD6E4) }
            let f = blob((12, 122), [(20, 190, 70, 220, 128, 220), (186, 220, 236, 190, 244, 122), (246, 102, 214, 106, 200, 112), (160, 126, 96, 126, 56, 112), (42, 106, 10, 102, 12, 122)]); solid(f, 0xFF8A5C); inside(f) { for x in [50.0, 92, 164, 206] { line(curve((x, 236), (x + 14, 96), (x - 12, 160)), rgb(0xFFC9AE, 1), 10) } }; solid(box(128, 116, 42, 196, 8), 0x2F4A3C)
        case .tulip:
            stalk(curve((128, 110), (128, 20), (128, 60)), 0x55A84F, 14); for d in [-1.0, 1] { solid(blob((128, 24), [(128 + d * 30, 30, 128 + d * 84, 60, 128 + d * 82, 124), (128 + d * 50, 110, 128 + d * 16, 80, 128, 24)]), 0x6CCB5F) }
            solid(blob((128, 92), [(50, 92, 44, 160, 56, 232), (76, 222, 88, 212, 96, 196), (108, 216, 118, 228, 128, 240), (138, 228, 148, 216, 160, 196), (168, 212, 180, 222, 200, 232), (212, 160, 206, 92, 128, 92)]), 0xFF6F9F); fill(blob((128, 104), [(92, 130, 100, 190, 128, 222), (156, 190, 164, 130, 128, 104)]), 0xFF9DC0)
        case .ufo:
            fill(poly([(92, 92), (164, 92), (204, 14), (52, 14)]), 0xFFF3A0, 0.85); solid(blob((66, 128), [(66, 236, 190, 236, 190, 128)]), 0xBFEFFF); fill(oval(128, 156, 60, 66), 0x7BD66A); for d in [-1.0, 1] { ink(turned(oval(128 + d * 14, 164, 15, 24), d * -0.35, about: 128 + d * 14, 164)) }; shine(92, 184, 18, 26)
            solid(oval(128, 116, 232, 74), 0xA9A4C8); fill(oval(128, 126, 196, 34), 0xD0CCE6); for (x, h) in [(44.0, 0xFF6B8E), (86, 0xFFE15A), (128, 0x6CD078), (170, 0xFFE15A), (212, 0xFF6B8E)] { fill(oval(x, 104 - 10 * (1 - pow((x - 128) / 90, 2)), 20, 18), h) }
        default: break
        }
    }
}
