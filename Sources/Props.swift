import AppKit

/// Something in the scene besides the goose: a pond, a ball, food...
struct Prop {
    enum Layer { case ground, back, front }       // on the ground under everything, or behind / in front of the goose
    var art: PropArt, pos: CGPoint, size: CGSize
    var layer = Layer.back, angle = 0.0, sx = 1.0, sy = 1.0, alpha = 1.0, flat = false
}

enum Food: Int { case bread, melon, cookie, log
    static let snacks: [Food] = [.bread, .melon, .cookie] }

/// Pictures of the props, drawn once in code in the goose's own colours.
enum PropArt: Hashable {
    case pond, ball, tennis, gloss, shadow, wing, bug, radio, can, board, slice, half(Food, Int), carrot(Int), balloon(Int), food(Food, Int)   // food: how many bites are gone, 0 to 3
    case logs, blaze(Int), glow, stick, marshmallow, trampoline, gift, boxOpen, lid, bunny, cake, duckling, puddle, snowball, snowhead, kite, cord, bloom(Int), burst, tubBack, tubFront, tubIcon
    case bullet, casing, longCasing, baseball, rocket, sunflower, pot, fish, bobber, cloud
    case stage(String, Int, Int), band(Int), paint(Int), coin       // a 3D thing: which, how far along, seen from which of 24 sides
    var catchesTheEye: Bool {
        switch self {
        case .ball, .tennis, .bug, .can, .half, .carrot, .balloon, .food, .marshmallow, .gift, .bunny, .cake, .duckling, .snowball, .snowhead, .kite, .bloom, .burst, .baseball, .rocket, .sunflower, .fish, .bobber: return true
        default: return false
        }
    }
    /// Width and height of the picture.
    private var pixels: (Int, Int) {
        switch self {
        case .pond: return (640, 640)
        case .radio: return (256, 200)
        case .trampoline, .puddle: return (400, 400)
        case .logs: return (256, 128)
        case .blaze: return (184, 256)
        case .cord, .stick, .band: return (64, 16)
        case .bullet: return (256, 48)
        case .kite: return (256, 320)
        case .tubBack, .tubFront: return (400, 252)
        case .sunflower: return (228, 384)
        case .cloud: return (400, 200)
        default: return (256, 256)
        }
    }

    private static var cache: [PropArt: CGImage] = [:]
    var image: CGImage {
        if case .stage(let id, let frame, let turn) = self, let p = Stage.picture(id, frame, turn) { return p.image }
        if let i = PropArt.cache[self] { return i }
        let (w, h) = pixels
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        draw(c, Double(w), Double(h)); let i = c.makeImage()!; PropArt.cache[self] = i; return i
    }

    /// Puts this picture inside another one.
    private func paint(_ c: CGContext, _ r: CGRect) { c.draw(image, in: r) }

