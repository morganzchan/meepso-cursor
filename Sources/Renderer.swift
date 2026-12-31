import AppKit
import QuartzCore

/// Small pictures drawn once in code and reused by every particle.
enum Stamps {
    private static var cache: [Stamp: CGImage] = [:]
    static func image(_ s: Stamp) -> CGImage {
        if let i = cache[s] { return i }
        let size = s == .honk || s == .eep || s == .ribbit ? CGSize(width: 216, height: 80) : s == .rainbow || s == .neon || MoreStamps.ribbons[s] != nil ? CGSize(width: 48, height: 88) : s == .ripple ? CGSize(width: 160, height: 160) : CGSize(width: 64, height: 64)
        let c = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        draw(s, c, size)
        let i = c.makeImage()!; cache[s] = i; return i
    }
    private static var words: [String: CGImage] = [:]
    /// What an animal says, in the same letters as the goose's honk.
    static func word(_ t: String) -> CGImage {
        if let i = words[t] { return i }
        let c = CGContext(data: nil, width: 216, height: 80, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        letters(t, t.count < 6 ? 52 : t.count < 7 ? 46 : 40, .white, c, CGSize(width: 216, height: 80)); let i = c.makeImage()!; words[t] = i; return i
    }
    private static func letters(_ t: String, _ font: Double, _ fill: NSColor, _ c: CGContext, _ size: CGSize) {
            NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
            let f = NSFont.systemFont(ofSize: font, weight: .black)
            let r = NSFont(descriptor: f.fontDescriptor.withDesign(.rounded) ?? f.fontDescriptor, size: font) ?? f
            let at = NSAttributedString(string: t, attributes: [.font: r, .foregroundColor: fill, .strokeColor: NSColor(white: 0.1, alpha: 1), .strokeWidth: -7])
            let z = at.size(); at.draw(at: CGPoint(x: (size.width - z.width) / 2, y: (size.height - z.height) / 2))
            NSGraphicsContext.restoreGraphicsState()
    }
    private static func color(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }

    private static func draw(_ s: Stamp, _ c: CGContext, _ size: CGSize) {
        func ellipse(_ x: Double, _ y: Double, _ w: Double, _ h: Double) { c.fillEllipse(in: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)) }
        func outlined(_ path: CGPath, _ fill: CGColor, _ width: Double = 5) {
            c.setLineJoin(.round); c.setLineWidth(width); c.setStrokeColor(color(0.1, 0.1, 0.12)); c.addPath(path); c.strokePath()
            c.setFillColor(fill); c.addPath(path); c.fillPath()
        }
        func light(_ path: CGPath, _ fill: CGColor) {   // a pale edge keeps footprints visible on dark backgrounds
            c.setLineJoin(.round); c.setLineWidth(6); c.setStrokeColor(color(1, 1, 1, 0.8)); c.addPath(path); c.strokePath(); c.setFillColor(fill); c.addPath(path); c.fillPath()
        }
        func star(_ points: Int, _ inner: Double) -> CGPath {
            let p = CGMutablePath()
            for n in 0..<(points * 2) {
                let r = n % 2 == 0 ? 27.0 : inner, a = Double(n) / Double(points) * .pi + .pi / 2
                let q = CGPoint(x: 32 + cos(a) * r, y: 32 + sin(a) * r); n == 0 ? p.move(to: q) : p.addLine(to: q)
            }
            p.closeSubpath(); return p
        }
        func text(_ t: String, _ font: Double, _ fill: NSColor) { letters(t, font, fill, c, size) }
        if MoreStamps.draw(s, c, size) { return }
        switch s {
        case .gooseFoot:   // points up = direction of travel; light edge keeps it visible on dark backgrounds
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 32, y: 6)); p.addLine(to: CGPoint(x: 8, y: 46)); p.addQuadCurve(to: CGPoint(x: 32, y: 58), control: CGPoint(x: 23, y: 40))
            p.addQuadCurve(to: CGPoint(x: 56, y: 46), control: CGPoint(x: 41, y: 40)); p.closeSubpath()
            c.setLineJoin(.round); c.setLineWidth(6); c.setStrokeColor(color(1, 1, 1, 0.8)); c.addPath(p); c.strokePath()
            c.setFillColor(color(0.95, 0.5, 0.12)); c.addPath(p); c.fillPath()
        case .paw:
            for pass in 0...1 {
                c.setFillColor(pass == 0 ? color(1, 1, 1, 0.8) : color(0.32, 0.25, 0.22)); let g = pass == 0 ? 5.0 : 0
                ellipse(32, 22, 30 + g, 24 + g); ellipse(11, 38, 11 + g, 15 + g); ellipse(24, 50, 11 + g, 16 + g); ellipse(40, 50, 11 + g, 16 + g); ellipse(53, 38, 11 + g, 15 + g)
            }
        case .heart:
            let p = CGMutablePath(); p.move(to: CGPoint(x: 32, y: 8))
            p.addCurve(to: CGPoint(x: 32, y: 46), control1: CGPoint(x: -10, y: 36), control2: CGPoint(x: 14, y: 70))
            p.addCurve(to: CGPoint(x: 32, y: 8), control1: CGPoint(x: 50, y: 70), control2: CGPoint(x: 74, y: 36))
            c.setLineWidth(5); c.setStrokeColor(color(1, 1, 1, 0.8)); c.addPath(p); c.strokePath(); c.setFillColor(color(1, 0.35, 0.5)); c.addPath(p); c.fillPath()
        case .cloud, .dust:
            let g = CGGradient(colorsSpace: nil, colors: [color(1, 1, 1), color(0.93, 0.95, 1, 0.9), color(0.72, 0.78, 0.9, 0)] as CFArray, locations: [0, 0.6, 1])!
            c.drawRadialGradient(g, startCenter: CGPoint(x: 32, y: 32), startRadius: 0, endCenter: CGPoint(x: 32, y: 32), endRadius: 32, options: [])
        case .rainbow:
            let cols = [color(0.6, 0.35, 0.95), color(0.25, 0.55, 1), color(0.25, 0.8, 0.4), color(1, 0.88, 0.2), color(1, 0.58, 0.15), color(0.98, 0.25, 0.3)]
            for (n, col) in cols.enumerated() { c.setFillColor(col); c.fill(CGRect(x: 0, y: Double(n) * size.height / 6, width: size.width, height: size.height / 6)) }
        case .sparkle: outlined(star(4, 8), color(1, 0.93, 0.5), 4)
        case .star: outlined(star(5, 12), color(1, 0.82, 0.2))
        case .zed: text("Z", 48, NSColor(srgbRed: 0.75, green: 0.87, blue: 1, alpha: 1))
        case .drop:
            let p = CGMutablePath(); p.move(to: CGPoint(x: 32, y: 60)); p.addCurve(to: CGPoint(x: 32, y: 6), control1: CGPoint(x: 66, y: 22), control2: CGPoint(x: 54, y: 6)); p.addCurve(to: CGPoint(x: 32, y: 60), control1: CGPoint(x: 10, y: 6), control2: CGPoint(x: -2, y: 22))
            c.setLineWidth(4); c.setStrokeColor(color(0.2, 0.48, 0.72)); c.addPath(p); c.strokePath(); c.setFillColor(color(0.62, 0.88, 1)); c.addPath(p); c.fillPath(); c.setFillColor(color(1, 1, 1, 0.9)); ellipse(25, 25, 9, 13)
        case .ripple: c.setLineWidth(5); c.setStrokeColor(color(1, 1, 1, 0.85)); c.strokeEllipse(in: CGRect(x: 6, y: 6, width: 148, height: 148))
        case .note:
            for pass in 0...1 {
                let g = pass == 0 ? 7.0 : 0; c.setFillColor(pass == 0 ? color(0.42, 0.15, 0.36) : color(1, 0.62, 0.8)); c.setStrokeColor(pass == 0 ? color(0.42, 0.15, 0.36) : color(1, 0.62, 0.8))
                ellipse(18, 15, 19 + g, 15 + g); ellipse(46, 19, 19 + g, 15 + g); c.setLineJoin(.round); c.setLineCap(.round); c.setLineWidth(6 + g)
                c.move(to: CGPoint(x: 25, y: 16)); c.addLine(to: CGPoint(x: 25, y: 50)); c.addLine(to: CGPoint(x: 53, y: 54)); c.addLine(to: CGPoint(x: 53, y: 20)); c.strokePath()
            }
        case .crumb: outlined(CGPath(ellipseIn: CGRect(x: 10, y: 12, width: 44, height: 38), transform: nil), color(0.93, 0.7, 0.4), 6)
        case .track: c.setFillColor(color(0.20, 0.16, 0.24)); for y in [6.0, 38] { c.addPath(CGPath(roundedRect: CGRect(x: 10, y: y, width: 44, height: 17), cornerWidth: 7, cornerHeight: 7, transform: nil)); c.fillPath() }
        case .flash: outlined(star(8, 14), color(1, 0.86, 0.3), 4); c.setFillColor(color(1, 1, 0.9)); ellipse(32, 32, 20, 20)
        case .pop: c.setLineCap(.round); c.setLineWidth(6); c.setStrokeColor(color(1, 1, 1)); for n in 0..<8 { let a = Double(n) / 8 * 2 * .pi; c.move(to: CGPoint(x: 32 + cos(a) * 14, y: 32 + sin(a) * 14)); c.addLine(to: CGPoint(x: 32 + cos(a) * 27, y: 32 + sin(a) * 27)) }; c.strokePath()
        case .flame:
            let g = CGGradient(colorsSpace: nil, colors: [color(1, 0.97, 0.75), color(1, 0.75, 0.2), color(1, 0.38, 0.12, 0.9), color(1, 0.25, 0.1, 0)] as CFArray, locations: [0, 0.35, 0.7, 1])!
            c.drawRadialGradient(g, startCenter: CGPoint(x: 32, y: 32), startRadius: 0, endCenter: CGPoint(x: 32, y: 32), endRadius: 32, options: [])
        case .juice: c.setFillColor(color(1, 0.36, 0.42)); ellipse(32, 32, 50, 44); c.setFillColor(color(1, 0.8, 0.8)); ellipse(25, 40, 13, 10)
        case .love: draw(.heart, c, size)
        case .flower:
            for pass in 0...1 { c.setFillColor(pass == 0 ? color(1, 1, 1, 0.8) : color(1, 0.62, 0.80)); let g = pass == 0 ? 6.0 : 0; for n in 0..<5 { let a = Double(n) / 5 * 2 * .pi + .pi / 2; ellipse(32 + cos(a) * 15, 32 + sin(a) * 15, 21 + g, 21 + g) } }
            c.setFillColor(color(1, 0.84, 0.3)); ellipse(32, 32, 17, 17)
        case .leaf:
            let p = CGMutablePath(); p.move(to: CGPoint(x: 32, y: 58)); p.addCurve(to: CGPoint(x: 32, y: 12), control1: CGPoint(x: 60, y: 42), control2: CGPoint(x: 52, y: 16)); p.addCurve(to: CGPoint(x: 32, y: 58), control1: CGPoint(x: 12, y: 16), control2: CGPoint(x: 4, y: 42))
            light(p, color(0.40, 0.74, 0.36)); c.setLineCap(.round); c.setLineWidth(3.5); c.setStrokeColor(color(0.22, 0.50, 0.25)); c.move(to: CGPoint(x: 32, y: 5)); c.addLine(to: CGPoint(x: 32, y: 46))
            for (y, d) in [(22.0, 9.0), (32, 10)] { for k in [-1.0, 1] { c.move(to: CGPoint(x: 32, y: y)); c.addLine(to: CGPoint(x: 32 + k * d, y: y + 9)) } }; c.strokePath()
        case .frogFoot:   // three long toes with round tips
            let p = CGMutablePath(); p.addEllipse(in: CGRect(x: 22, y: 6, width: 20, height: 20))
            for a in [-0.75, 0, 0.75] { let e = CGPoint(x: 32 + sin(a) * 36, y: 15 + cos(a) * 36), w = CGVector(dx: cos(a) * 4.5, dy: -sin(a) * 4.5); p.move(to: CGPoint(x: 32 - w.dx, y: 15 - w.dy)); p.addLine(to: CGPoint(x: e.x - w.dx, y: e.y - w.dy)); p.addLine(to: CGPoint(x: e.x + w.dx, y: e.y + w.dy)); p.addLine(to: CGPoint(x: 32 + w.dx, y: 15 + w.dy)); p.closeSubpath(); p.addEllipse(in: CGRect(x: e.x - 7.5, y: e.y - 7.5, width: 15, height: 15)) }
            light(p.union(p), color(0.36, 0.56, 0.20))
        case .dinosaur:   // three clawed toes
            let p = CGMutablePath(); p.move(to: CGPoint(x: 32, y: 5)); p.addQuadCurve(to: CGPoint(x: 20, y: 24), control: CGPoint(x: 18, y: 8)); p.addLine(to: CGPoint(x: 6, y: 44)); p.addLine(to: CGPoint(x: 24, y: 35)); p.addLine(to: CGPoint(x: 32, y: 61)); p.addLine(to: CGPoint(x: 40, y: 35)); p.addLine(to: CGPoint(x: 58, y: 44)); p.addLine(to: CGPoint(x: 44, y: 24)); p.addQuadCurve(to: CGPoint(x: 32, y: 5), control: CGPoint(x: 46, y: 8)); p.closeSubpath(); light(p, color(0.27, 0.55, 0.38))
        case .shoe:
            for q in [CGRect(x: 19, y: 25, width: 27, height: 36), CGRect(x: 21, y: 4, width: 22, height: 17)] { light(CGPath(roundedRect: q, cornerWidth: 10, cornerHeight: 8, transform: nil), color(0.28, 0.27, 0.36)) }
            c.setFillColor(color(1, 1, 1, 0.55)); for y in [33.0, 41, 49] { c.fill(CGRect(x: 24, y: y, width: 17, height: 3)) }
        case .hoof:
            for k in [-1.0, 1] { let p = CGMutablePath(); p.move(to: CGPoint(x: 32 + k * 4, y: 56)); p.addQuadCurve(to: CGPoint(x: 32 + k * 24, y: 22), control: CGPoint(x: 32 + k * 26, y: 50)); p.addQuadCurve(to: CGPoint(x: 32 + k * 4, y: 12), control: CGPoint(x: 32 + k * 18, y: 6)); p.closeSubpath(); light(p, color(0.42, 0.28, 0.22)) }
        case .snowflake:
            for pass in 0...1 {
                c.setLineCap(.round); c.setLineWidth(pass == 0 ? 10 : 5); c.setStrokeColor(pass == 0 ? color(0.36, 0.58, 0.88, 0.9) : color(1, 1, 1))
                for n in 0..<6 { let a = Double(n) / 6 * 2 * .pi + .pi / 6, u = CGPoint(x: cos(a), y: sin(a)); c.move(to: CGPoint(x: 32, y: 32)); c.addLine(to: CGPoint(x: 32 + u.x * 25, y: 32 + u.y * 25))
                    for k in [-0.7, 0.7] { c.move(to: CGPoint(x: 32 + u.x * 14, y: 32 + u.y * 14)); c.addLine(to: CGPoint(x: 32 + u.x * 14 + cos(a + k) * 9, y: 32 + u.y * 14 + sin(a + k) * 9)) } }
                c.strokePath()
            }
        case .fire:
            func tongue(_ k: Double) -> CGPath { let p = CGMutablePath(); p.move(to: CGPoint(x: 32, y: 5)); p.addCurve(to: CGPoint(x: 32 + 3 * k, y: 5 + 54 * k), control1: CGPoint(x: 32 + 34 * k, y: 6), control2: CGPoint(x: 32 + 20 * k, y: 5 + 34 * k)); p.addCurve(to: CGPoint(x: 32, y: 5), control1: CGPoint(x: 32 - 6 * k, y: 5 + 40 * k), control2: CGPoint(x: 32 - 38 * k, y: 6)); return p }
            light(tongue(1), color(1, 0.42, 0.16)); c.setFillColor(color(1, 0.80, 0.28)); c.addPath(tongue(0.62)); c.fillPath(); c.setFillColor(color(1, 0.97, 0.78)); c.addPath(tongue(0.32)); c.fillPath()
        case .bolt:
            let p = CGMutablePath(); p.addLines(between: [CGPoint(x: 38, y: 60), CGPoint(x: 12, y: 28), CGPoint(x: 29, y: 28), CGPoint(x: 23, y: 4), CGPoint(x: 52, y: 38), CGPoint(x: 34, y: 38)]); p.closeSubpath(); outlined(p, color(1, 0.86, 0.22), 6)
        case .puddle:
            let p = CGMutablePath(); for n in 0...40 { let a = Double(n) / 40 * 2 * .pi, k = 23 * (1 + 0.10 * sin(a * 3) + 0.06 * sin(a * 5 + 1)), q = CGPoint(x: 32 + cos(a) * k, y: 32 + sin(a) * k); n == 0 ? p.move(to: q) : p.addLine(to: q) }; p.closeSubpath()
            light(p, color(0.38, 0.70, 0.92)); c.setFillColor(color(1, 1, 1, 0.75)); ellipse(25, 41, 14, 7)
        case .smiley:
            outlined(CGPath(ellipseIn: CGRect(x: 7, y: 7, width: 50, height: 50), transform: nil), color(1, 0.85, 0.30)); c.setFillColor(color(0.25, 0.14, 0.2)); ellipse(23, 38, 6, 10); ellipse(41, 38, 6, 10)
            c.setLineCap(.round); c.setLineWidth(4); c.setStrokeColor(color(0.25, 0.14, 0.2)); c.addArc(center: CGPoint(x: 32, y: 31), radius: 13, startAngle: .pi * 1.12, endAngle: .pi * 1.88, clockwise: false); c.strokePath()
        case .bubble:
            let e = CGRect(x: 5, y: 5, width: 54, height: 54); c.setFillColor(color(0.78, 0.92, 1, 0.28)); c.fillEllipse(in: e); c.setLineWidth(3.5); c.setStrokeColor(color(0.55, 0.78, 1, 0.95)); c.strokeEllipse(in: e)
            c.setLineCap(.round); c.setLineWidth(4); c.setStrokeColor(color(1, 0.70, 0.90, 0.85)); c.addArc(center: CGPoint(x: 32, y: 32), radius: 21, startAngle: -0.9, endAngle: 0.3, clockwise: false); c.strokePath(); c.setFillColor(color(1, 1, 1, 0.95)); ellipse(22, 44, 13, 9)
        case .confetti, .confettiBlue, .confettiPink, .confettiGreen:
            let col = s == .confetti ? color(1, 0.80, 0.22) : s == .confettiBlue ? color(0.30, 0.68, 1) : s == .confettiPink ? color(1, 0.42, 0.62) : color(0.42, 0.82, 0.46)
            c.setFillColor(col); c.addPath(CGPath(roundedRect: CGRect(x: 18, y: 8, width: 28, height: 48), cornerWidth: 6, cornerHeight: 6, transform: nil)); c.fillPath()
        case .petal:
            let p = CGMutablePath(); p.move(to: CGPoint(x: 32, y: 6)); p.addCurve(to: CGPoint(x: 38, y: 56), control1: CGPoint(x: 64, y: 24), control2: CGPoint(x: 56, y: 52)); p.addLine(to: CGPoint(x: 32, y: 48)); p.addLine(to: CGPoint(x: 26, y: 56)); p.addCurve(to: CGPoint(x: 32, y: 6), control1: CGPoint(x: 8, y: 52), control2: CGPoint(x: 0, y: 24))
            c.setLineWidth(4); c.setLineJoin(.round); c.setStrokeColor(color(0.90, 0.48, 0.64)); c.addPath(p); c.strokePath(); c.setFillColor(color(1, 0.76, 0.86)); c.addPath(p); c.fillPath()
        case .feather:
            let p = CGMutablePath(); p.move(to: CGPoint(x: 32, y: 14)); p.addCurve(to: CGPoint(x: 38, y: 60), control1: CGPoint(x: 54, y: 24), control2: CGPoint(x: 52, y: 50)); p.addCurve(to: CGPoint(x: 32, y: 14), control1: CGPoint(x: 16, y: 54), control2: CGPoint(x: 12, y: 28))
            c.setLineWidth(5); c.setStrokeColor(color(0.62, 0.56, 0.78)); c.addPath(p); c.strokePath(); c.setFillColor(color(1, 0.99, 0.96)); c.addPath(p); c.fillPath(); c.setLineCap(.round); c.setLineWidth(3); c.move(to: CGPoint(x: 31, y: 4)); c.addQuadCurve(to: CGPoint(x: 36, y: 48), control: CGPoint(x: 30, y: 28)); c.strokePath()
        case .neon:
            for (y, h, col) in [(0.0, 88.0, color(1, 0.25, 0.75, 0.18)), (14, 60, color(1, 0.25, 0.75, 0.35)), (26, 12, color(1, 0.35, 0.80)), (50, 12, color(0.25, 0.92, 1)), (30, 4, color(1, 0.9, 0.97)), (54, 4, color(0.92, 1, 1))] { c.setFillColor(col); c.fill(CGRect(x: 0, y: y, width: 48, height: h)) }
        case .coin:
            outlined(CGPath(ellipseIn: CGRect(x: 8, y: 7, width: 48, height: 50), transform: nil), color(1, 0.79, 0.22)); c.setLineWidth(4); c.setStrokeColor(color(0.86, 0.56, 0.10)); c.strokeEllipse(in: CGRect(x: 16, y: 15, width: 32, height: 34)); c.setFillColor(color(1, 0.96, 0.72)); ellipse(24, 43, 9, 7)
        case .popcorn: outlined(CGPath(ellipseIn: CGRect(x: 10, y: 14, width: 44, height: 36), transform: nil), color(1, 0.95, 0.72), 6)
        case .honk: text("HONK!", 56, .white)
        case .eep: text("eep!", 58, .white)
        case .ribbit: text("ribbit!", 54, .white)
        default: break       // MoreStamps has the rest
        }
    }
}

/// Draws a Scene into one layer tree. One of these exists per display.
final class Renderer {
    let root = CALayer()
    /// A plump arrow pointing right, or both ways, as big as suits a dot of size `d`.
    static func arrow(_ d: Double, both: Bool) -> CGPath {
        let half = (both ? 1.05 : 0.90) * d, head = 0.62 * d, wide = 0.58 * d, shaft = 0.17 * d, p = CGMutablePath()
        var pts = [CGPoint(x: half, y: 0), CGPoint(x: half - head, y: wide), CGPoint(x: half - head, y: shaft)]
        pts += both ? [CGPoint(x: head - half, y: shaft), CGPoint(x: head - half, y: wide), CGPoint(x: -half, y: 0), CGPoint(x: head - half, y: -wide), CGPoint(x: head - half, y: -shaft)] : [CGPoint(x: -half, y: shaft), CGPoint(x: -half, y: -shaft)]
        pts += [CGPoint(x: half - head, y: -shaft), CGPoint(x: half - head, y: -wide)]
        p.addLines(between: pts); p.closeSubpath(); return p
    }
    private let world = CALayer(), under = CALayer(), over = CALayer(), ground = CALayer(), back = CALayer(), front = CALayer(), body = CALayer(), dot = CALayer(), shape = CAShapeLayer(), icon = CALayer(), arrow = CAShapeLayer()
    private var tint = -1, look: DotLook?, size = 0.0
    private var things: [CALayer] = [], pool: [CALayer] = [], wearing: [CALayer] = []