    private func draw(_ c: CGContext, _ w: Double, _ h: Double) {
        func rgb(_ hex: Int, _ a: Double = 1) -> CGColor { CGColor(srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: a) }
        let plum = rgb(0x6B265C)
        func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGPath { CGPath(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), transform: nil) }
        func fill(_ p: CGPath, _ col: CGColor) { c.setFillColor(col); c.addPath(p); c.fillPath() }
        func line(_ p: CGPath, _ col: CGColor, _ width: Double) { c.setLineCap(.round); c.setLineJoin(.round); c.setLineWidth(width); c.setStrokeColor(col); c.addPath(p); c.strokePath() }
        func inside(_ p: CGPath, _ draw: () -> Void) { c.saveGState(); c.addPath(p); c.clip(); draw(); c.restoreGState() }
        func glow(_ x: Double, _ y: Double, _ r: Double, _ a: CGColor, _ b: CGColor) {
            c.drawRadialGradient(CGGradient(colorsSpace: nil, colors: [a, b] as CFArray, locations: [0, 1])!, startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: r, options: .drawsAfterEndLocation)
        }
        func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> CGPath { CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil) }

        switch self {
        case .pond:
            func blob(_ r: Double) -> CGPath {
                let p = CGMutablePath()
                for n in 0...120 {
                    let a = Double(n) / 120 * 2 * .pi, k = r * (1 + 0.045 * sin(a * 3 + 0.6) + 0.03 * sin(a * 5 + 2)), q = CGPoint(x: 320 + cos(a) * k, y: 320 + sin(a) * k)
                    n == 0 ? p.move(to: q) : p.addLine(to: q)
                }
                p.closeSubpath(); return p
            }
            fill(blob(290), rgb(0x7DB35E)); line(blob(290), rgb(0x4F7F45), 7)
            fill(blob(262), rgb(0x3E8FC4)); inside(blob(262)) { fill(blob(252).copy(using: [CGAffineTransform(translationX: 0, y: -16)])!, rgb(0x63B8E6)); glow(300, 350, 230, rgb(0xB9EBFB, 0.9), rgb(0x7CCBF0, 0)) }
            for (x, y, l) in [(170.0, 420.0, 60.0), (420, 480, 80), (460, 210, 60), (230, 170, 74)] {
                let p = CGMutablePath(); p.move(to: CGPoint(x: x, y: y)); p.addQuadCurve(to: CGPoint(x: x + l, y: y), control: CGPoint(x: x + l / 2, y: y + 14)); line(p, rgb(0xFFFFFF, 0.75), 8)
            }
            for (x, y, r, flower) in [(500.0, 400.0, 46.0, true), (135, 270, 38, false), (180, 235, 26, false)] {
                let p = CGMutablePath(); p.move(to: CGPoint(x: x, y: y)); p.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: 0.5, endAngle: 6.0, clockwise: false); p.closeSubpath()
                fill(p, rgb(0x5DAE58)); line(p, rgb(0x3B7A42), 6)
                if flower { for n in 0..<6 { let a = Double(n) / 6 * 2 * .pi; fill(oval(x + cos(a) * 15, y + 6 + sin(a) * 15, 21, 21), rgb(0xFFB3D1)) }; fill(oval(x, y + 6, 17, 17), rgb(0xFFE07A)) }
            }
        case .ball:
            let edge = oval(128, 128, 232, 232), cols = [0xFF6B6B, 0xFFF6E6, 0x4DB6F0, 0xFFF6E6, 0xFFD24D, 0xFFF6E6]
            inside(edge) {
                for n in 0..<6 {
                    let a = Double(n) / 6 * 2 * .pi, b = a + .pi / 3, p = CGMutablePath(), o = CGPoint(x: 140, y: 150)
                    p.move(to: o); p.addQuadCurve(to: CGPoint(x: 128 + cos(a) * 180, y: 128 + sin(a) * 180), control: CGPoint(x: 128 + cos(a + 0.5) * 70, y: 128 + sin(a + 0.5) * 70))
                    p.addLine(to: CGPoint(x: 128 + cos((a + b) / 2) * 260, y: 128 + sin((a + b) / 2) * 260)); p.addLine(to: CGPoint(x: 128 + cos(b) * 180, y: 128 + sin(b) * 180))
                    p.addQuadCurve(to: o, control: CGPoint(x: 128 + cos(b + 0.5) * 70, y: 128 + sin(b + 0.5) * 70)); fill(p, rgb(cols[n]))
                }
                fill(oval(140, 150, 40, 40), rgb(0xFFF6E6))
            }
            line(edge, plum, 11)
        case .tennis:
            let edge = oval(128, 128, 226, 226)
            inside(edge) {
                fill(edge, rgb(0xD6EE3C)); glow(92, 176, 150, rgb(0xF4FF9A), rgb(0xF4FF9A, 0)); glow(100, 170, 200, rgb(0x7FA01E, 0), rgb(0x7FA01E, 0.55))
                line(oval(-14, 128, 190, 230), rgb(0xFFFFFF), 15); line(oval(270, 128, 190, 230), rgb(0xFFFFFF), 15)
            }
            line(edge, plum, 13)
        case .gloss:   // light and shade that stay put while the ball rolls
            inside(oval(128, 128, 232, 232)) { glow(104, 160, 190, rgb(0x6B4AA0, 0), rgb(0x5A3A90, 0.62)); glow(88, 184, 44, rgb(0xFFFFFF, 0.9), rgb(0xFFFFFF, 0)) }
        case .stage: break
        case .coin: c.draw(Stamps.image(.coin), in: CGRect(x: 0, y: 0, width: w, height: h))
        case .band(let n): c.setFillColor(plum); c.fill(CGRect(x: 0, y: 0, width: 64, height: 16)); c.setFillColor(rgb([0xFF8FBC, 0x5BE0C0, 0xFFD23C][n % 3])); c.fill(CGRect(x: 0, y: 3.5, width: 64, height: 9))
        case .paint(let n):
            let col = [0xE8506A, 0xFF9B3D, 0xFFD23C, 0x5CC46A, 0x4DA3E8, 0x9A6BE8][n % 6], e = oval(128, 128, 216, 216); line(e, plum, 16); fill(e, rgb(col)); fill(oval(96, 168, 60, 44), rgb(0xFFFFFF, 0.75))
        case .shadow: glow(128, 128, 126, rgb(0x281638, 0.42), rgb(0x281638, 0))
        case .wing:    // one butterfly wing pair, attached at the left edge
            for (p, col) in [(oval(120, 88, 150, 130), 0xFFB04A), (oval(136, 170, 200, 144), 0xFF8A3D)] { line(p, plum, 14); fill(p, rgb(col)) }
            fill(oval(150, 176, 104, 70), rgb(0xFFD98A)); fill(oval(122, 84, 60, 52), rgb(0xFFE3A8))
            for (x, y) in [(206.0, 206.0), (222, 176), (176, 60)] { fill(oval(x, y, 17, 17), rgb(0xFFFFFF)) }
        case .bug:
            line(box(108, 60, 40, 130, 20), plum, 16); fill(box(108, 60, 40, 130, 20), rgb(0x6B4AA0)); fill(oval(128, 184, 58, 54), plum); fill(oval(128, 184, 44, 40), rgb(0x8E6BC4))
            for d in [-1.0, 1] { let p = CGMutablePath(); p.move(to: CGPoint(x: 128 + d * 8, y: 204)); p.addQuadCurve(to: CGPoint(x: 128 + d * 34, y: 244), control: CGPoint(x: 128 + d * 10, y: 236)); line(p, plum, 9) }
        case .can:
            let b = box(66, 22, 124, 212, 26); fill(b, rgb(0xFF6B6B)); inside(b) { fill(box(0, 88, 256, 74, 0), rgb(0xFFF1D0)); fill(oval(128, 125, 52, 52), rgb(0xFFC24D)); fill(box(66, 206, 124, 40, 0), rgb(0xC9D3E8)); fill(box(66, 10, 124, 34, 0), rgb(0xC9D3E8)); fill(box(80, 30, 18, 190, 9), rgb(0xFFFFFF, 0.45)); fill(box(166, 10, 30, 240, 0), rgb(0x5A3A90, 0.18)) }; line(b, plum, 14)
        case .board: let b = box(12, 62, 232, 132, 34); fill(b, rgb(0xE0A468)); inside(b) { for y in [92.0, 126, 160] { fill(box(30, y, 196, 7, 3), rgb(0xC98A50)) } }; line(b, plum, 11)
        case .slice: fill(oval(128, 128, 210, 210), rgb(0xFF8A2E)); fill(oval(128, 128, 150, 150), rgb(0xFFA95C)); fill(oval(128, 128, 62, 62), rgb(0xFFC98C)); line(oval(128, 128, 210, 210), plum, 20)
        case .carrot(let cut):   // `cut` slices are gone from the thin end
            c.clip(to: CGRect(x: 0, y: 0, width: 232 - Double(cut) * 30, height: 256))
            for (x, y) in [(20.0, 160.0), (8, 128), (20, 96)] { let p = CGMutablePath(); p.move(to: CGPoint(x: 62, y: 128)); p.addLine(to: CGPoint(x: x + 8, y: y)); line(p, plum, 32); line(p, rgb(0x5DAE58), 16) }
            let p = CGMutablePath(); p.move(to: CGPoint(x: 62, y: 84)); p.addCurve(to: CGPoint(x: 238, y: 128), control1: CGPoint(x: 120, y: 76), control2: CGPoint(x: 220, y: 104)); p.addCurve(to: CGPoint(x: 62, y: 172), control1: CGPoint(x: 220, y: 152), control2: CGPoint(x: 120, y: 180)); p.addQuadCurve(to: CGPoint(x: 62, y: 84), control: CGPoint(x: 44, y: 128))
            fill(p, rgb(0xFF8A2E)); inside(p) { fill(box(40, 136, 180, 18, 9), rgb(0xFFB06A)); for x in [98.0, 138, 178] { fill(box(x, 84, 6, 30, 3), rgb(0xE0701C)) } }; line(p, plum, 11)
            if cut > 0 { let e = CGMutablePath(); let x = 229 - Double(cut) * 30; e.move(to: CGPoint(x: x, y: 88)); e.addLine(to: CGPoint(x: x, y: 168)); c.setLineCap(.butt); c.saveGState(); c.addPath(p); c.clip(); c.setLineWidth(9); c.setStrokeColor(plum); c.addPath(e); c.strokePath(); c.restoreGState() }
        case .half(let f, let n):
            c.saveGState(); c.clip(to: CGRect(x: n == 0 ? 0 : 128, y: 0, width: 128, height: 256)); c.draw(PropArt.food(f, 0).image, in: CGRect(x: 0, y: 0, width: 256, height: 256)); c.restoreGState()
            c.setBlendMode(.sourceAtop); fill(box(n == 0 ? 117 : 128, 0, 11, 256, 0), plum)
        case .balloon(let n):
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 128, y: 74)); tail.addCurve(to: CGPoint(x: 126, y: 4), control1: CGPoint(x: 146, y: 50), control2: CGPoint(x: 108, y: 30)); line(tail, rgb(0xFFFFFF, 0.9), 5)
            let k = CGMutablePath(); k.move(to: CGPoint(x: 128, y: 84)); k.addLine(to: CGPoint(x: 114, y: 66)); k.addLine(to: CGPoint(x: 142, y: 66)); k.closeSubpath(); let b = oval(128, 164, 140, 162)
            line(k, plum, 14); line(b, plum, 18); let col = rgb([0xFF6B8A, 0x5BB8F5, 0xFFD24D, 0x7ED08A, 0xB08CF0, 0xFF9A4D][n % 6]); fill(k, col); fill(b, col); fill(oval(102, 196, 30, 44), rgb(0xFFFFFF, 0.7))
        case .radio:
            let handle = box(74, 128, 108, 56, 24); line(handle, plum, 22); line(handle, rgb(0xB9A7E8), 9)
            let b = box(12, 14, 232, 136, 30); fill(b, rgb(0xFF7FA6)); inside(b) { fill(box(0, 0, 256, 44, 0), rgb(0xE05F8C)); fill(box(20, 128, 216, 14, 7), rgb(0xFFC2D6)) }; line(b, plum, 10)
            for x in [68.0, 188] { let o = oval(x, 74, 82, 82); fill(o, rgb(0x4A3A66)); line(o, plum, 7); fill(oval(x, 74, 46, 46), rgb(0x8E7BC4)); fill(oval(x, 74, 18, 18), rgb(0xFFF1D0)) }
            fill(box(114, 92, 28, 30, 6), rgb(0xFFF1D0)); fill(box(114, 54, 28, 14, 6), rgb(0xFFD24D))
        case .logs:
            for (a, x) in [(0.24, 128.0), (-0.24, 128)] { c.saveGState(); c.translateBy(x: x, y: 52); c.rotate(by: a); let b = box(-104, -20, 208, 40, 18); line(b, plum, 14); fill(b, rgb(0x9A6238)); fill(box(-70, 4, 90, 6, 3), rgb(0x7A4A28)); fill(oval(92, 0, 20, 34), rgb(0xF0CB95)); fill(oval(-92, 0, 20, 34), rgb(0xF0CB95)); c.restoreGState() }
        case .blaze(let n):
            func flame(_ k: Double, _ lean: Double) -> CGPath {
                let p = CGMutablePath(), x = 92.0; p.move(to: CGPoint(x: x, y: 12)); p.addCurve(to: CGPoint(x: x + lean, y: 12 + 226 * k), control1: CGPoint(x: x + 122 * k, y: 16), control2: CGPoint(x: x + 46 * k + lean, y: 12 + 130 * k))
                p.addCurve(to: CGPoint(x: x, y: 12), control1: CGPoint(x: x - 26 * k + lean, y: 12 + 150 * k), control2: CGPoint(x: x - 130 * k, y: 20)); return p
            }
            let d = [-14.0, 12, 2][n % 3], side = CGMutablePath(); side.addPath(flame(0.62, 40 + d)); let other = CGMutablePath(); other.addPath(flame(0.55, -42 + d)); let whole = flame(1, d).union(side).union(other)
            line(whole, plum, 13); fill(whole, rgb(0xFF6A2B)); fill(flame(0.72, d * 0.8), rgb(0xFFA630)); fill(flame(0.46, d * 0.5), rgb(0xFFE07A)); fill(flame(0.24, 0), rgb(0xFFFBE0))
        case .glow: glow(128, 128, 126, rgb(0xFFB84A, 0.55), rgb(0xFFB84A, 0))
        case .cord: fill(box(0, 0, 64, 16, 0), rgb(0xFFFFFF, 0.92))
        case .stick: fill(box(0, 0, 64, 16, 0), rgb(0x6B3F26))
        case .marshmallow: let b = box(56, 44, 144, 168, 50); line(b, plum, 22); fill(b, rgb(0xFFF8EE)); inside(b) { fill(box(56, 40, 144, 40, 0), rgb(0xE8B67A)); fill(oval(98, 170, 34, 44), rgb(0xFFFFFF)) }
        case .trampoline:
            for (x, y) in [(58.0, 108.0), (342, 108), (134, 62), (266, 62)] { let p = CGMutablePath(); p.move(to: CGPoint(x: x, y: y + 74)); p.addLine(to: CGPoint(x: x, y: y)); line(p, plum, 26); line(p, rgb(0xB9C4DA), 13) }
            let e = oval(200, 212, 360, 232); line(e, plum, 14); fill(e, rgb(0x4DB6F0)); inside(e) { fill(oval(200, 220, 340, 212), rgb(0x7CCBF5)) }; let m = oval(200, 214, 282, 172); fill(m, rgb(0x3D3550)); line(m, plum, 7); fill(oval(200, 222, 236, 134), rgb(0x514670))
            for n in 0..<18 { let a = Double(n) / 18 * 2 * .pi, p = CGMutablePath(); p.move(to: CGPoint(x: 200 + cos(a) * 141, y: 214 + sin(a) * 86)); p.addLine(to: CGPoint(x: 200 + cos(a) * 163, y: 213 + sin(a) * 101)); line(p, rgb(0xFFFFFF, 0.8), 4) }
        case .gift, .boxOpen:
            if self == .boxOpen { let b = box(34, 146, 188, 44, 8); line(b, plum, 14); fill(b, rgb(0x7A3A78)) }
            let b = box(34, 22, 188, 140, 18); line(b, plum, 16); fill(b, rgb(0x6FC3F5)); inside(b) { fill(box(108, 0, 40, 200, 0), rgb(0xFF6B8A)); fill(box(196, 0, 40, 200, 0), rgb(0x2E6FA8, 0.22)) }
            if self == .gift { PropArt.lid.paint(c, CGRect(x: 0, y: 34, width: 256, height: 256)) }
        case .lid:
            let b = box(22, 92, 212, 50, 14); line(b, plum, 16); fill(b, rgb(0x8AD2F9)); fill(box(108, 92, 40, 50, 0), rgb(0xFF6B8A)); line(b, plum, 5)
            for d in [-1.0, 1] { let p = CGMutablePath(); p.move(to: CGPoint(x: 128, y: 146)); p.addCurve(to: CGPoint(x: 128, y: 146), control1: CGPoint(x: 128 + d * 30, y: 236), control2: CGPoint(x: 128 + d * 122, y: 168)); line(p, plum, 30); line(p, rgb(0xFF6B8A), 14) }; line(oval(128, 150, 22, 20), plum, 12); fill(oval(128, 150, 26, 24), rgb(0xFF8FA8))
        case .bunny:
            for d in [-1.0, 1] { c.saveGState(); c.translateBy(x: 128 + d * 26, y: 168); c.rotate(by: -d * 0.16); let e = oval(0, 38, 36, 100); line(e, plum, 14); fill(e, rgb(0xFFF8F0)); fill(oval(0, 38, 16, 68), rgb(0xFFB3C8)); c.restoreGState() }
            let body = oval(128, 62, 128, 100), head = oval(128, 128, 116, 100), all = body.union(head); line(all, plum, 15); fill(all, rgb(0xFFF8F0)); fill(oval(128, 48, 74, 60), rgb(0xFFEBDD))
            for d in [-1.0, 1] { fill(oval(128 + d * 26, 134, 14, 20), rgb(0x3D1A2E)); fill(oval(128 + d * 24, 139, 5, 6), rgb(0xFFFFFF)); fill(oval(128 + d * 42, 114, 20, 13), rgb(0xFFB3C8, 0.9)); fill(oval(128 + d * 30, 18, 46, 24), rgb(0xFFF8F0)); line(oval(128 + d * 30, 18, 46, 24), plum, 6) }; fill(oval(128, 117, 13, 9), rgb(0xFF7FA0))
        case .cake:
            for (x, col) in [(88.0, 0x5BB8F5), (128, 0xFFD24D), (168, 0x7ED08A)] { let b = box(x - 7, 150, 14, 50, 5); line(b, plum, 9); fill(b, rgb(col)); fill(oval(x, 214, 18, 28), rgb(0xFF9A3D)); fill(oval(x, 210, 9, 14), rgb(0xFFF0A0)) }
            let b = box(28, 20, 200, 136, 26); line(b, plum, 16); fill(b, rgb(0xFFE0B0)); inside(b) { fill(box(0, 72, 256, 18, 0), rgb(0xFF8FB0)); fill(box(0, 116, 256, 60, 0), rgb(0xFF9CC2)); for x in [44.0, 86, 128, 170, 212] { fill(oval(x, 114, 38, 40), rgb(0xFF9CC2)) }; for (x, y) in [(60.0, 134.0), (104, 140), (150, 132), (196, 138)] { fill(oval(x, y, 9, 9), rgb(0xFFFFFF)) } }
        case .duckling:
            for x in [106.0, 142] { let b = box(x - 12, 8, 34, 22, 9); line(b, plum, 9); fill(b, rgb(0xFF9A3D)) }
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 62, y: 104)); tail.addLine(to: CGPoint(x: 18, y: 124)); tail.addLine(to: CGPoint(x: 48, y: 62)); tail.closeSubpath()
            let all = oval(112, 82, 150, 118).union(oval(160, 168, 122, 116)).union(tail); line(all, plum, 16); fill(all, rgb(0xFFD84D)); inside(all) { fill(oval(108, 26, 190, 60), rgb(0xF2AE36, 0.55)) }
            let wing = oval(92, 84, 78, 50); fill(wing, rgb(0xFFC52E)); line(wing, rgb(0xD9922A), 5); let beak = oval(224, 156, 48, 26); line(beak, plum, 10); fill(beak, rgb(0xFF8A2E)); fill(oval(182, 180, 17, 23), rgb(0x3D1A2E)); fill(oval(185, 186, 6, 7), rgb(0xFFFFFF)); fill(oval(166, 150, 26, 16), rgb(0xFF9A8A, 0.8))
        case .puddle:
            func blob(_ r: Double) -> CGPath { let p = CGMutablePath(); for n in 0...90 { let a = Double(n) / 90 * 2 * .pi, k = r * (1 + 0.07 * sin(a * 3 + 1) + 0.04 * sin(a * 5)), q = CGPoint(x: 200 + cos(a) * k, y: 200 + sin(a) * k); n == 0 ? p.move(to: q) : p.addLine(to: q) }; p.closeSubpath(); return p }
            fill(blob(176), rgb(0x3E8FC4)); fill(blob(162), rgb(0x63B8E6)); inside(blob(162)) { glow(186, 226, 130, rgb(0xC2EEFC, 0.9), rgb(0x7CCBF0, 0)) }; for (x, y, l) in [(112.0, 256.0, 56.0), (236, 144, 60)] { let p = CGMutablePath(); p.move(to: CGPoint(x: x, y: y)); p.addQuadCurve(to: CGPoint(x: x + l, y: y), control: CGPoint(x: x + l / 2, y: y + 14)); line(p, rgb(0xFFFFFF, 0.8), 9) }
        case .snowball: let e = oval(128, 128, 216, 212); line(e, plum, 14); fill(e, rgb(0xFFFFFF)); inside(e) { glow(104, 156, 172, rgb(0xFFFFFF), rgb(0xB9CDEE)) }
        case .snowhead:   // head, carrot nose, coal eyes, scarf and hat
            let e = oval(128, 92, 160, 152); line(e, plum, 13); fill(e, rgb(0xFFFFFF)); inside(e) { glow(110, 112, 126, rgb(0xFFFFFF), rgb(0xBFD1F0)) }
            for d in [-1.0, 1] { fill(oval(128 + d * 30, 108, 17, 19), rgb(0x2B2340)); fill(oval(128 + d * 52, 84, 24, 15), rgb(0xFFB3C8, 0.8)) }; let nose = CGMutablePath(); nose.move(to: CGPoint(x: 122, y: 100)); nose.addLine(to: CGPoint(x: 186, y: 84)); nose.addLine(to: CGPoint(x: 122, y: 78)); nose.closeSubpath(); line(nose, plum, 9); fill(nose, rgb(0xFF8A2E))
            let s = box(56, 8, 144, 30, 14); line(s, plum, 11); fill(s, rgb(0xE8505C)); let brim = box(46, 152, 164, 20, 10), top = box(78, 160, 100, 78, 12); line(brim, plum, 13); line(top, plum, 13); fill(top, rgb(0x3A3150)); fill(brim, rgb(0x3A3150)); fill(box(78, 172, 100, 18, 0), rgb(0xE8505C))
        case .kite:
            let k = CGMutablePath(); k.addLines(between: [CGPoint(x: 128, y: 310), CGPoint(x: 218, y: 214), CGPoint(x: 128, y: 90), CGPoint(x: 38, y: 214)]); k.closeSubpath()
            let t = CGMutablePath(); t.move(to: CGPoint(x: 128, y: 92)); t.addCurve(to: CGPoint(x: 134, y: 8), control1: CGPoint(x: 168, y: 62), control2: CGPoint(x: 96, y: 40)); line(t, plum, 8)
            for (x, y, col) in [(141.0, 62.0, 0xFFD24D), (120, 32, 0x5BB8F5)] { let b = CGMutablePath(); b.addLines(between: [CGPoint(x: x - 20, y: y + 11), CGPoint(x: x + 20, y: y - 11), CGPoint(x: x + 20, y: y + 11), CGPoint(x: x - 20, y: y - 11)]); b.closeSubpath(); line(b, plum, 9); fill(b, rgb(col)) }
            line(k, plum, 16); inside(k) { fill(box(0, 0, 128, 214, 0), rgb(0xFFD24D)); fill(box(128, 0, 128, 214, 0), rgb(0x5BB8F5)); fill(box(0, 214, 128, 110, 0), rgb(0xFF6B6B)); fill(box(128, 214, 128, 110, 0), rgb(0x7ED08A)) }; let x = CGMutablePath(); x.move(to: CGPoint(x: 128, y: 306)); x.addLine(to: CGPoint(x: 128, y: 94)); x.move(to: CGPoint(x: 42, y: 214)); x.addLine(to: CGPoint(x: 214, y: 214)); line(x, plum, 6)
        case .bloom(let n):
            let stem = CGMutablePath(); stem.move(to: CGPoint(x: 128, y: 14)); stem.addQuadCurve(to: CGPoint(x: 128, y: 150), control: CGPoint(x: 116, y: 80)); line(stem, plum, 22); line(stem, rgb(0x5DAE58), 11)
            for d in [-1.0, 1] { let p = CGMutablePath(); p.move(to: CGPoint(x: 124, y: 36)); p.addQuadCurve(to: CGPoint(x: 126 + d * 64, y: 84), control: CGPoint(x: 126 + d * 66, y: 34)); p.addQuadCurve(to: CGPoint(x: 124, y: 36), control: CGPoint(x: 126 + d * 16, y: 78)); line(p, plum, 11); fill(p, rgb(0x6CBF66)) }
            let col = rgb([0xFF8FB8, 0xFFD24D, 0x8FA8FF, 0xFF8A5C][n % 4]), petals = n % 4 == 1 ? 8 : n % 4 == 2 ? 5 : 6
            for pass in 0...1 { for k in 0..<petals { let a = Double(k) / Double(petals) * 2 * .pi + .pi / 2, e = oval(128 + cos(a) * 42, 176 + sin(a) * 42, 54, 54); pass == 0 ? line(e, plum, 15) : fill(e, col) } }; fill(oval(128, 176, 52, 52), rgb(n % 4 == 1 ? 0xA0622E : 0xFFE07A)); fill(oval(118, 186, 16, 12), rgb(0xFFFFFF, 0.6))
        case .burst:
            for (ring, r, col) in [(0, 104.0, 0xFF6B8A), (1, 70.0, 0xFFD24D), (2, 38.0, 0x5BB8F5)] { for n in 0..<10 { let a = Double(n) / 10 * 2 * .pi + Double(ring) * 0.31, p = CGMutablePath(); p.move(to: CGPoint(x: 128 + cos(a) * r * 0.72, y: 128 + sin(a) * r * 0.72)); p.addLine(to: CGPoint(x: 128 + cos(a) * r, y: 128 + sin(a) * r)); line(p, plum, 19); line(p, rgb(col), 10) } }
        case .tubBack:
            let e = oval(200, 168, 366, 128); line(e, plum, 14); fill(e, rgb(0xE8F1FB)); fill(oval(200, 164, 322, 98), rgb(0x7CCBF0))
        case .tubFront:
            for x in [92.0, 308] { let f = oval(x, 22, 46, 34); line(f, plum, 12); fill(f, rgb(0xFFCF5A)) }
            let p = CGMutablePath(); p.move(to: CGPoint(x: 17, y: 166)); p.addCurve(to: CGPoint(x: 383, y: 166), control1: CGPoint(x: 80, y: 84), control2: CGPoint(x: 320, y: 84)); p.addCurve(to: CGPoint(x: 296, y: 28), control1: CGPoint(x: 380, y: 90), control2: CGPoint(x: 350, y: 34)); p.addLine(to: CGPoint(x: 104, y: 28)); p.addCurve(to: CGPoint(x: 17, y: 166), control1: CGPoint(x: 50, y: 34), control2: CGPoint(x: 20, y: 90)); p.closeSubpath()
            line(p, plum, 14); fill(p, rgb(0xFFF8F4)); inside(p) { fill(box(0, 16, 400, 42, 0), rgb(0xFFB3CC)); fill(oval(84, 96, 26, 70), rgb(0xFFFFFF)) }
            for (x, y, r) in [(70.0, 140.0, 48.0), (112, 120, 56), (164, 112, 48), (212, 108, 60), (262, 114, 48), (308, 124, 56), (344, 146, 42)] { let e = oval(x, y, r, r); line(e, rgb(0xA9C6EC), 7) }
            for (x, y, r) in [(70.0, 140.0, 48.0), (112, 120, 56), (164, 112, 48), (212, 108, 60), (262, 114, 48), (308, 124, 56), (344, 146, 42)] { fill(oval(x, y, r, r), rgb(0xFFFFFF)) }
        case .tubIcon: PropArt.tubBack.paint(c, CGRect(x: 0, y: 46, width: 256, height: 161)); PropArt.tubFront.paint(c, CGRect(x: 0, y: 46, width: 256, height: 161))
        case .bullet:   // a copper nose with a hot streak behind it
            for (y, h, a) in [(8.0, 32.0, 0.35), (16, 16, 0.9)] {
                c.saveGState(); c.addPath(box(0, y, 236, h, h / 2)); c.clip()
                c.drawLinearGradient(CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [rgb(0xFFB02E, 0), rgb(0xFFF3B8, a)] as CFArray, locations: nil)!, start: .zero, end: CGPoint(x: 236, y: 0), options: []); c.restoreGState()
            }
            let p = CGMutablePath(); p.move(to: CGPoint(x: 198, y: 11)); p.addLine(to: CGPoint(x: 226, y: 11)); p.addQuadCurve(to: CGPoint(x: 226, y: 37), control: CGPoint(x: 272, y: 24)); p.addLine(to: CGPoint(x: 198, y: 37)); p.closeSubpath(); line(p, plum, 7); fill(p, rgb(0xD98A4A))
        case .casing, .longCasing:   // an empty brass case, open at the front
            let w = self == .casing ? 168.0 : 216, h = self == .casing ? 88.0 : 72, x = 128 - w / 2, y = 128 - h / 2, b = box(x, y, w, h, 12); line(b, plum, 26); fill(b, rgb(0xE8B23C))
            inside(b) { fill(box(x, y + h * 0.60, w, h * 0.22, 0), rgb(0xFFE9A0)); fill(box(x, y, w, h * 0.22, 0), rgb(0xB57A1E)); fill(box(x + 20, y, 10, h, 0), rgb(0x9A6418)) }
            fill(oval(x + w, 128, 30, h - 8), rgb(0x4A2A18))
        case .baseball:
            let e = oval(128, 128, 208, 208); line(e, plum, 20); fill(e, rgb(0xFFFDF6)); inside(e) { for d in [-1.0, 1] { line(oval(128 + d * 128, 128, 160, 190), rgb(0xE0454C), 10) } }
        case .rocket:
            for d in [-1.0, 1] { let f = CGMutablePath(); f.addLines(between: [CGPoint(x: 70, y: 128), CGPoint(x: 26, y: 128 + d * 60), CGPoint(x: 92, y: 128 + d * 26)]); f.closeSubpath(); line(f, plum, 13); fill(f, rgb(0x5F7350)) }
            let p = CGMutablePath(); p.move(to: CGPoint(x: 44, y: 98)); p.addLine(to: CGPoint(x: 170, y: 98)); p.addQuadCurve(to: CGPoint(x: 240, y: 128), control: CGPoint(x: 216, y: 104)); p.addQuadCurve(to: CGPoint(x: 170, y: 158), control: CGPoint(x: 216, y: 152)); p.addLine(to: CGPoint(x: 44, y: 158)); p.closeSubpath(); line(p, plum, 15); fill(p, rgb(0xD5DCEA)); inside(p) { fill(box(172, 0, 90, 256, 0), rgb(0x4A4B55)); fill(box(58, 0, 20, 256, 0), rgb(0x5F7350)) }
        case .sunflower:
            let stem = CGMutablePath(); stem.move(to: CGPoint(x: 114, y: 4)); stem.addQuadCurve(to: CGPoint(x: 114, y: 262), control: CGPoint(x: 98, y: 130)); line(stem, plum, 26); line(stem, rgb(0x5DAE58), 14)
            for (d, y) in [(-1.0, 84.0), (1, 128)] { let p = CGMutablePath(); p.move(to: CGPoint(x: 108, y: y)); p.addQuadCurve(to: CGPoint(x: 110 + d * 88, y: y + 48), control: CGPoint(x: 110 + d * 78, y: y - 14)); p.addQuadCurve(to: CGPoint(x: 108, y: y), control: CGPoint(x: 110 + d * 22, y: y + 56)); line(p, plum, 13); fill(p, rgb(0x6CBF66)) }
            for pass in 0...1 { for k in 0..<12 { let a = Double(k) / 12 * 2 * .pi; c.saveGState(); c.translateBy(x: 114 + cos(a) * 68, y: 278 + sin(a) * 68); c.rotate(by: a); let e = oval(0, 0, 64, 38); pass == 0 ? line(e, plum, 15) : fill(e, rgb(k % 2 == 0 ? 0xFFD23C : 0xFFBE2E)); c.restoreGState() } }
            fill(oval(114, 278, 100, 100), rgb(0x8A5228)); for d in [-1.0, 1] { fill(oval(114 + d * 18, 288, 11, 15), rgb(0x2B1420)); fill(oval(114 + d * 32, 270, 16, 11), rgb(0xFF9A8A, 0.7)) }; let m = CGMutablePath(); m.addArc(center: CGPoint(x: 114, y: 276), radius: 15, startAngle: .pi * 1.15, endAngle: .pi * 1.85, clockwise: false); line(m, rgb(0x2B1420), 6)
        case .pot:
            let p = CGMutablePath(); p.addLines(between: [CGPoint(x: 46, y: 170), CGPoint(x: 210, y: 170), CGPoint(x: 178, y: 20), CGPoint(x: 78, y: 20)]); p.closeSubpath(); line(p, plum, 20); fill(p, rgb(0xE0784A)); inside(p) { fill(box(160, 0, 60, 200, 0), rgb(0x8A3A2A, 0.25)) }; let e = box(26, 160, 204, 58, 16); line(e, plum, 18); fill(e, rgb(0xF08C5C))
        case .fish:
            let tail = CGMutablePath(); tail.addLines(between: [CGPoint(x: 84, y: 128), CGPoint(x: 18, y: 186), CGPoint(x: 34, y: 128), CGPoint(x: 18, y: 70)]); tail.closeSubpath(); let b = oval(146, 128, 172, 112), all = b.union(tail); line(all, plum, 18); fill(all, rgb(0xFF9A4D)); inside(b) { fill(oval(150, 84, 190, 70), rgb(0xFFD9A0)); for x in [104.0, 146] { fill(box(x, 40, 18, 180, 0), rgb(0xFFF4E4)) } }
            fill(oval(198, 144, 26, 28), rgb(0xFFFFFF)); fill(oval(201, 143, 14, 17), rgb(0x3D1A2E)); let fin = oval(132, 116, 40, 26); fill(fin, rgb(0xE8702E))
        case .bobber: let e = oval(128, 116, 176, 176); line(e, plum, 26); fill(e, rgb(0xFFFFFF)); inside(e) { fill(box(0, 116, 256, 140, 0), rgb(0xE8454F)) }; let s = box(116, 204, 24, 44, 8); fill(s, plum)
        case .cloud:
            let all = [(oval(96, 74, 136, 104)), oval(200, 82, 180, 128), oval(306, 72, 136, 100), oval(150, 118, 120, 104), oval(246, 122, 128, 108)].reduce(box(60, 26, 280, 70, 34)) { $0.union($1) }
            line(all, plum, 13); fill(all, rgb(0xB9C6E4)); inside(all) { for (x, y, w, h) in [(150.0, 136.0, 108.0, 74.0), (246, 142, 114, 74), (92, 92, 104, 60), (306, 92, 104, 56), (200, 100, 200, 60)] { fill(oval(x, y, w, h), rgb(0xE4ECFA)) } }
        case .food(let f, let bites):
            func finish(_ holes: [(Double, Double)], _ shape: CGPath, _ paint: () -> Void) {
                // Outline follows the bites: cut them out of the shape first
                var s = shape
                if #available(macOS 13, *) { for (x, y) in holes.prefix(bites) { for d in [(0.0, 0.0), (22.0, 24.0), (-22, 20)] { s = s.subtracting(oval(x + d.0, y + d.1, 78, 70)) } } }
                line(s, plum, 20); inside(s, paint)
            }
            switch f {
            case .bread:
                let p = CGMutablePath(); p.addPath(box(46, 24, 164, 140, 22)); let top = CGMutablePath(); top.addPath(oval(82, 164, 104, 92)); top.addPath(oval(174, 164, 104, 92)); top.addPath(oval(128, 172, 100, 92))
                finish([(200, 200), (118, 206), (50, 176)], p.union(top)) {
                    fill(box(0, 0, 256, 256, 0), rgb(0xD98B45)); fill(box(62, 40, 132, 130, 16), rgb(0xFFE4B0)); fill(oval(86, 162, 74, 62), rgb(0xFFE4B0)); fill(oval(170, 162, 74, 62), rgb(0xFFE4B0)); fill(oval(128, 168, 74, 66), rgb(0xFFE4B0))
                    for (x, y) in [(96.0, 92.0), (152, 74), (136, 132), (90, 140), (168, 118)] { fill(oval(x, y, 11, 8), rgb(0xF0C68A)) }
                }
            case .melon:
                let p = CGMutablePath(); p.move(to: CGPoint(x: 20, y: 96)); p.addArc(center: CGPoint(x: 128, y: 120), radius: 108, startAngle: .pi * 1.07, endAngle: .pi * 1.93, clockwise: false); p.addLine(to: CGPoint(x: 128, y: 226)); p.closeSubpath()
                finish([(142, 212), (92, 150), (176, 140)], p) {
                    fill(box(0, 0, 256, 256, 0), rgb(0x4FAE5A)); fill(oval(128, 126, 204, 196), rgb(0xE9F7C8)); fill(oval(128, 130, 186, 178), rgb(0xFF5D6C)); fill(box(0, 126, 256, 130, 0), rgb(0xFF5D6C))
                    for (x, y) in [(92.0, 84.0), (128, 68), (164, 84), (110, 122), (148, 120), (128, 164)] { fill(oval(x, y, 11, 17), rgb(0x3D1A2E)) }
                }
            case .log:
                finish([], box(18, 76, 220, 104, 40)) { fill(box(0, 0, 256, 256, 0), rgb(0x9A6238)); for (x, y, l) in [(60.0, 152.0, 90.0), (90, 128, 110), (54, 104, 80), (150, 94, 60)] { fill(box(x, y, l, 7, 3), rgb(0x7A4A28)) }; fill(oval(214, 128, 52, 104), rgb(0xF0CB95)); line(oval(214, 128, 28, 60), rgb(0xD9A45F), 6); fill(oval(214, 128, 8, 18), rgb(0xD9A45F)) }
            case .cookie:
                finish([(206, 194), (120, 216), (212, 96)], oval(128, 122, 204, 196)) {
                    fill(box(0, 0, 256, 256, 0), rgb(0xE2A45F)); glow(108, 152, 130, rgb(0xF6C98A), rgb(0xD9954F))
                    for (x, y, r) in [(84.0, 148.0, 30.0), (142, 164, 24), (104, 92, 26), (160, 104, 32), (126, 124, 18), (70, 108, 17)] { fill(oval(x, y, r, r * 0.9), rgb(0x5B2D2A)); fill(oval(x - r * 0.15, y + r * 0.18, r * 0.35, r * 0.25), rgb(0x9A5E50)) }
                }
            }
        }
    }
}
private extension CGPath { func copy(using t: [CGAffineTransform]) -> CGPath? { var m = t[0]; return copy(using: &m) } }