    init(scale: CGFloat) {
        root.addSublayer(world)
        [ground, under, back, body, front, over, dot, shape, icon, arrow].forEach(world.addSublayer)
        body.contentsGravity = .resize; body.minificationFilter = .trilinear
        dot.borderWidth = 1; dot.contentsScale = scale
        shape.fillRule = .evenOdd; shape.lineWidth = 1; shape.lineJoin = .round; shape.contentsScale = scale; icon.minificationFilter = .trilinear; icon.contentsScale = scale
        for l in [shape, icon] { l.shadowColor = .black; l.shadowOpacity = 0.25; l.shadowRadius = 1.5; l.shadowOffset = CGSize(width: 0, height: -0.5) }
        arrow.lineWidth = 1; arrow.lineJoin = .round; arrow.contentsScale = scale; arrow.isHidden = true
        arrow.shadowColor = .black; arrow.shadowOpacity = 0.25; arrow.shadowRadius = 1.5; arrow.shadowOffset = CGSize(width: 0, height: -0.5)
        dot.shadowColor = .black; dot.shadowOpacity = 0.25; dot.shadowRadius = 1.5; dot.shadowOffset = CGSize(width: 0, height: -0.5)
    }

    func draw(_ s: Scene, origin: CGPoint) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        world.position = CGPoint(x: -origin.x, y: -origin.y)
        drawParticles(s); drawProps(s)
        body.isHidden = !s.showCharacter
        if s.showCharacter { drawBody(s) }
        let k = 1 - 0.28 * s.squash
        dot.bounds = CGRect(x: 0, y: 0, width: s.dotW, height: s.dotH); dot.cornerRadius = s.dotRadius
        dot.position = s.dot; dot.setAffineTransform(CGAffineTransform(scaleX: k, y: k)); dot.opacity = Float(max(0, 1 - s.arrow * 1.6) * (s.look == .circle ? 1 : s.bar))
        if tint != s.tint {
            tint = s.tint; let fill = DotLook.color(tint), edge = DotLook.edge(tint)
            dot.backgroundColor = fill; dot.borderColor = edge; for l in [shape, arrow] { l.fillColor = fill; l.strokeColor = edge }
        }
        // A shape or icon gives way to the bar over text, and to the arrow on a window's edge
        let there = Float(max(0, 1 - s.arrow * 1.6) * (1 - s.bar)), grow = k * s.swell * (1 - 0.4 * s.bar), other: CALayer = s.look.isIcon ? icon : shape
        if look != s.look || size != s.dotSize {
            look = s.look; size = s.dotSize
            if s.look.isIcon { icon.contents = s.look.icon; let w = size * s.look.scale; icon.bounds = CGRect(x: 0, y: 0, width: w, height: w) } else { shape.path = s.look.path(size) }
        }
        shape.isHidden = s.look.isIcon || s.look == .circle; icon.isHidden = !s.look.isIcon
        other.position = s.dot; other.opacity = there; other.setAffineTransform(CGAffineTransform(scaleX: grow, y: grow))
        arrow.isHidden = s.arrow == 0
        if s.arrow > 0 {
            arrow.path = Renderer.arrow(max(s.dotSize, 9), both: s.arrowBoth); arrow.position = s.dot; arrow.opacity = Float(min(1, s.arrow * 1.6))
            let grow = k * (0.45 + 0.55 * s.arrow); arrow.setAffineTransform(CGAffineTransform(rotationAngle: s.arrowAngle).scaledBy(x: grow, y: grow))
        }
        CATransaction.commit()
    }

    private func drawBody(_ s: Scene) {
        let p = s.sprite(), mine = s.pictures
        body.contents = p.contents; body.bounds = CGRect(origin: .zero, size: p.size)
        body.anchorPoint = CGPoint(x: p.anchor.x, y: 1 - p.anchor.y); body.position = p.origin
        while wearing.count < mine.count { let l = CALayer(); l.contentsGravity = .resizeAspect; l.minificationFilter = .trilinear; body.addSublayer(l); wearing.append(l) }
        for (n, l) in wearing.enumerated() {
            guard n < mine.count, let image = mine[n].image, let k = p.sockets[mine[n].socket] else { l.isHidden = true; continue }
            let a = mine[n], h = p.size.height * a.scale * 0.75
            l.isHidden = false; l.contents = image
            l.bounds = CGRect(x: 0, y: 0, width: h * Double(image.width) / Double(image.height), height: h)
            l.anchorPoint = CGPoint(x: a.anchor.x, y: 1 - a.anchor.y)
            l.position = CGPoint(x: k.x * p.size.width, y: (1 - k.y) * p.size.height)
            l.setAffineTransform(CGAffineTransform(rotationAngle: -k.angle * .pi / 180))
        }
    }

    private func drawProps(_ s: Scene) {
        let all = s.leaving.map { ($0, s.fading) } + s.props.map { ($0, 1.0) }
        while things.count < all.count { let l = CALayer(); l.minificationFilter = .trilinear; things.append(l) }
        for (n, l) in things.enumerated() {
            guard n < all.count else { l.isHidden = true; l.contents = nil; continue }
            let (p, a) = all[n], home = p.layer == .ground ? ground : p.layer == .back ? back : front
            if l.superlayer !== home { l.removeFromSuperlayer(); home.addSublayer(l) }
            l.isHidden = false; l.contents = p.art.image; l.zPosition = CGFloat(n) * 0.001
            l.bounds = CGRect(origin: .zero, size: p.size); l.position = p.pos; l.opacity = Float(p.alpha * a)
            l.setAffineTransform(CGAffineTransform(scaleX: p.sx, y: p.sy).concatenating(CGAffineTransform(rotationAngle: p.angle)).concatenating(CGAffineTransform(scaleX: 1, y: p.flat ? GooseRig.ground : 1)))
        }
    }

    private func drawParticles(_ s: Scene) {
        while pool.count < s.particles.count { pool.append(CALayer()) }
        for (n, l) in pool.enumerated() {
            guard n < s.particles.count else { l.isHidden = true; continue }
            let p = s.particles[n]
            let floats = !p.under && !p.flat && ![.cloud, .sparkle, .flame].contains(p.stamp)
            if l.superlayer !== (floats ? over : under) { l.removeFromSuperlayer(); (floats ? over : under).addSublayer(l) }
            l.isHidden = false; l.contents = p.word.map(Stamps.word) ?? Stamps.image(p.stamp)
            l.bounds = CGRect(origin: .zero, size: p.size); l.position = p.pos; l.opacity = Float(p.fade)
            let g = 1 + p.grow * p.age / p.life
            l.setAffineTransform(CGAffineTransform(rotationAngle: p.angle).scaledBy(x: g, y: g).concatenating(CGAffineTransform(scaleX: 1, y: p.flat ? GooseRig.ground : 1)))
        }
    }
}
