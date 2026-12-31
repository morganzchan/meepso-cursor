import AVFoundation
import Metal
import AppKit
import ImageIO

/// Steps the scene through a scripted pointer path, checks the behaviour and saves pictures of it.
/// Used by scripts/check.sh and to make the README picture.
func renderDemo(resources: String, out: String) {
    let res = URL(fileURLWithPath: resources), dir = URL(fileURLWithPath: out)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    Library.bundled = res
    let args = CommandLine.arguments, who = args.firstIndex(of: "--character").map { args[$0 + 1] } ?? "meepso"
    guard let pack = Library.character(who), GoosePainter.shared != nil else { print("FAIL no \(who), or no usable GPU"); exit(1) }
    let screen = CGRect(x: 0, y: 0, width: 1400, height: 800), dt = 1.0 / 60
    let scene = Scene(pack: pack), renderer = Renderer(scale: 2); scene.sleepAfter = 8
    var failures = 0, seen = Set<Action>()
    func check(_ ok: Bool, _ what: String) { print(ok ? "ok   " : "FAIL ", what); if !ok { failures += 1 } }
    func wear(_ ids: String...) { scene.accessories = ids.compactMap { Library.accessory($0) } }
    // --part picks a group of checks and --shard 0/4 a quarter of its items, so check.sh can run them side by side
    func option(_ n: String) -> String? { let a = CommandLine.arguments; return a.firstIndex(of: n).flatMap { $0 + 1 < a.count ? a[$0 + 1] : nil } }
    let only = option("--part"), shard = (option("--shard") ?? "0/1").split(separator: "/").compactMap { Int($0) }
    func part(_ n: String) -> Bool { only == nil || only == n }
    func mine<T>(_ all: [T]) -> [T] { all.enumerated().filter { $0.offset % shard[1] == shard[0] }.map(\.element) }
    func ready(_ k: Pastime, _ n: Int = 0) { wear(); if !k.gear.isEmpty { wear(k.gear[n % k.gear.count]) } }

    func shot(_ name: String, _ size: CGSize = CGSize(width: 360, height: 220), back: Double = 0) {
        let c = CGContext(data: nil, width: Int(size.width * 2), height: Int(size.height * 2), bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
        c.scaleBy(x: 2, y: 2)
        scene.paint(scale: 2, offline: true)
        renderer.draw(scene, origin: CGPoint(x: (scene.dot.x + scene.root.x) / 2 - back - size.width / 2, y: (scene.dot.y + scene.root.y) / 2 + 30 - size.height / 2))
        CATransaction.flush(); renderer.root.render(in: c)
        try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(name + ".png"))
    }
    var p = CGPoint(x: 300, y: 300)
    func run(_ seconds: Double, to end: CGPoint? = nil, down: Bool = false, click: Bool = false, right: Bool = false, shape: DotShape = .dot, until: ((Scene) -> Bool)? = nil) {
        let n = max(1, Int(seconds / dt)), a = p
        for i in 1...n {
            if let e = end { let t = Double(i) / Double(n); p = CGPoint(x: a.x + (e.x - a.x) * t, y: a.y + (e.y - a.y) * t) }
            scene.step(dt, SceneInput(pointer: p, screen: screen, leftDown: down, leftClicked: click && i == 1, rightClicked: right && i == 1, shape: shape))
            seen.insert(scene.action)
            if until?(scene) == true { return }
        }
    }
    /// A short animation of the 3D goose for the README
    func movie() {
        wear(); scene.contrail = .rainbow; scene.footprints = .goose
        let w = 560, h = 400, gif = CGImageDestinationCreateWithURL(dir.appendingPathComponent("meepso.gif") as CFURL, "com.compuserve.gif" as CFString, 1000, nil)!
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        var n = 0
        func film(_ s: Scene) -> Bool {
            n += 1; guard n % 3 == 0 else { return false }
            let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
            s.paint(scale: 2, offline: true); renderer.draw(s, origin: CGPoint(x: 400, y: 200)); CATransaction.flush(); renderer.root.render(in: c)
            CGImageDestinationAddImage(gif, c.makeImage()!, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.05]] as CFDictionary); return false
        }
        p = CGPoint(x: 560, y: 260); scene.sleepAfter = 60; run(3)
        run(1.2, to: CGPoint(x: 820, y: 270), until: film); run(1.1, to: CGPoint(x: 850, y: 500), until: film); run(0.5, until: film); run(0.9, click: true, until: film)
        run(1.4, to: CGPoint(x: 520, y: 510), until: film); run(1.2, to: CGPoint(x: 500, y: 260), until: film); run(0.5, until: film); run(0.9, click: true, until: film)
        let c = CGPoint(x: 680, y: 370); run(0.7, to: CGPoint(x: c.x, y: c.y - 110), until: film)
        for n in 1...32 { let a = -Double.pi / 2 + Double(n) / 32 * 2 * .pi; run(0.1, to: CGPoint(x: c.x + cos(a) * 190, y: c.y + sin(a) * 110), until: film) }
        run(0.5, until: film); run(0.05, down: true, click: true, until: film); run(1, to: CGPoint(x: 800, y: 320), down: true, until: film); run(0.8, right: true, until: film)
        scene.sleepAfter = 1.2; run(4, until: film); run(0.3, to: CGPoint(x: 740, y: 300), until: film); run(1.2, until: film)
        CGImageDestinationFinalize(gif)
    }
    func dotAtFeet() -> Bool { let d = hypot(scene.dot.x - scene.root.x, (scene.dot.y - scene.root.y) / GooseRig.ground); return d > 25 && d < 170 }
    func beakGap() -> Double { let o = scene.sprite().origin, b = scene.beakNow(); return hypot(o.x + b.dx - scene.dot.x, o.y + b.dy - scene.dot.y) }

    /// On its back on the bench for the whole press, face up, with both hands on the bar.
    func bench(_ who: String) {
        p = CGPoint(x: 700, y: 400); run(2); scene.begin(.weights, screen); var gap: Float = 0, face: Float = 1, belly: Float = 1, low: Float = 9, high: Float = 0
        run(14) { s in
            if let q = s.play, q.stage == 3, q.s > 1, q.s < 6.5 { let b = s.rig.onBar; gap = max(gap, b.gap); face = min(face, b.face); belly = min(belly, b.belly); low = min(low, s.rig.bar?.y ?? 9); high = max(high, s.rig.bar?.y ?? 0) }
            return !s.isPlaying
        }
        check(gap < 0.10 && (face > 0.4 || scene.rig.loaf) && belly > 0.9 && high - low > 0.4 && scene.rig.lie == 0, "\(who): bench press: on its back, face up, hands within \(String(format: "%.2f", gap)) of the bar, which moves \(String(format: "%.2f", high - low)), and gets up again")
        run(1)
    }
    if part("basics") {
        var p = Pace(), rates: [Int] = []
        func go(_ s: Double, used: Bool = false, asleep: Bool = false) -> Int { for _ in 0..<Int(s * 60) { p.step(1 / 60, used: used, asleep: asleep) }; return p.rate }
        rates = [go(1, used: true), go(59), go(1.1), go(300), go(0.02, used: true), go(5, asleep: true), go(56, asleep: true), go(1, asleep: false), go(0.02, used: true, asleep: true)]
        check(rates == [0, 0, 30, 30, 0, 15, 10, 30, 0], "pace: full rate for a minute after the mouse, then 30 a second, 15 then 10 asleep, and full again at once (\(rates))")
        let e = Engine(scene: Scene(pack: pack)); e.leave("off"); e.leave("locked"); e.comeBack("off"); e.comeBack("locked")
        let m = manners(pack); check(m.wrong.isEmpty, "\(who): goes to every corner and edge and stays, keeps its distance, and pounces (\(m.said)) \(m.wrong.joined(separator: "; "))")
        let v = manners(pack, places: [.bottomRight, .top], wearing: ["skateboard"]), b = manners(pack, size: 2.5, places: [.topLeft, .right, .bottom]); check(v.wrong.isEmpty && b.wrong.isEmpty, "\(who): the same on wheels and at the largest size (\(b.said)) \((v.wrong + b.wrong).joined(separator: "; "))")
        if pack.species != .froggo { let f = eating(pack); check(f.stretch < 1.35 && f.tuck > 0.88 && f.slide < 0.2 && f.dips <= 1 && f.off < 0.25, "\(who): eats with its head down once and its neck neither stretched nor tucked in (\((f.tuck * 100).rounded() / 100) to \((f.stretch * 100).rounded() / 100) times as long, slides \((f.slide * 100).rounded() / 100), down \(f.dips), \((f.off * 100).rounded() / 100) from its food)") }
        for (what, w, h, size, edge) in [("a thin edge", 1400.0, 800.0, 1.0, 0.05), ("a wide edge", 1400, 800, 0.5, 0.3), ("a big screen", 3440, 1440, 0.5, 0.15), ("a big screen, wide", 3440, 1440, 1, 0.35), ("a tall screen", 1080, 1920, 1, 0.3)] {
            let r = banding(pack, size: size, edge: edge, screen: CGRect(x: 0, y: 0, width: w, height: h)), thin = edge == 0.05
            check(r.strayed < 0.6 && r.sides >= 3 && (thin || r.used > 0.6), "\(who): keeps to the shaded edges and uses their width on \(what) (\(Int(r.used * 100))% of it, \(r.sides) sides, strays \((r.strayed * 100).rounded() / 100))")
        }
        for (what, r) in [("", roaming(pack)), (" on wheels", roaming(pack, wearing: ["skateboard"])), (" at the largest size", roaming(pack, size: 2.5))] { check(r.wrong.isEmpty, "\(who)\(what): roams the screen and its edges, walking, running, stopping and playing, naps, and comes back (\(r.said)) \(r.wrong.joined(separator: "; "))") }
        check(!e.isDrawing && !e.running, "pace: a screen coming back doesn't start an app that's turned off")
    }
    if part("basics") {
    if pack.species == .froggo {
        // Whatever he does and whichever way he faces, all of him fits in the picture
        var cut: [String] = []
        for a in [Action.idle, .walk, .run, .fly, .honk, .sleep, .swim, .dance, .dizzy, .hop, .sit, .look] { for n in 0..<8 {
            let r = GooseRig(.froggo)
            for i in 0..<120 {
                let t = Double(i) / 60; r.step(1 / 60, action: a, time: Float(t), progress: Float(t / a.duration), heading: Float(n) * .pi / 4, speed: a == .fly ? 12 : a == .run ? 6 : a == .walk ? 2 : 0, dot: [1, 0]); guard i % 20 == 19 else { continue }
                guard let s = GoosePainter.shared?.draw(r, pixels: 200, on: GooseCanvas()), let im = GoosePainter.image(s) else { cut.append("no picture"); continue }
                let rep = NSBitmapImageRep(cgImage: im), w = rep.pixelsWide, h = rep.pixelsHigh; func solid(_ x: Int, _ y: Int) -> Bool { (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 }
                if (0..<h).contains(where: { solid(0, $0) || solid(w - 1, $0) }) || (0..<w).contains(where: { solid($0, 0) || solid($0, h - 1) }) { cut.append("\(a.rawValue) at \(n * 45) degrees") }
            }
        } }
        check(cut.isEmpty, "froggo: nothing is cut off at the edge of the picture \(cut.prefix(6))")
        // He hops: up in the air and back down, over and over, and lands for good when he stops
        let r = GooseRig(.froggo); var landings = 0, up = false, high: Float = 0
        for i in 0..<300 { r.step(1 / 60, action: .walk, time: Float(i) / 60, progress: 0, heading: 0, speed: 2, dot: [1, 0]); high = max(high, r.hopping); if r.hopping > 0.08 { up = true } else if r.hopping < 0.001, up { up = false; landings += 1 } }
        for i in 0..<60 { r.step(1 / 60, action: .idle, time: Float(i) / 60, progress: 0, heading: 0, speed: 0, dot: [1, 0]) }
        check(landings >= 6 && high < 0.4 && r.hopping < 0.01, "froggo: hops (\(landings) in 5 seconds, \((high * 100).rounded() / 100) high) and stops on the ground")
        // One jump: front legs shoot out as he takes off, and touch down before the back ones
        for far in [0.6, 1.6, 4.0] {
            let g = GooseRig(.froggo), l = Scene.Leap(far, unit: 1, hurry: 0.3), all = l.takes.reduce(0, +); var at = 0.0, out: Float = 0, front = 0.0, back = 0.0, up = false
            for _ in 0..<60 { g.step(1 / 60, action: .idle, time: 0, progress: 0, heading: 0, speed: 0, dot: [1, 0]) }
            while at < all { at += 1 / 240; var t = at, s = 0; while s < 3, t >= l.takes[s] { t -= l.takes[s]; s += 1 }
                g.jump = .init(stage: s, k: Float(min(1, t / l.takes[s])), height: Float(l.height), slid: s == 0 ? 0 : 0.2, power: Float(l.power)); g.step(1 / 240, action: .walk, time: 0, progress: 0, heading: 0, speed: 0, dot: [1, 0])
                let y = g.soles; if s == 1, t > l.takes[1] * 0.9 { out = g.armsOut }; if s == 2, y.front > 0.12, y.back > 0.12 { up = true }
                if up, front == 0, y.front < 0.055 { front = at }; if up, back == 0, y.back < 0.065 { back = at } }
            check(out > 0.35 && up && front > 0 && back > front + 0.02, "froggo: jumping \(far) lengths, front legs are out \((out * 100).rounded() / 100) at take-off and land \(Int((back - front) * 1000)) ms before the back ones")
        }
        // Following you: he moves only while he pushes off and flies, never slides along the ground, and keeps up
        for (speed, near) in [(150.0, 210.0), (400, 330), (900, 620)] {
            let s = Scene(pack: scene.pack); var at = CGPoint(x: 200, y: 400), last = CGPoint.zero, slid = 0.0, far = 0.0, lands = 0, was = 0, still = 0, n = 0
            func go(_ v: Double) { at.x += v / 60; s.step(1 / 60, SceneInput(pointer: at, screen: CGRect(x: 0, y: 0, width: 6000, height: 900))) }
            for _ in 0..<120 { go(0) }
            last = s.root
            for i in 0..<240 {
                go(speed); let stage = s.leap?.stage ?? -1, moved = hypot(s.root.x - last.x, s.root.y - last.y); last = s.root; n += 1
                if stage != 1, stage != 2, was != 2 { slid += moved }; if moved < 0.01 { still += 1 }; if stage == 3, was == 2 { lands += 1 }; was = stage
                if i > 60 { far = max(far, at.x - s.root.x) }
            }
            for _ in 0..<90 { go(0) }
            check(slid < 0.5 && lands >= 4 && far < near && still * 100 / n >= 15, "froggo: at \(Int(speed)) pt a second he takes \(lands) jumps in 4 seconds, is on the ground \(still * 100 / n)% of the time, slides \(Int(slid)) pt and falls at most \(Int(far)) pt behind")
            check(s.leap == nil && at.x - s.root.x < 90, "froggo: ends up sitting \(Int(at.x - s.root.x)) pt behind the dot")
        }
        // On the move his head points at the dot, whichever way he goes, and turns back to you once he has settled
        var astray = 0.0, resting = 9.0, worst = ""
        for n in 0..<8 {
            for speed in [150.0, 700] {
                let s = Scene(pack: scene.pack), a = Double(n) * .pi / 4; var at = CGPoint(x: 5000, y: 5000)
                func go(_ v: Double) { at.x += v * cos(a) / 60; at.y += v * sin(a) * GooseRig.ground / 60; s.step(1 / 60, SceneInput(pointer: at, screen: CGRect(x: 0, y: 0, width: 10000, height: 10000))) }
                for _ in 0..<120 { go(0) }
                for i in 0..<240 { go(speed); let d = s.onGround(s.root, s.dot), off = abs(remainder(Double(-s.rig.facing) - atan2(d.dy, d.dx), 2 * .pi)) * 57.3; if i > 105, off > astray { astray = off; worst = "way \(n * 45), \(Int(speed)) pt/s, \(i) frames in, \(s.action), dot \(Int(hypot(d.dx, d.dy))) pt away" } }
                for _ in 0..<130 { go(0) }
                if n == 0 { resting = min(resting, abs(Double(s.rig.facing))) }
            }
        }
        check(astray < 12, "froggo: on the move his head points at the dot (off by \(Int(astray)) degrees at most: \(worst))")
        check(resting > 0.6, "froggo: at rest he turns his head to you again (\(Int(resting * 57.3)) degrees)")
        // Eyelids: no white from behind, plenty from in front
        func white(_ way: Float) -> Int {
            let g = GooseRig(.froggo); for i in 0..<90 { g.step(1 / 60, action: .walk, time: Float(i) / 60, progress: 0, heading: way, speed: 2, dot: [cos(way), sin(way)]) }
            guard let s = GoosePainter.shared?.draw(g, pixels: 200, on: GooseCanvas()), let im = GoosePainter.image(s) else { return -1 }
            let rep = NSBitmapImageRep(cgImage: im); var n = 0
            for y in 0..<rep.pixelsHigh { for x in 0..<rep.pixelsWide { if let c = rep.colorAt(x: x, y: y), c.alphaComponent > 0.9, c.redComponent > 0.75, c.blueComponent > 0.6 { n += 1 } } }; return n
        }
        let behind = white(-.pi / 2), front = white(.pi / 2); check(behind == 0 && front > 300, "froggo: eyelids cover the backs of his eyes (\(behind) white pixels from behind, \(front) from in front)")
        // Eyes: apart while he follows you, both on the dot within a tenth of a second of a click, and apart again afterwards
        for way in [Float(0.3), 1.6, 2.8] {
            let g = GooseRig(.froggo); func apart() -> Float { simd_length(g.pupils - GooseRig.pupilsApart) }
            var most: Float = 0; for i in 0..<240 { g.step(1 / 60, action: i % 120 < 60 ? .walk : .run, time: Float(i) / 60, progress: 0, heading: way, speed: 3, dot: [cos(way), sin(way)]); most = max(most, apart()) }
            for i in 0..<6 { g.step(1 / 60, action: .peck, time: Float(i) / 60, progress: Float(i) / 28, heading: way, speed: 0, dot: [cos(way), sin(way)]) }
            // Out is the other way for each eye, so looking the same way means opposite signs, or both inwards when it is straight ahead
            let looked = g.pupils, moved = apart(), across = abs(looked.x + looked.z)
            for i in 0..<90 { g.step(1 / 60, action: .walk, time: Float(i) / 60, progress: 0, heading: way, speed: 2, dot: [cos(way), sin(way)]) }
            check(most < 0.02 && moved > 0.12 && across < 0.16 && looked.y < 0 && apart() < 0.02, "froggo: eyes stay apart following (\(most)), both turn to the dot on a click (\(looked)), then part again")
        }
        // Left alone, he glances at things now and then, but mostly not
        let idle = GooseRig(.froggo); var glances = 0, away = 0, looking = false
        for i in 0..<3600 { idle.step(1 / 60, action: .idle, time: Float(i) / 60, progress: 0, heading: 0.4, speed: 0, dot: [1, 0.4]); let on = simd_length(idle.pupils - GooseRig.pupilsApart) > 0.05; if on, !looking { glances += 1 }; looking = on; if on { away += 1 } }
        check((4...22).contains(glances) && away < 1800, "froggo: \(glances) glances in a minute, resting \(100 - away / 36)% of the time")
        // The tongue is out at once on a click, and back in afterwards
        let rest = r.tongueOut; var far: Float = 0, soon = 0
        for i in 0..<60 { r.step(1 / 60, action: i < 28 ? .peck : .idle, time: Float(i) / 60, progress: Float(i) / 28, heading: 0, speed: 0, dot: [1.1, 0]); if r.tongueOut > rest + 0.3, soon == 0 { soon = i + 1 }; far = max(far, r.tongueOut) }
        check((1...4).contains(soon) && far > rest + 0.45 && abs(r.tongueOut - rest) < 0.05, "froggo: tongue is out within \(soon) frames of a click, and goes back in")
    }
    if pack.species == .eepysaurus {
        // Lying down and asleep, whichever way it faces, all of it fits in the picture
        var cut: [String] = []
        for n in 0..<16 {
            let r = GooseRig(.eepysaurus), way = Float(n) * .pi / 8
            for i in 0..<360 {
                let t = Double(i) / 60, asleep = t > 1
                r.step(1 / 60, action: asleep ? .sleep : .idle, time: Float(t), progress: Float(asleep ? t - 1 : t), heading: way, speed: 0, dot: [1, 0])
                guard i >= 60, i % 12 == 0 else { continue }
                guard let s = GoosePainter.shared?.draw(r, pixels: 200, on: GooseCanvas()), let im = GoosePainter.image(s) else { cut.append("no picture"); continue }
                let rep = NSBitmapImageRep(cgImage: im), w = rep.pixelsWide, h = rep.pixelsHigh
                let edge = (0..<h).contains { y in (rep.colorAt(x: 0, y: y)?.alphaComponent ?? 0) > 0.5 || (rep.colorAt(x: w - 1, y: y)?.alphaComponent ?? 0) > 0.5 }
                    || (0..<w).contains { x in (rep.colorAt(x: x, y: 0)?.alphaComponent ?? 0) > 0.5 || (rep.colorAt(x: x, y: h - 1)?.alphaComponent ?? 0) > 0.5 }
                if edge { cut.append("\(n * 22) degrees at \(t - 1) s") }
            }
        }
        check(cut.isEmpty, "sleep: nothing is cut off at the edge of the picture \(cut.prefix(6))")
        // The chick: does everything sooner or later, in no fixed order, and never twice running; moves smoothly and stays on his back
        for seed in 0..<4 {
            let r = GooseRig(.eepysaurus); var seen: [GooseRig.Antic] = [], was: GooseRig.Antic?, last: SIMD2<Float>?, jump: Float = 0, off: Float = 0
            for i in 0..<(150 * 60) {
                let t = Float(i) / 60; r.step(1 / 60, action: .idle, time: t, progress: 0, heading: Float(seed) * 1.6, speed: 0, dot: [1, 0]); let at = r.chickSpot
                if let a = r.antic, was == nil { seen.append(a) }; was = r.antic
                if i > 60, let l = last { jump = max(jump, simd_length(at - l)); off = max(off, abs(at.x)) }; last = at
            }
            let twice = zip(seen, seen.dropFirst()).contains { $0 == $1 }
            check(Set(seen).count >= 10 && !twice && jump < 0.06 && off < 0.7, "chick: \(Set(seen).count) different antics in \(seen.count), none twice running, smooth (\((jump * 1000).rounded() / 1000)), stays on his back (\((off * 100).rounded() / 100))")
            for i in 0..<(12 * 60) { r.step(1 / 60, action: .sleep, time: Float(i) / 60, progress: 0, heading: 0, speed: 0, dot: [1, 0]) }
            check(r.antic == nil, "chick: settles down when he sleeps")
        }
        // The tail: left behind by a turn, back in line soon after, and never jumping or leaving the picture
        for fps in [30.0, 60, 120] {
            let r = GooseRig(.eepysaurus); var last = SIMD2<Float>(), jump: Float = 0, most: Float = 0, wide: Float = 0, settled: Float = 0
            for i in 0..<Int(4 * fps) {
                let t = Double(i) / fps; r.step(Float(1 / fps), action: .walk, time: Float(t), progress: Float(t), heading: t < 1.5 ? 0 : 2.6, speed: 2, dot: [1, 0]); let tip = r.tailTip
                if t > 0.5 { jump = max(jump, simd_length(tip - last) * Float(fps / 60)); wide = max(wide, abs(tip.x)); if t > 1.5 { most = max(most, abs(r.tailBend)) }; if t > 3 { settled = max(settled, abs(r.tailBend)) } }; last = tip
            }
            check(most > 0.8 && settled < 0.7 && jump < 0.30 && wide < 1.47, "tail: at \(Int(fps)) frames a second it trails a turn by \(Int(most * 57)) degrees, settles to a \(Int(settled * 57)) degree swish, moves smoothly (\((jump * 100).rounded() / 100)) and stays in the picture")
        }
    }
    run(2); check(scene.action == .idle, "settles beside a still pointer"); shot("01-idle")
    check(dotAtFeet(), "dot sits on the ground in front of its feet")
    wear("sunglasses", "scarf")
    run(1.2, to: CGPoint(x: 420, y: 300)); check(scene.action == .walk, "slow pointer: walks (\(scene.action))"); shot("02-walk")
    run(1.0, to: CGPoint(x: 800, y: 330)); check(scene.action == .run, "faster pointer: runs (\(scene.action))"); shot("03-run")
    wear("top-hat")
    run(0.35, to: CGPoint(x: 1300, y: 420)); check(scene.action == .fly, "fast pointer: flies (\(scene.action))"); shot("04-fly-cloud", CGSize(width: 640, height: 300))
    run(1.5); scene.contrail = .rainbow; scene.footprints = .paw
    run(0.35, to: CGPoint(x: 500, y: 300)); shot("05-fly-rainbow", CGSize(width: 640, height: 300)); check(scene.facing < 0, "turns to face left")
    run(1.5); scene.contrail = .sparkle
    run(0.35, to: CGPoint(x: 1200, y: 300)); shot("06-fly-sparkle", CGSize(width: 640, height: 300))
    run(1.5); wear("party-hat", "backpack")
    run(0.12, click: true); check(scene.action == .peck, "click: pecks"); check(beakGap() < 12, "beak reaches the dot (\(Int(beakGap())) pt)"); shot("07-peck")
    run(1); run(0.05, down: true, click: true); run(0.5, to: CGPoint(x: 900, y: 360), down: true)
    check(scene.action == .bite, "drag: hangs on"); check(beakGap() < 60, "stays with the dot while dragged"); shot("08-bite")
    run(1.5); check(scene.action != .bite, "lets go on release")
    run(0.35, right: true); check(scene.action == .honk, "right-click: honks"); shot("09-honk")
    run(1); for n in 0..<8 { run(0.07, to: CGPoint(x: n % 2 == 0 ? 980 : 860, y: 360)) }
    check(scene.action == .dizzy, "shaking the pointer: dizzy"); run(0.4); shot("10-dizzy")
    run(12); check(scene.action == .sleep, "left alone: sleeps"); shot("11-sleep")
    run(0.1, to: CGPoint(x: p.x + 40, y: p.y)); check(scene.action == .wake, "pointer moves: wakes"); run(0.12); shot("12-wake")
    run(2, shape: .text); shot("13-text-dot"); check(scene.dotH > scene.dotW * 3, "dot becomes a bar over text")
    // Edges and corners of windows: each pointer is recognised, at any size, and the dot turns into a matching arrow and back
    _ = NSApplication.shared; var wrong: [String] = []      // the pictures only load once there is an app
    for k in Pointer.known {
        let image = k.cursor.image, w = image.size.width, h = image.size.height, big = NSImage(size: NSSize(width: w * 1.7, height: h * 1.7)); big.addRepresentations(image.representations)
        // And redrawn at a size of its own, as when the pointer is enlarged in System Settings
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w * 3.4), pixelsHigh: Int(h * 3.4), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); image.draw(in: NSRect(x: 0, y: 0, width: Int(w * 3.4), height: Int(h * 3.4))); NSGraphicsContext.restoreGraphicsState()
        let drawn = NSImage(size: big.size); drawn.addRepresentation(rep)
        for (size, i) in [("normal", image), ("big", big), ("redrawn", drawn)] where Pointer.shape(of: i) != k.shape { wrong.append(k.name + " " + size) }
    }
    check(wrong.isEmpty && Pointer.known.count >= 24, "all \(Pointer.known.count) pointers are recognised at any size \(wrong)")
    let clocked = CACurrentMediaTime(); for _ in 0..<200 { _ = Pointer.shape(of: NSCursor.resizeUpDown.image) }; let each = (CACurrentMediaTime() - clocked) / 200 * 1000
    check(each < 1, "recognising a pointer takes \((each * 100).rounded() / 100) ms")
    let ways: [(turn: Double, both: Bool)] = [(0, true), (1, true), (2, true), (3, true), (0, false), (2, false), (4, false), (-1, false)]
    for (n, w) in ways.enumerated() {
        let a = w.turn * Double.pi / 4; run(0.4, shape: .resize(angle: a, both: w.both)); shot("14-resize-\(n)", CGSize(width: 180, height: 110))
        let off = abs(remainder(scene.arrowAngle - a, w.both ? Double.pi : 2 * Double.pi)), both = w.both ? ", both ways" : ""
        check(scene.arrow > 0.98 && off < 0.03, "dot becomes an arrow at \(Int(a * 57.3)) degrees\(both)")
    }
    run(0.4); check(scene.arrow == 0, "and a dot again afterwards")
    run(0.6, to: CGPoint(x: 12, y: 300)); run(2.5); check(scene.root.x > scene.dot.x, "swaps sides at the left edge")
    run(0.6, to: CGPoint(x: 1390, y: 6)); run(2.5); check(scene.root.x < scene.dot.x && scene.root.y >= 0, "stays on screen in the bottom-right corner"); shot("14-corner")
    check(seen.union([.swim, .eat, .dance, .slash, .shoot, .sit, .hop, .play]) == Set(Action.allCases), "every action was used, missing: \(Set(Action.allCases).subtracting(seen).map(\.rawValue))")

    // Closer
        wear(); scene.contrail = .rainbow; p = CGPoint(x: 100, y: 300); run(3); p = CGPoint(x: 400, y: 300)   // coming from the left, so that it has to follow
        run(3); shot("30-model-idle"); check(dotAtFeet(), "3D: dot sits on the ground in front of its feet")
        run(1.2, to: CGPoint(x: 540, y: 300)); check(scene.action == .walk, "3D: walks (\(scene.action), playing \(scene.isPlaying))"); shot("31-model-walk")
        run(2); run(0.034, click: true); shot("32-model-peck-0"); run(0.034); shot("32-model-peck-1"); run(0.034); shot("32-model-peck-2"); check(beakGap() < 8, "3D: beak reaches the dot (\(Int(beakGap())) pt)")
        run(1); run(0.3, to: CGPoint(x: 1100, y: 330)); shot("33-model-fly", CGSize(width: 560, height: 220)); check(scene.action == .fly, "3D: at full speed")
        run(1.5); run(0.05, down: true, click: true); run(0.4, to: CGPoint(x: 1000, y: 380), down: true); shot("34-model-bite"); check(beakGap() < 8, "3D: keeps its grip (\(Int(beakGap())) pt)")
        run(1.5); run(0.35, right: true); shot("35-model-honk"); run(2)
        run(0.6, to: CGPoint(x: 700, y: 300)); run(1.5); run(0.4, to: CGPoint(x: 780, y: 300)); shot("36-model-turning"); run(1)
        // Nothing may snap: follow the beak through look, sleep and wake
        var was = scene.beakNow(), jump = 0.0, when = Action.idle
        func watch(_ s: Scene) -> Bool { let b = s.beakNow(), d = hypot(b.dx - was.dx, b.dy - was.dy); if d > jump { jump = d; when = s.action }; was = b; return false }
        run(3.6, until: watch); shot("37-model-look"); run(9, until: watch); check(scene.action == .sleep, "3D: sleeps"); shot("38-model-sleep")
        run(0.1, to: CGPoint(x: p.x + 20, y: p.y), until: watch); run(0.2, until: watch); shot("39-model-wake"); run(1.5, until: watch)
        // Waking with a start is the fastest move: 6.3 to 8.6 pt a frame depending on which way it faces. A snap would be far more
        check(jump < 10, "3D: moves smoothly between actions (largest step \((jump * 10).rounded() / 10) pt a frame, in \(when))")
        for ids in [["top-hat", "scarf"], ["party-hat", "backpack"], ["sunglasses"]] { scene.accessories = ids.compactMap { Library.accessory($0) }; run(0.1); shot("40-model-" + ids[0]) }
        wear("top-hat", "scarf"); run(0.1, click: true); shot("41-model-peck-hat"); run(1)
        wear(); scene.sleepAfter = 60
        for (n, name) in ["right", "up-right", "up", "up-left", "left", "down-left", "down", "down-right"].enumerated() {
            let a = Double(n) * .pi / 4, c = CGPoint(x: 700, y: 400), r = 230.0
            p = CGPoint(x: c.x - cos(a) * r, y: c.y - sin(a) * r); run(3)
            run(1.6, to: CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r))
            // Behind the dot, and facing it, both within 20 degrees of the way the dot went (seen on the ground)
            let g = GooseRig.ground, way = atan2(sin(a) / g, cos(a)), at = atan2((scene.dot.y - scene.root.y) / g, scene.dot.x - scene.root.x)
            let offLine = abs(remainder(at - way, 2 * .pi)) * 180 / .pi, offFace = abs(remainder(-Double(scene.rig.yaw) - way, 2 * .pi)) * 180 / .pi
            check(offLine < 20 && offFace < 20, "3D: trails behind going \(name) (off by \(Int(offLine)) and \(Int(offFace)) degrees)"); shot("5\(n)-go-" + name, CGSize(width: 360, height: 300))
            run(1.2); run(0.1, click: true); check(beakGap() < 9, "3D: pecks the dot facing \(name) (\(Int(beakGap())) pt)"); shot("6\(n)-peck-" + name, CGSize(width: 360, height: 300)); run(1)
        }
        // Asleep, it must not lie on the dot
        scene.sleepAfter = 1; var covered: [Int] = []
        for n in 0..<16 {
            let a = Double(n) * .pi / 8, c = CGPoint(x: 700, y: 400); p = CGPoint(x: c.x - cos(a) * 200, y: c.y - sin(a) * 200); run(0.8); run(0.8, to: c); run(5.5)
            guard scene.action == .sleep, let s = GoosePainter.shared?.draw(scene.rig, pixels: 600, on: GooseCanvas()), let im = GoosePainter.image(s) else { covered.append(-n); continue }
            let rep = NSBitmapImageRep(cgImage: im), k = 600 / scene.height, x = 300 + (scene.dot.x - scene.root.x) * k, y = 600 - ((scene.dot.y - scene.root.y) * k - Double(GooseRig.bottom / GooseRig.canvas) * 600)
            if (0..<8).contains(where: { i in let b = Double(i) * .pi / 4, r = scene.dotSize / 2 * k; return (rep.colorAt(x: Int(x + cos(b) * r), y: Int(y + sin(b) * r))?.alphaComponent ?? 0) > 0.9 }) { covered.append(n * 22) }
        }
        check(covered.isEmpty, "3D: sleeps beside the dot, not on it, whichever way it faces \(covered)"); scene.sleepAfter = 60
        // Long flicks: it must stop behind the dot without ever stepping back, and a click must land fast
        var worstBack = 0.0, slowest = 0.0, slowestFar = 0.0
        func hit() -> Double { var t = 0.0; run(dt, click: true); while beakGap() > 8, t < 1 { t += dt; run(dt) }; return (t + dt) * 1000 }
        for a in stride(from: 0.0, to: 2 * .pi, by: .pi / 4) {
            for time in [0.08, 0.25, 0.7] {
                let c = CGPoint(x: 700, y: 400), rx = 560.0, ry = 300.0
                p = CGPoint(x: c.x - cos(a) * rx, y: c.y - sin(a) * ry); run(3)
                var last = scene.root, back = 0.0
                func watch(_ s: Scene) -> Bool {
                    let d = (s.root.x - last.x) * cos(s.heading) + (s.root.y - last.y) / GooseRig.ground * sin(s.heading); last = s.root
                    back += max(0, -d); return false
                }
                run(time, to: CGPoint(x: c.x + cos(a) * rx, y: c.y + sin(a) * ry), until: watch); run(2.5, until: watch)
                worstBack = max(worstBack, back)
                if time == 0.25 {
                    slowest = max(slowest, hit()); run(1)
                    last = scene.root; back = 0; run(1, until: watch); worstBack = max(worstBack, back)
                    p = CGPoint(x: c.x - cos(a) * rx * 0.5, y: c.y - sin(a) * ry * 0.5); run(0.05); slowestFar = max(slowestFar, hit()); run(1)
                }
            }
        }
        check(worstBack < 2, "3D: never backs up after a long flick or a peck (most \((worstBack * 10).rounded() / 10) pt)")
        check(slowest < 70, "3D: peck lands \(Int(slowest)) ms after a click at most"); check(slowestFar < 330, "3D: a click across the screen lands within \(Int(slowestFar)) ms")
        p = CGPoint(x: 600, y: 400); run(2); let stood = scene.root; run(0.3, to: CGPoint(x: scene.root.x + 30, y: scene.root.y + 10)); run(1)
        check(hypot(scene.root.x - stood.x, scene.root.y - stood.y) < 3, "3D: stands still when the dot comes to it")
        run(0.8, to: CGPoint(x: 700, y: 797)); run(2); shot("70-top-edge"); check(scene.root.y < 760, "3D: stays below the dot at the top edge")
        run(0.8, to: CGPoint(x: 5, y: 5)); run(2); shot("71-corner"); check(scene.root.x > 0 && scene.root.y > 0, "3D: stays on screen in the corner")
    }
    check(Pastime.everyday.count == 51 && Footprints.allCases.count == 51 && Contrail.allCases.count == 51 && Gear.Shelf.allCases.allSatisfy { s in Gear.all.filter { $0.shelf == s }.count == (s == .wearables ? 51 : 50) }, "fifty of everything, and one more to wear")
    checkLists(check)
    check(Gear.hands.count == 50 && Gear.vehicles.count == 50 && Gear.hands.contains("knife") && Gear.vehicles.contains("tank") && Pastime.drive.gear.contains("jeep"), "props and vehicles are told apart")
    if part("idles") {
        scene.sleepAfter = 8
        for k in mine(Pastime.allCases) {
            if k == .weights { bench(who) }
            ready(k)
            p = CGPoint(x: 700, y: 400); run(3); scene.begin(k, screen)
            var n = 0, last = scene.root, jump = 0.0
            run(30) { s in
                jump = max(jump, hypot(s.root.x - last.x, s.root.y - last.y)); last = s.root; n += 1
                if n % 45 == 0, n / 45 <= 20 { shot("8-\(k.rawValue)-" + String(format: "%02d", n / 45), CGSize(width: 420, height: 320)) }
                return !s.isPlaying
            }
            check(!scene.isPlaying && n > 200 && scene.hop == 0, "idle: \(k.rawValue) finishes by itself after \(n / 60) s"); check(jump < 12, "idle: \(k.rawValue) moves smoothly (\(Int(jump)) pt a frame)")
            run(2); scene.begin(k, screen); run(2.5); run(0.1, to: CGPoint(x: p.x + 40, y: p.y)); check(!scene.isPlaying && scene.props.isEmpty, "idle: \(k.rawValue) stops when the pointer moves")
            run(0.4); check(scene.leaving.isEmpty && scene.hop == 0, "idle: \(k.rawValue) clears its props")
        }
        if shard[0] == 0 {
        // Fetch: the ball goes well away, is in the mouth on the way back, and is dropped at home, three times. From a corner it stays nearby
        for corner in [false, true] {
            wear(); let s = Scene(pack: scene.pack), wide = CGRect(x: 0, y: 0, width: 1400, height: 800); s.pastimes = []; s.sleepAfter = 60; if corner { s.perch = .bottomRight; s.perchAfter = 1 }
            let q = SceneInput(pointer: CGPoint(x: 500, y: 450), screen: wide); for _ in 0..<300 { s.step(1 / 60, q) }
            s.begin(.fetch, wide); let home = s.root; var far = 0.0, loose = 0.0, trips = 0, back = 0.0, was = 0
            while s.isPlaying { s.step(1 / 60, q); guard let y = s.play else { break }; let e = s.onGround(home, y.pos), m = s.beakNow()
                far = max(far, hypot(e.dx, e.dy) / s.body); if y.stage == 3, y.s > 0.15 { loose = max(loose, hypot(y.pos.x - s.root.x - m.dx, y.pos.y + y.z + 0.17 * s.body - s.root.y - m.dy) / s.body) }
                if y.stage == 4, was == 3 { trips += 1; let h = s.onGround(home, s.root); back = max(back, hypot(h.dx, h.dy) / s.body) }; was = y.stage }
            let d = String(format: "%d times, %.1f body lengths away, held within %.2f, back within %.2f", trips, far, loose, back)
            check(trips == 3 && far > (corner ? 3 : 6) && far < (corner ? 8 : 16) && loose < 0.25 && back < 0.3, "fetch\(corner ? " from a corner" : ""): brings the ball back \(d)")
        }
        for k in Animal.all.compactMap({ Library.character($0.id) }) { for (fps, far) in [(60.0, 600.0), (30, 60)] { let r = grabbing(k, fps: fps, dotAt: far)
            check(r.flash < (fps == 60 ? 0.14 : 0.30) && r.loose < 0.2 && r.grabs == 3, "fetch: \(k.animal!.id) picks the ball up without a flash \(String(format: "%.2f %.2f", r.flash, r.loose)) \(r.grabs)") } }
        let ds = UserDefaults(suiteName: "goose-fetch-check")!; ds.removePersistentDomain(forName: "goose-fetch-check"); ds.set(["ball", "pond"], forKey: "pastimes"); let had = Settings(ds); check(had.pastimes == ["ball", "pond", "fetch"], "fetch: joins a list saved before it")
        had.toggle(.fetch); check(Settings(ds).pastimes == ["ball", "pond"], "fetch: stays off once turned off"); ds.removePersistentDomain(forName: "goose-fetch-check")
        wear(); scene.pastimes = Pastime.everyday; run(0.2, to: CGPoint(x: 600, y: 400))
        // Still for 5 seconds, then one thing after another in a random order until nap time, then asleep until you move
        func still(_ nap: Double, _ picks: [Pastime]) -> (first: Double, kinds: [Pastime], gap: Double, slept: Double) {
            scene.pastimes = picks; scene.sleepAfter = nap; run(0.3, to: CGPoint(x: p.x > 600 ? 560 : 640, y: 400))
            var t = 0.0, first = -1.0, kinds: [Pastime] = [], on = false, ended = 0.0, gap = 0.0, slept = -1.0
            run(nap + 40) { s in t += dt; if s.isPlaying, !on { if first < 0 { first = t } else { gap = max(gap, t - ended) }; kinds.append(s.play!.kind) }; if on, !s.isPlaying { ended = t }; on = s.isPlaying; if s.action == .sleep, slept < 0 { slept = t }; return slept > 0 }
            return (first, kinds, gap, slept)
        }
        let few: [Pastime] = [.dance, .snack, .pond, .butterfly], long = still(120, few)
        check(abs(long.first - 10) < 0.3, "idle: starts \((long.first * 10).rounded() / 10) s after you stop")
        check(long.kinds.count >= 6 && long.gap < 6 && Set(long.kinds.prefix(4)) == Set(few) && zip(long.kinds, long.kinds.dropFirst()).allSatisfy { $0 != $1 }, "idle: with a 2 minute nap, keeps going round your picks: \(long.kinds.map(\.rawValue).joined(separator: ", ")), at most \((long.gap * 10).rounded() / 10) s apart")
        check(long.slept >= 120 && long.slept < 145, "idle: then naps, \(Int(long.slept)) s after you stop")
        run(60); check(scene.action == .sleep, "idle: and stays asleep until you move")
        let brief = still(5, few); check(brief.kinds.isEmpty && brief.slept < 7.5, "idle: with a 5 second nap it goes straight to sleep (\((brief.slept * 10).rounded() / 10) s)")
        let none = still(10, []); check(none.kinds.isEmpty && abs(none.slept - 10) < 3, "idle: with nothing picked it naps on time (\((none.slept * 10).rounded() / 10) s)")
        check(Settings.naps.map(Settings.nap) == ["5 sec", "10 sec", "15 sec", "30 sec", "1 min", "2 min", "3 min", "5 min", "10 min", "15 min", "30 min"] && Settings.naps[Settings.napStop(8)] == 10 && Settings.naps[Settings.napStop(.greatestFiniteMagnitude)] == 1800, "idle: nap times")
        scene.sleepAfter = 8; scene.pastimes = []; run(0.2, to: CGPoint(x: 700, y: 400))
        }
        for corner in [CGPoint(x: 10, y: 10), CGPoint(x: 1390, y: 790), CGPoint(x: 10, y: 790), CGPoint(x: 1390, y: 10)] {
            p = corner; run(3); for k in mine(Pastime.allCases) { ready(k); run(0.1); scene.begin(k, screen); var out = false; run(12) { s in out = out || !screen.insetBy(dx: -30, dy: -30).contains(s.root); return !s.isPlaying }; check(!out, "idle: \(k.rawValue) stays on screen at \(Int(corner.x)),\(Int(corner.y))") }
        }
        if shard[0] == 1 % shard[1] {
            // Sounds: loud enough, never clipped, starting at once and ending without a click
            var spent = 0.0, longest = 0.0
            for k in Sound.allCases {
                let t = CACurrentMediaTime(), takes = (0..<k.takes).map(k.samples); spent += CACurrentMediaTime() - t
                let fine = takes.allSatisfy { v in let peak = v.map(abs).max() ?? 0, first = v.firstIndex { abs($0) > 0.1 } ?? .max; return peak > 0.5 && peak <= 0.95 && abs(v.last ?? 1) < 0.001 && first < 900 && v.allSatisfy(\.isFinite) }
                longest = max(longest, Double(takes[0].count) / Sound.rate)
                check(fine && Set(takes).count == k.takes && (try? AVAudioPlayer(data: k.wav(0))) != nil, "sound: \(k.rawValue) is a clean sound in \(k.takes) takes")
                try? k.wav(0).write(to: dir.appendingPathComponent("sound-\(k.rawValue).wav"))
            }
            print("note  sound: \(Int(spent * 1000)) ms to make them all, longest \(longest) s")
            // Played at no volume, so that running the checks is silent
            let quiet = Speaker(loudness: 0); quiet.muted = true; quiet.play([Noise(sound: .boom)]); check(quiet.ringing == 0, "sound: nothing plays while muted")
            quiet.muted = false; quiet.play([Noise(sound: .boom), Noise(sound: .shell)]); let rang = quiet.ringing; quiet.muted = true; check(quiet.ringing == 0, "sound: muting cuts off what is ringing")
            print("note  sound: \(rang) of 2 played on this Mac's output")
            let d = UserDefaults(suiteName: "meepso-sound-check")!; d.removePersistentDomain(forName: "meepso-sound-check")
            let who = Settings(d); check(who.footprints == .paw, "footprints: paws to begin with"); who.footprints = .heart; check(Settings(d).footprints == .heart, "footprints: your choice is remembered")
            let first = Settings(d); check(first.sound, "sound: on to begin with"); first.sound = false; check(!Settings(d).sound, "sound: mute is remembered"); d.removePersistentDomain(forName: "meepso-sound-check")
            // The rocket
            wear("rocket-launcher"); p = CGPoint(x: 700, y: 400); run(3); scene.begin(.blast, screen); var heard: [Sound: Int] = [:]
            run(30) { s in for n in s.noises { heard[n.sound, default: 0] += 1 }; return !s.isPlaying }
            check(heard[.launch] == 1 && heard[.boom] == 1 && heard[.clank, default: 0] >= 3, "sound: rocket launches, goes off and the cans land")
        }
        // Guns: every round is a bullet that has to travel and a shell that has to land
        for (kind, gun, count) in [(Pastime.cans, "handgun", 3), (.balloons, "assault-rifle", 6)] where shard[0] == 1 % shard[1] {
            for (k, at) in [CGPoint(x: 700, y: 400), CGPoint(x: 60, y: 60), CGPoint(x: 1340, y: 740), CGPoint(x: 700, y: 30)].enumerated() {
                wear(gun); p = at; run(3); scene.begin(kind, screen)
                var heard: [Sound: Int] = [:], frames = 0, early = false, flew = 0, still = true, last = scene.play!, n = 0
                run(30) { s in
                    for n in s.noises { heard[n.sound, default: 0] += 1 }
                    guard let q = s.play else { return true }
                    if !q.shots.isEmpty { flew += 1 }
                    let hits = { (x: Play) in x.bits.prefix(count).filter(\.hit).count }; if hits(q) > hits(last), last.shots.isEmpty { early = true }
                    still = q.bits.dropFirst(count).allSatisfy { $0.z == 0 && hypot($0.vel.dx, $0.vel.dy) < 0.15 * s.body }
                    if k == 0, q.fired > 0, q.shots.isEmpty ? n % 6 == 0 : n % 2 == 0, frames < 48 { shot("8g-\(gun)-" + String(format: "%02d", frames), CGSize(width: 480, height: 320), back: Double(s.root.x - q.spot.x) * 0.5); frames += 1 }
                    n += 1; last = q; return false
                }
                check(last.fired == count && last.bits.prefix(count).allSatisfy(\.hit) && last.bits.count == count * 2, "guns: \(gun) \(k): \(last.fired) rounds, \(count) hits, \(last.bits.count - count) shells")
                let (gunshot, hit, brass) = kind == .cans ? (Sound.pistol, Sound.tin, Sound.shell) : (.rifle, .pop, .longShell)
                check(heard[gunshot] == count && heard[hit] == count && heard[brass, default: 0] >= count, "sound: \(gun) \(k): \(heard[gunshot] ?? 0) shots, \(heard[hit] ?? 0) hits, \(heard[brass] ?? 0) shell bounces")
                check(flew >= count * 3 && !early, "guns: \(gun) \(k): bullets are seen flying (\(flew) frames) and nothing falls before one arrives"); check(still, "guns: \(gun) \(k): shells come to rest on the ground")
            }
        }
        wear()
        // Nothing may go astray in a space as small as the window's preview
        for size in [0.5, 1, 2.5] { for kind in mine(Pastime.allCases) {
            let small = CGRect(x: 0, y: 0, width: 306, height: 500), s = Scene(pack: scene.pack); s.sizeScale = size; s.showCharacter = true
            s.accessories = kind.gear.first.flatMap { Library.accessory($0) }.map { [$0] } ?? []
            for _ in 0..<30 { s.step(1 / 60, SceneInput(pointer: CGPoint(x: 150, y: 250), screen: small)) }
            s.begin(kind, small); var ok = true, n = 0
            while s.isPlaying, n < 2400 { s.step(1 / 60, SceneInput(pointer: CGPoint(x: 150, y: 250), screen: small)); n += 1; let o = s.sprite().origin; if !o.x.isFinite || !o.y.isFinite { ok = false; break } }
            check(ok && !s.isPlaying, "small space: \(kind.rawValue) at \(size)x stays put and finishes")
        } }
    }
    if only == "friends" {
        // Every animal in every color: drawn whole, follows, reaches the dot, keeps to the ground unless it can fly, plays, drives and sleeps
        for a in mine(Animal.all) {
            wear(); scene.pack = Library.character(a.id)!; scene.sleepAfter = 60
            var looks = Set<Data>(), cut = 0
            for n in a.coats.indices { for (k, way) in [Float(0.8), 0, 2.4, 4.4].enumerated() {
                let r = GooseRig(.animal, a); r.coat = n; for _ in 0..<60 { r.step(1 / 60, action: .idle, time: 0, progress: 0, heading: way, speed: 0, dot: [1, 0]) }
                guard let s = GoosePainter.shared?.draw(r, pixels: 240, on: GooseCanvas()), let im = GoosePainter.image(s), let d = im.dataProvider?.data as Data? else { cut += 1; continue }
                if k == 0 { looks.insert(d) }
                let rep = NSBitmapImageRep(cgImage: im), w = rep.pixelsWide, h = rep.pixelsHigh; func solid(_ x: Int, _ y: Int) -> Bool { (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 }
                if (0..<h).contains(where: { solid(0, $0) || solid(w - 1, $0) }) || (0..<w).contains(where: { solid($0, 0) || solid($0, h - 1) }) { cut += 1 }
            } }
            check(looks.count == a.coats.count && cut == 0 && a.coats.count == 1, "\(a.id): \(a.coats.count) colors, all different, and whole in the picture (\(looks.count), \(cut) cut)")
            for n in 0..<8 {
                let w = Double(n) * .pi / 4, c = CGPoint(x: 700, y: 400); p = CGPoint(x: c.x - cos(w) * 200, y: c.y - sin(w) * 200); run(2.5); run(1.4, to: CGPoint(x: c.x + cos(w) * 200, y: c.y + sin(w) * 200)); run(1.2)
                run(0.1, click: true); check(beakGap() < 9, "\(a.id): reaches the dot at \(n * 45) degrees (\(Int(beakGap())) pt)"); if n % 3 == 0 { shot("f-\(a.id)-peck-\(n)") }; run(0.8)
            }
            p = CGPoint(x: 200, y: 400); run(3); var high: Float = 0, took = 0.0
            run(0.25, to: CGPoint(x: 1400, y: 430)); run(4) { s in high = max(high, s.rig.aloft); took += dt; return hypot(p.x - s.root.x, p.y - s.root.y) < 110 }
            check((a.flies || a.swims ? high > 0.2 : high < 0.02) && took < 1.6, "\(a.id): \(a.swims ? "swims through the air" : a.flies ? "flies" : "keeps to the ground") on a long flick (lift \(high)) and arrives \(Int(took * 1000)) ms after it")
            for coat in a.id == "dog" ? [0, 7, 8] : [0] { let m = manners(Library.character(a.id)!, coat: coat, places: [.topLeft, .bottomRight]); check(m.wrong.isEmpty, "\(a.id) \(coat): gets out of the way, keeps its distance, and pounces on legs that don't stretch (\(m.said)) \(m.wrong.joined(separator: "; "))") }
            for n in a.id == "dog" ? [0, 7, 8] : [0] { let f = eating(Library.character(a.id)!, coat: n); check(f.stretch < 1.35 && f.tuck > 0.88 && f.slide < 0.2 && f.dips <= 1 && f.off < 0.25, "\(a.id) \(n): eats with its head down once and its neck neither stretched nor tucked in (\((f.tuck * 100).rounded() / 100) to \((f.stretch * 100).rounded() / 100) times as long, slides \((f.slide * 100).rounded() / 100), down \(f.dips), \((f.off * 100).rounded() / 100) from its food)") }
            let r = roaming(Library.character(a.id)!, coat: a.id == "dog" ? 8 : 0); check(r.wrong.isEmpty, "\(a.id): roams the screen and its edges (\(r.said)) \(r.wrong.joined(separator: "; "))")
            check(a.four || ["penguin", "owl", "banana-cat", "strawberry-cat"].contains(a.id), "\(a.id): gets about on all fours, unless it is a bird or a fruit")
            if a.fights {      // on a click a foot or a fist lands on the dot, on arms and legs that never stretch, with his head up
                for (s, name) in [(GooseRig.Strike.stamp, "stamps on"), (.punch, "punches")] {
                    var long: Float = 0, off: Float = 0, low: Float = 9
                    for w in 0..<8 { let g = GooseRig(.animal, a), h = Float(w) * .pi / 4, far = Float(g.stance.best) + 0.02, d: SIMD2<Float> = [cos(h) * far, sin(h) * far]; g.strike = s
                        for _ in 0..<90 { g.step(1 / 60, action: .idle, time: 0, progress: 0, heading: h, speed: 0, dot: d) }
                        for i in 0..<9 { g.step(1 / 60, action: .peck, time: Float(i) / 60, progress: Float(i) / 27, heading: h, speed: 0, dot: d) }
                        let u = g.uniforms(pixels: 100); long = max(long, u[16].w, u[20].w); for n in 0..<2 { let l = u[27 + n * 4] - u[32 + n]; long = max(long, length(SIMD3<Float>(l.x, l.y, l.z)) / 0.45) }
                        off = max(off, length(g.beak - g.project([far, 0.07, 0]))); low = min(low, u[11].y) }
                    check(long <= 1.01 && off < 0.30 && low > (a.berry ? 0.40 : 0.55), "\(a.id): \(name) the dot with short limbs and his head up (limbs \(long), \(off) off, head \(low) up)")
                }
            }
            if !a.four, !a.swims, !a.fights {      // it bows to peck, and its head never leaves its shoulders
                var most: Float = 0, miss: Float = 0
                for n in 0..<8 {
                    let way = Float(n) * .pi / 4, g = GooseRig(.animal, a), d = SIMD2<Float>(cos(way), sin(way)) * 0.80; g.coat = a.portrait ?? 0
                    for i in 0..<60 { g.step(1 / 60, action: .idle, time: Float(i) / 60, progress: 0, heading: way, speed: 0, dot: d) }
                    let calm = g.neckLength
                    for i in 0..<28 { g.step(1 / 60, action: .peck, time: Float(i) / 60, progress: Float(i) / 27, heading: way, speed: 0, dot: d); most = max(most, g.neckLength / calm); if i == 6 { miss = max(miss, length(g.beak - g.project([0.80, 0.07, 0]))) } }
                }
                check(most < 1.12 && miss < 0.12, "\(a.id): its neck stays the same length when it pecks, and its beak still lands on the dot (\(Int(most * 100))%, \(miss) off)")
            }
            if a.id == "meepso" { for coat in a.portraits { let name = "Meepso"      // longer legs than the other dogs, all of him in the picture whatever he does, no holes in his fur, his nose lands on the dot, and he sleeps low down
                var miss: Float = 0, cut = "", holes = 0, high: Float = 0
                for n in 0..<8 { for act in [Action.idle, .run, .fly, .sit, .peck, .sleep] {
                    let way = Float(n) * .pi / 4, g = GooseRig(.animal, a), d = SIMD2<Float>(cos(way), sin(way)) * 0.80; g.coat = coat
                    for i in 0..<60 { g.step(1 / 60, action: .idle, time: Float(i) / 60, progress: 0, heading: way, speed: 0, dot: d) }
                    let long = act == .sleep ? 240 : act == .peck ? 7 : 60
                    for i in 0..<long { g.step(1 / 60, action: act, time: Float(i) / 60, progress: act == .peck ? Float(i) / 27 : 0, heading: way, speed: act == .run || act == .fly ? 3 : 0, dot: d) }
                    if act == .peck { miss = max(miss, length(g.beak - g.project([0.80, 0.07, 0]))) }; if act == .sleep { high = max(high, g.spine.height) }
                    guard let s = GoosePainter.shared?.draw(g, pixels: 240, on: GooseCanvas()), let im = GoosePainter.image(s) else { cut += " nothing"; continue }
                    let rep = NSBitmapImageRep(cgImage: im), w = rep.pixelsWide, h = rep.pixelsHigh; func clear(_ x: Int, _ y: Int) -> Bool { (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) < 0.6 }
                    if (0..<h).contains(where: { !clear(0, $0) || !clear(w - 1, $0) }) || (0..<w).contains(where: { !clear($0, 0) || !clear($0, h - 1) }) { cut += " \(act) \(n)" }
                    func fur(_ x: Int, _ y: Int) -> Bool { !clear(x, y) && (rep.colorAt(x: x, y: y)?.redComponent ?? 0) > 0.45 }      // not the dark line round a gap between his legs
                    if act == .idle { for y in 1..<h - 1 { for x in 1..<w - 1 where clear(x, y) { if fur(x - 1, y), fur(x + 1, y), fur(x, y - 1), fur(x, y + 1) {
                        let at = SIMD2<Float>((Float(x) / Float(w) - 0.5) * GooseRig.canvas, GooseRig.bottom + (1 - Float(y) / Float(h)) * GooseRig.canvas); if g.tailSpots.contains(where: { length($0 - at) < 0.34 }) { continue }; if length(g.crown - at) < 0.30 { continue }      // you can see between the hairs of the models' tails, and between the tufts that stand up on Meepso's head
                        holes += 1; cut += " hole \(n) at \(x) \(y)" } } } }
                } }
                check(a.dressed(coat).tall > a.tall + 0.12 && Model.exists("meepso") && miss < 0.12 && cut.isEmpty && high < 0.32, "\(name): long legs, nose on the dot, all in the picture, no holes, and lies down to sleep (\(miss) off, cut:\(cut), \(holes) holes, \(high) high)")
            } }
            if a.four, !a.swims, !a.hops {      // once it stops it stands still: no foot goes up again, and none slides back to where it stood before
                for coat in [0] { let r = stopping(a.id, coat); check(r.lifts == 0 && r.slid < 0.03, "\(a.id) \(coat): stops without shuffling its feet (\(r.lifts) lifted again, \(r.slid) slid)") }
            }
            if a.id == "meepso" {      // her neck stays in shape
                for (coat, who) in [(0, "Meepso")] { let n = neckWarp(coat); check(n.most < 6.5, "\(who): the neck keeps its shape in every pose (stretched \(n.most) times at most)") }
            }
            if a.id == "meepso" {      // the model's long tail stays in the picture on the way from one thing to the next as well
                for coat in [0] { var cut = ""
                for n in 0..<8 { for act in [Action.sleep, .sit, .run, .walk] {
                    let way = Float(n) * .pi / 4, g = GooseRig(.animal, a), d = SIMD2<Float>(cos(way), sin(way)) * 0.80; g.coat = coat
                    for i in 0..<60 { g.step(1 / 60, action: .idle, time: Float(i) / 60, progress: 0, heading: way, speed: 0, dot: d) }
                    for i in 0..<150 {
                        let now: Action = i < 110 ? act : .idle; g.step(1 / 60, action: now, time: 1 + Float(i) / 60, progress: 0, heading: way, speed: now == .run ? 3 : now == .walk ? 1 : 0, dot: d); if i % 5 != 0 { continue }
                        guard let s = GoosePainter.shared?.draw(g, pixels: 120, on: GooseCanvas()), let im = GoosePainter.image(s) else { cut += " nothing"; continue }
                        let rep = NSBitmapImageRep(cgImage: im), w = rep.pixelsWide, h = rep.pixelsHigh; func ink(_ x: Int, _ y: Int) -> Bool { (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) >= 0.6 }
                        if (0..<h).contains(where: { ink(0, $0) || ink(w - 1, $0) }) || (0..<w).contains(where: { ink($0, 0) || ink($0, h - 1) }) { cut += " \(act) \(n) at \(i)" }
                    }
                } }
                check(cut.isEmpty, "Meepso: all in the picture while lying down, sitting, running and stopping again (cut:\(cut))") }
            }
            if a.id == "meepso" { for coat in a.portraits { let name = "Meepso"      // the tongue is only out when they pant
                let g = GooseRig(.animal, a); g.coat = coat; var t = 0.0, out = 0.0, first = 0.0, short = false
                func go(_ act: Action, _ secs: Double) { for _ in 0..<Int(secs * 60) { t += 1 / 60; g.step(1 / 60, action: act, time: Float(t), progress: 0, heading: 1.57, speed: act == .run ? 3 : act == .walk ? 1 : 0, dot: [0, 1]); if g.pant > 0.5 { out += 1 / 60; if first == 0 { first = t } } } }
                for _ in 0..<4 { go(.run, 4); go(.idle, 0.5); go(.walk, 3); go(.idle, 0.5) }; short = out > 0      // plenty of moving, but never five seconds without a stop
                t = 0; go(.run, 3); go(.walk, 3); go(.idle, 6)
                check(!short && abs(first - 5) < 0.15 && abs(out - 3) < 0.15, "\(name): tongue out only after five seconds on the move without a break, for three seconds (after \(first), for \(out))")
            } }
            if a.id == "meepso" { for coat in a.portraits {      // Meepso wags while she stands, sits after five seconds without getting up again, and finds something to do after ten
                let s = Scene(pack: Library.character("meepso")!); s.coat = coat; s.sleepAfter = 60; s.pastimes = [.piano]; var at = CGPoint(x: 500, y: 400), t = 0.0, sat = 0.0, up = 0, began = 0.0, wide: [Float] = [], cut = ""; let mine = true
                func go(_ v: Double) { at.x += v / 60; s.step(1 / 60, SceneInput(pointer: at, screen: CGRect(x: 0, y: 0, width: 1400, height: 800))) }
                for _ in 0..<120 { go(170) }
                for i in 0..<660 { go(0); t += 1 / 60; if s.isPlaying { began = t; break }
                    if s.rig.seated { if sat == 0 { sat = t } } else if sat > 0 { up += 1 }; if t > 2, t < 4.5 { wide.append(s.rig.tailSide) }
                    if i % 4 == 0, t < 6, let p = GoosePainter.shared?.draw(s.rig, pixels: 120, on: GooseCanvas()), let im = GoosePainter.image(p) { let rep = NSBitmapImageRep(cgImage: im), w = rep.pixelsWide; func ink(_ x: Int, _ y: Int) -> Bool { (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) >= 0.6 }
                        if (0..<w).contains(where: { ink(0, $0) || ink(w - 1, $0) || ink($0, 0) || ink($0, w - 1) }) { cut += " \(t)" } } }
                let swings = zip(wide, wide.dropFirst()).filter { $0 * $1 < 0 }.count, far = (wide.max() ?? 0) - (wide.min() ?? 0)
                check(mine ? abs(sat - 5) < 0.1 && up == 0 && abs(began - 10) < 0.1 && swings >= 8 && far > 0.3 && cut.isEmpty : sat == 0 && abs(began - 5) < 0.1, "dog \(coat): \(mine ? "wags, sits after five seconds and stays down, and" : "") starts an idle after \(mine ? "ten" : "five") (sat at \(sat), up again \(up), began at \(began), \(swings) swings \(far) wide, cut:\(cut))")
            } }
            for coat in a.portraits { let g = GooseRig(.animal, a); g.coat = coat; let c = capeFlow(g, level: a.swims); check(c.ok, "\(a.id) \(coat): a cape hangs, streams out behind when it runs, ripples, swings on a turn and settles again (\(c.said))") }
            if a.four, !a.low, !a.hops, a.stance == .toes || a.stance == .hoof {      // quick, it gallops: pairs of feet work together, it stretches right out, and all four leave the ground
                for coat in a.portraits {
                    let g = GooseRig(.animal, a); g.coat = coat; var air = 0, wide: Float = 0, narrow: Float = 9, pairs: Float = 0, sunk: Float = 0, most = 0
                    for i in 0..<240 {
                        g.step(1 / 120, action: .run, time: Float(i) / 120, progress: 0, heading: 0, speed: 5, dot: [2, 0]); if i < 120 { continue }
                        let f = g.paws, span = (f[0].x + f[1].x - f[2].x - f[3].x) / 2; wide = max(wide, span); narrow = min(narrow, span); pairs = max(pairs, abs(f[0].x - f[1].x), abs(f[2].x - f[3].x)); sunk = min(sunk, f.map(\.y).min()!)
                        air = f.allSatisfy { $0.y > 0.02 } ? air + 1 : 0; most = max(most, air)
                    }
                    check(most >= 3 && wide > narrow + 0.7 && pairs < 0.45 && sunk > -0.01, "\(a.id) \(coat): gallops when it's quick (\(most) frames in the air, feet \(narrow) to \(wide) apart, pairs within \(pairs))")
                }
            }
            if a.id == "meepso" {      // Meepso sits down by herself with her neck craned out, gets up to go, and sleeps on her back with her legs in the air
                let g = GooseRig(.animal, a); 
                for i in 0..<420 { g.step(1 / 60, action: .idle, time: Float(i) / 60, progress: 0, heading: 0.3, speed: 0, dot: [1, 0]) }; let sits = g.pose2, low = g.spine.height
                for i in 0..<60 { g.step(1 / 60, action: .walk, time: Float(i) / 60, progress: 0, heading: 0.3, speed: 1, dot: [2, 0]) }; let up = g.spine.height
                for i in 0..<300 { g.step(1 / 60, action: .sleep, time: Float(i) / 60, progress: 0, heading: 0.3, speed: 0, dot: [1, 0]) }; let naps = g.pose2
                check(sits.ahead > 0.2 && sits.up < 0.30 && up > low + 0.1 && naps.paws > 0.25, "Meepso: sits up with her neck craned out level, gets up to walk, and sleeps on her back, legs in the air (\(sits), \(low), \(up), \(naps))")
            }
            if a.tail != nil {      // no corners in the tail, whatever it is doing
                let g = GooseRig(.animal, a); var most: Float = 0, when = ""
                for (act, speed, turns) in [(Action.idle, 0, 0), (.walk, 2, 0), (.run, 6, 0), (.fly, 12, 0), (.idle, 0, 2.6), (.peck, 0, 0), (.sleep, 0, 0)] as [(Action, Float, Float)] {
                    for i in 0..<120 { g.step(1 / 60, action: act, time: Float(i) / 60, progress: Float(i) / 120, heading: turns, speed: speed, dot: [1, 0]); if i > 10, g.tailKink > most { most = g.tailKink; when = "\(act)" } }
                }
                check(most < 48, "\(a.id): its tail bends smoothly (\(Int(most)) degrees at most between one of its pieces and the next, in \(when))")
            }
            if a.four, !a.swims {      // real legs: elbows point back, knees forward, and they fold more in the air than on the ground
                let g = GooseRig(.animal, a); for _ in 0..<90 { g.step(1 / 60, action: .idle, time: 0, progress: 0, heading: 0, speed: 0, dot: [1, 0]) }
                let still = g.bends; var most: Float = 0, bad = 0
                for i in 0..<180 { g.step(1 / 60, action: .walk, time: Float(i) / 60, progress: 0, heading: 0, speed: 2, dot: [1, 0]); for b in g.bends { most = max(most, b.angle); if b.angle > 150 { bad += 1 } } }
                check((a.low || still.allSatisfy(\.right)) && still.allSatisfy { $0.angle > 3 && $0.angle < 110 } && most > still.map(\.angle).min()! + 10 && bad == 0, "\(a.id): legs have joints (standing \(still.map { Int($0.angle) }) degrees, up to \(Int(most)) when walking)")
            }
            if a.hops {
                for far in [0.6, 1.6, 4.0] {
                    let g = GooseRig(.animal, a), l = Scene.Leap(far, unit: 1, hurry: 0.3), all = l.takes.reduce(0, +); var at = 0.0, front = 0.0, back = 0.0, up = false
                    for _ in 0..<60 { g.step(1 / 60, action: .idle, time: 0, progress: 0, heading: 0, speed: 0, dot: [1, 0]) }
                    while at < all { at += 1 / 240; var t = at, s = 0; while s < 3, t >= l.takes[s] { t -= l.takes[s]; s += 1 }
                        g.jump = .init(stage: s, k: Float(min(1, t / l.takes[s])), height: Float(l.height), slid: s == 0 ? 0 : 0.2, power: Float(l.power)); g.step(1 / 240, action: .walk, time: 0, progress: 0, heading: 0, speed: 0, dot: [1, 0])
                        let y = g.soles; if s == 2, y.front > 0.12, y.back > 0.12 { up = true }; if up, front == 0, y.front < 0.055 { front = at }; if up, back == 0, y.back < 0.065 { back = at } }
                    check(up && front > 0 && back > front + 0.02, "\(a.id): jumping \(far) lengths, all four feet leave the ground and the front ones land \(Int((back - front) * 1000)) ms before the back ones")
                }
                for speed in [150.0, 400, 900] {
                    let s = Scene(pack: Library.character(a.id)!); var at = CGPoint(x: 200, y: 400), last = CGPoint.zero, slid = 0.0, lands = 0, was = 0
                    func go(_ v: Double) { at.x += v / 60; s.step(1 / 60, SceneInput(pointer: at, screen: CGRect(x: 0, y: 0, width: 6000, height: 900))) }
                    for _ in 0..<120 { go(0) }; last = s.root
                    for _ in 0..<240 { go(speed); let stage = s.leap?.stage ?? -1; if stage != 1, stage != 2, was != 2 { slid += hypot(s.root.x - last.x, s.root.y - last.y) }; last = s.root; if stage == 3, was == 2 { lands += 1 }; was = stage }
                    for _ in 0..<90 { go(0) }
                    check(slid < 0.5 && lands >= 4 && s.leap == nil && at.x - s.root.x < 90, "\(a.id): at \(Int(speed)) pt a second it takes \(lands) jumps in 4 seconds, slides \(Int(slid)) pt and stops \(Int(at.x - s.root.x)) pt behind the dot")
                }
            }
            if a.swims {
                run(2); var low: Float = 9, prints = 0; run(1.6, to: CGPoint(x: 900, y: 500)) { s in low = min(low, s.rig.aloft); prints += s.particles.filter(\.flat).count; return false }; shot("f-\(a.id)-swim")
                // It gets along by a wave down its whole length, with nothing of a walk in it: level, no steps, and its tail swings later and wider than its nose
                var nose: [Float] = [], tip: [Float] = [], lifts: [Float] = [], steps = scene.rig.turnSteps
                for r in [GooseRig(.animal, a)] {
                    for n in 0..<240 { r.step(1 / 60, action: .walk, time: Float(n) / 60, progress: 0, heading: 0, speed: 2, dot: [1, 0]); if n >= 60 { let s = r.spine; nose.append(s.nose); tip.append(s.tip); lifts.append(s.height) } }
                    steps = r.turnSteps; for n in 0..<60 { r.step(1 / 60, action: .idle, time: Float(n) / 60, progress: 0, heading: 3, speed: 0, dot: [1, 0]) }; steps = r.turnSteps - steps
                }
                func reach(_ v: [Float]) -> Float { v.max()! - v.min()! }
                func along(_ late: Int) -> Float { var sum: Float = 0; for n in 0..<(nose.count - 50) { sum += nose[n] * tip[n + late] }; return sum }
                var jolt: Float = 0, late = 0, best = -Float.infinity
                for n in 2..<lifts.count { let d: Float = lifts[n] - 2 * lifts[n - 1] + lifts[n - 2]; jolt = max(jolt, abs(d)) }
                for n in 0..<50 { let v = along(n); if v > best { best = v; late = n } }
                check(reach(tip) > 0.35 && reach(tip) > 2.5 * reach(nose), "\(a.id): swims with its tail (\(reach(tip)) wide) and hardly shakes its head (\(reach(nose)))")
                check(late > 6 && late < 45, "\(a.id): the wave runs back along it, \(late) frames from nose to tail")
                check(steps == 0 && jolt < 0.001, "\(a.id): takes no steps, and doesn't bob (\(jolt))")
                check(low > 0.2 && prints == 0, "\(a.id): never touches the ground when going slowly either (at least \(low) up), and leaves no footprints (\(prints))")
            }
            run(1.5); run(0.35, right: true); shot("f-\(a.id)-word"); check(scene.particles.contains { $0.word == a.word }, "\(a.id): says \(a.word)"); run(2)
            for k in [Pastime.piano, .painting, .kite, .weights, .present] {
                if k == .weights { bench(a.id) }
                p = CGPoint(x: 700, y: 400); run(2); scene.begin(k, screen); var n = 0, bad = false
                run(30) { s in n += 1; if n == 240 { shot("f-\(a.id)-\(k.rawValue)", CGSize(width: 420, height: 320)) }; let b = s.beakNow(); bad = bad || !b.dx.isFinite || !b.dy.isFinite; return !s.isPlaying }
                check(!scene.isPlaying && n > 200 && !bad && scene.hop == 0, "\(a.id): \(k.rawValue) finishes")
            }
            wear("jeep", "santa-hat"); p = CGPoint(x: 400, y: 400); run(1); run(1, to: CGPoint(x: 800, y: 400)); run(1); shot("f-\(a.id)-jeep"); check(scene.riding, "\(a.id): drives"); wear()
            scene.sleepAfter = 5; run(9); check(scene.action == .sleep, "\(a.id): sleeps"); shot("f-\(a.id)-sleep")
        }
    }
    if part("gear") {
        // Gear from every side
        scene.sleepAfter = 8
        for g in mine(Gear.all.map(\.id)) {
            wear(g); let car = Gear.vehicles.contains(g)
            for (n, a) in [0.0, .pi / 4, .pi / 2, .pi * 1.25, .pi * 1.5, .pi * 1.8].enumerated() {
                p = CGPoint(x: 700 - cos(a) * 200, y: 400 - sin(a) * 200); run(3); run(1.4, to: CGPoint(x: 700 + cos(a) * 200, y: 400 + sin(a) * 200)); shot("9-\(g)-\(n)", CGSize(width: 300, height: 260))
                if n == 0, car { check(scene.particles.allSatisfy { $0.stamp != .track || $0.life < 1 }, "gear: \(g): tracks fade within a second") }
            }
            run(1.5); run(0.1, click: true); check(beakGap() < 9, "gear: \(g): pecks the dot (\(Int(beakGap())) pt)"); shot("9-\(g)-6", CGSize(width: 300, height: 260)); check(!car || scene.riding, "gear: \(g) drives")
            if car { run(1); scene.begin(.drive, screen); run(3.3); shot("9-\(g)-8", CGSize(width: 420, height: 320)); run(20) { !$0.isPlaying }; check(!scene.isPlaying, "gear: \(g): shows off and stops") }
            run(14); check(scene.action == .sleep, "gear: \(g): sleeps"); shot("9-\(g)-7", CGSize(width: 300, height: 260))
        }
    }
    if part("basics"), pack.species != .goose {
        // No wings: flat out it stays on the ground, galloping or in big jumps with landings in between, and still arrives soon
        wear(); p = CGPoint(x: 200, y: 400); run(3); var high: Float = 0, lands = 0, was = -1, took = 0.0, fast = false
        func watch(_ s: Scene) -> Bool { high = max(high, s.rig.aloft); fast = fast || s.action == .fly; let l = s.leap?.stage ?? -1; if l == 2, was != 2 { lands += 1 }; was = l; took += dt; return hypot(p.x - s.root.x, p.y - s.root.y) < 95 && p.x > 1399 }
        run(0.25, to: CGPoint(x: 1400, y: 430)); run(4, until: watch)
        check(high < 0.02 && fast && took < 1.6 && (!scene.hopper || lands >= 3), "keeps to the ground on a long flick (lift \(high), \(lands) jumps) and arrives \(Int(took * 1000)) ms after it")
    }
    if part("basics") {
        // Turning on the spot: steps round, and a foot that is down stays exactly where it is
        for (name, rate) in [("half a turn at once", Float(0)), ("round and round", 3), ("round and round fast", 7)] {
            let g = GooseRig(pack.species, pack.animal); var way: Float = 0.4, slip: Float = 0, both = 0, was = [g.track(0), g.track(1)], down = [true, true], turned: Float = 0, facing = g.yaw
            for _ in 0..<90 { g.step(1 / 60, action: .idle, time: 0, progress: 0, heading: way, speed: 0, dot: [cos(way), sin(way)]) }
            was = [g.track(0), g.track(1)]; let before = g.turnSteps; if rate == 0 { way += 3 }; facing = g.yaw
            for _ in 0..<120 {
                way += rate / 60; g.step(1 / 60, action: .idle, time: 0, progress: 0, heading: way, speed: 0, dot: [cos(way), sin(way)])
                turned += abs(remainder(g.yaw - facing, 2 * .pi)); facing = g.yaw
                for n in 0..<2 { let at = g.track(n), low = g.feetUp[n] == 0; if low, down[n] { slip = max(slip, simd_length(at - was[n])) }; was[n] = at; down[n] = low }
                if !down[0], !down[1] { both += 1 }
            }
            let steps = g.turnSteps - before
            check(steps >= 4 && slip < 0.012 && both == 0, "turning, \(name): \(steps) steps for \(Int(turned * 57.3)) degrees, feet on the ground slip \((slip * 1000).rounded() / 1000) at most")
        }
    }
    if part("basics") {
        // The real thing: the dot goes round it, close by. It follows with its feet, not by spinning like a top
        wear(); p = CGPoint(x: 700, y: 400); run(3); let c = scene.root, r = 0.9 * scene.body, from = scene.rig.turnSteps, began = scene.rig.yaw; var hops = 0, was = -1, spun = 0.0, last = Double(began)
        for i in 0..<180 {
            let a = Double(i) / 60 * 2.6; p = CGPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r * GooseRig.ground); run(dt); let l = scene.leap?.stage ?? -1; if l == 1, was != 1 { hops += 1 }; was = l
            spun += abs(remainder(Double(scene.rig.yaw) - last, 2 * .pi)); last = Double(scene.rig.yaw)
            if i % 6 == 0, i < 144 { shot(String(format: "9-spin-%02d", i / 6), CGSize(width: 260, height: 220)) }
        }
        let steps = scene.rig.turnSteps - from
        check(spun > 4 && steps + hops * 2 >= 8, "circling the dot round it: \(steps) steps and \(hops) hops for \(Int(spun * 57.3)) degrees")
    }
    if part("strip") {     // following, a picture every 1/20 second: --part strip
        p = CGPoint(x: 200, y: 400); run(2); for n in 0..<24 { run(0.05, to: CGPoint(x: p.x + 17, y: p.y + (n > 11 ? 9 : 0))); shot(String(format: "9-strip-%02d", n), CGSize(width: 300, height: 220)) }
        run(2); p = CGPoint(x: 200, y: 400); run(3); p = CGPoint(x: 2000, y: 400); for n in 0..<24 { run(0.034); shot(String(format: "9-fast-%02d", n), CGSize(width: 300, height: 220), back: (scene.dot.x - scene.root.x) / 2) }
    }
    if part("dots") {
        // Every shape, color and icon: points at the exact spot, stands out, and still turns into the bar, the arrow and the bigger one for links
        scene.showCharacter = false; scene.footprints = .off; scene.contrail = .off; scene.sleepAfter = 60; scene.pastimes = []
        func seen(_ save: String? = nil) -> (box: CGRect, middle: [Int]) {
            let n = 160, c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.scaleBy(x: 2, y: 2); renderer.draw(scene, origin: CGPoint(x: scene.dot.x - 40, y: scene.dot.y - 40)); CATransaction.flush(); renderer.root.render(in: c)
            let d = c.data!.assumingMemoryBound(to: UInt8.self); var a = (n, n, -1, -1)
            for y in 0..<n { for x in 0..<n where d[(y * n + x) * 4 + 3] > 140 { a = (min(a.0, x), min(a.1, y), max(a.2, x), max(a.3, y)) } }
            if let save { try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("\(save).png")) }
            let m = (80 * n + 80) * 4; return (CGRect(x: Double(a.0 - 80) / 2, y: Double(a.1 - 80) / 2, width: Double(a.2 - a.0 + 1) / 2, height: Double(a.3 - a.1 + 1) / 2), (0..<4).map { Int(d[m + $0]) })
        }
        p = CGPoint(x: 700, y: 400); run(1)
        for l in DotLook.allCases {
            scene.look = l; scene.tint = 0xFFFFFF; run(1); let a = seen("6-dot-" + l.rawValue)
            check(abs(a.box.midX) < 2.6 && abs(a.box.midY) < 2.6 && a.box.width > 9 && a.box.width < 27 && a.box.height > 9 && a.box.height < 27, "dot: \(l.rawValue) sits on the exact spot, \(a.box.width) by \(a.box.height) pt")
            run(0.6, shape: .link); let b = seen(); check(b.box.width > a.box.width * 1.25, "dot: \(l.rawValue) grows over links")
            run(0.6, shape: .text); let t = seen(); check(t.box.height > t.box.width * 3 && t.box.width < 7 && t.middle.prefix(3).allSatisfy { $0 > 240 }, "dot: \(l.rawValue) becomes a bar over text")
            run(0.6, shape: .resize(angle: 0, both: true)); let e = seen(); check(e.box.width > e.box.height * 1.4 && e.middle[0] > 240, "dot: \(l.rawValue) becomes an arrow at a window's edge")
            run(0.8); let z = seen(); check(abs(z.box.width - a.box.width) < 0.6 && abs(z.box.height - a.box.height) < 0.6, "dot: \(l.rawValue) comes back afterwards")
        }
        for c in DotLook.colors { for l in [DotLook.circle, .heart] {
            scene.look = l; scene.tint = c.hex; run(0.4); let m = seen().middle, w = [c.hex >> 16 & 255, c.hex >> 8 & 255, c.hex & 255]
            check(zip(m, w).allSatisfy { abs($0 - $1) < 6 }, "dot: \(l.rawValue) in \(c.name)")
        } }
        let name = "app.meepsocursor.look", d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
        let one = Settings(d); check(one.look == .circle && one.tint == 0xFFFFFF, "dot: starts as the white dot"); one.look = .strawberry; one.tint = 0xFF3D94
        let two = Settings(d); check(two.look == .strawberry && two.tint == 0xFF3D94, "dot: your choice is remembered"); d.removePersistentDomain(forName: name)
        check(DotLook.icons.count == 50 && DotLook.colors.count == 15 && DotLook.shapes.count == 50, "dot: fifty icons, fifteen colors, fifty shapes")
        check(Set(DotLook.allCases.map { $0.picture(0xFFFFFF).dataProvider?.data as Data? }).count == 100 && Set(DotLook.allCases.map(\.title)).count == 100, "dot: a hundred that all look different, each with its own name")
        scene.showCharacter = true; scene.look = .circle; scene.tint = 0xFFFFFF
    }
    if part("trails") {
        // The piano is played from its left, wherever the character and the dot are, and nobody walks through it
        for (n, from) in [CGPoint(x: 700, y: 400), CGPoint(x: 1395, y: 400), CGPoint(x: 5, y: 400), CGPoint(x: 1395, y: 795), CGPoint(x: 1395, y: 5)].enumerated() { for side in [-300.0, 300] {
            wear(); p = CGPoint(x: from.x - side, y: from.y); run(1); run(0.5, to: from); run(3); scene.begin(.piano, screen); let b = scene.body, at = scene.play!.spot; var through = false, right = false
            run(20) { s in guard let q = s.play else { return true }
                if q.stage == 1, abs(s.root.x - at.x) < 0.7 * b, abs(s.root.y - at.y) / s.flatten < 0.5 * b { through = true }
                if q.stage == 3 { right = s.root.x < at.x && cos(s.heading) > 0.9 }; return false }
            check(right && !through && !scene.isPlaying, "piano: played from its left, and walked round, \(n) from the \(side < 0 ? "right" : "left")")
        } }
        // What it holds is out of the way for anything that isn't about it, and back as soon as that ends or you do something
        for (item, k) in [("handgun", Pastime.piano), ("assault-rifle", .campfire), ("guitar", .kite), ("umbrella", .weights), ("lollipop", .reading), ("sword", .dance)] {
            wear(item, "top-hat"); p = CGPoint(x: 700, y: 400); run(2); let before = scene.rig.worn.contains(item)
            scene.begin(k, screen); run(3); let during = scene.rig.worn; shot("6-stowed-\(k.rawValue)", CGSize(width: 420, height: 320))
            if k == .piano { run(30) { !$0.isPlaying } } else { run(0.05, to: CGPoint(x: 720, y: 400)) }
            check(before && !during.contains(item) && during.contains("top-hat") && !scene.isPlaying && scene.rig.worn.contains(item), "stowed: \(item) is put away for \(k.rawValue), and then it is back")
        }
        for (item, k) in [("handgun", Pastime.cans), ("guitar", .concert), ("umbrella", .rain)] { wear(item); run(1); scene.begin(k, screen); run(1); check(scene.rig.worn.contains(item), "stowed: \(item) stays in hand for \(k.rawValue)"); scene.endPlay() }
        wear("jeep", "sword"); run(1); scene.begin(.drive, screen); run(1); check(scene.rig.worn.contains("sword"), "stowed: a sword stays in hand for a drive"); scene.endPlay(); wear()
        scene.sleepAfter = 60
        for f in Footprints.allCases where f != .off { scene.footprints = f; scene.contrail = .off; p = CGPoint(x: 400, y: 400); run(3); run(1.3, to: CGPoint(x: 660, y: 430)); check(scene.particles.contains { $0.stamp == f.stamp }, "footprints: \(f.rawValue)"); check(scene.particles.allSatisfy { $0.life < 1 }, "footprints: \(f.rawValue) fade within a second"); shot("7-foot-" + f.rawValue, CGSize(width: 360, height: 200)) }
        scene.footprints = .off
        for c in Contrail.allCases where c != .off { scene.contrail = c; p = CGPoint(x: 200, y: 400); run(3); run(0.4, to: CGPoint(x: 1000, y: 460)); check(scene.particles.contains { $0.stamp == c.stamp }, "contrail: \(c.rawValue)"); shot("7-trail-" + c.rawValue, CGSize(width: 560, height: 220), back: 230) }
    }
    if part("skins") {
        wear(); p = CGPoint(x: 700, y: 400); run(2)
        var cost = 0.0; for _ in 0..<60 { run(dt); scene.paint(scale: 2); cost += GoosePainter.shared!.lastGPU / 60 }
        print("note  3D: \((cost * 10000).rounded() / 10) ms of GPU time a frame at the default size")
        wear("jeep", "assault-rifle", "top-hat", "sunglasses", "scarf"); run(1); cost = 0; for _ in 0..<60 { run(dt); scene.paint(scale: 2); cost += GoosePainter.shared!.lastGPU / 60 }
        if true {      // compared with the plain model everything is built on, so that a busy computer doesn't matter
            func time(_ r: GooseRig) -> Double {
                let c = GooseCanvas(); var all: [Double] = []
                for i in 0..<16 { r.step(1 / 60, action: .walk, time: Float(i) / 60, progress: 0, heading: 0.5 + Float(i) * 0.1, speed: 2, dot: [1, 0]); _ = GoosePainter.shared?.draw(r, pixels: 240, on: c); all.append(GoosePainter.shared?.lastGPU ?? 0) }
                return all.sorted()[5]
            }
            let par = time(GooseRig()); var worst = 0.0, who = ""
            for a in Animal.all { for coat in a.portraits { let r = GooseRig(.animal, a); r.coat = coat; let t = time(r); if t > worst { worst = t; who = "\(a.id) \(coat)" } } }
            print("note  3D: the slowest animal is \(who), \(String(format: "%.1f", worst * 1000)) ms of GPU time a frame next to the goose's \(String(format: "%.1f", par * 1000))"); check(worst < 6 * par, "3D: no animal is slow to draw")
            for s in smoothness(["meepso"]) {
                print("note  smooth: \(s.name) at full size, the dot waits \(String(format: "%.1f", s.wait * 1000)) ms, \(Int(s.pictures)) pictures a second, detail \(String(format: "%.2f", s.detail))")
                check(s.wait < 0.008, "smooth: the dot never waits for \(s.name) at full size"); check(s.pictures >= 15, "smooth: \(s.name) keeps moving at full size")
            }
        }
        print("note  3D: \((cost * 10000).rounded() / 10) ms of GPU time a frame wearing the lot"); shot("95-the-lot")
        // Skins: five each, all different
        for g in Gear.all {
            let set = Skin.all[g.id] ?? [], looks = set.indices.map { n -> Data? in
                let r = GooseRig(pack.species, pack.animal); r.worn = [g.id]; r.skins = [g.id: n]
                for _ in 0..<60 { r.step(1 / 60, action: .idle, time: 0, progress: 0, heading: g.place == .eyes ? 1.25 : g.place == .back ? -0.6 : 0.4, speed: 0, dot: [1, 0]) }
                return GoosePainter.shared!.draw(r, pixels: 300, on: GooseCanvas()).flatMap { GoosePainter.image($0) }.flatMap { NSBitmapImageRep(cgImage: $0).tiffRepresentation }
            }
            check(set.count == 5 && !looks.contains(nil) && Set(looks).count == 5, "skins: \(g.id) has five that look different")
        }
        check(Set(Skin.all.keys) == Set(Gear.all.map(\.id)), "skins: every built-in item has them")
    }
    if only == "movie" { movie() }
    print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED"); if failures > 0 { exit(1) }
}

/// Opens the customize window by itself with throwaway settings, clicks through it and prints what changed.
func checkWindow() {
    let name = "app.meepsocursor.check", d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
    let s = Settings(d), w = SettingsWindow(s, reload: {})
    app.finishLaunching(); w.open()
    // Real scrolling over the window is ignored, so it can't move things under the test clicks
    var scrolls = 0
    func wait(_ t: Double) {
        let end = Date() + t
        while Date() < end { if let e = app.nextEvent(matching: .any, until: Date() + 0.01, inMode: .default, dequeue: true) { if e.type == .scrollWheel { scrolls += 1 } else { app.sendEvent(e) } } }
    }
    wait(2)
    let win = w.window!; print("window", win.windowNumber); fflush(stdout)
    func click(_ x: Double, _ y: Double) {   // from the window's top left
        let p = NSPoint(x: x, y: win.frame.height - y)
        for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            app.postEvent(NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!, atStart: false)
        }
        wait(0.5)
    }
    func find(_ v: NSView) -> NSScrollView? { (v as? NSScrollView) ?? v.subviews.lazy.compactMap(find).first }
    if CommandLine.arguments.contains("--bottom") {
        if let v = find(win.contentView!), let doc = v.documentView {
            v.contentView.scroll(to: NSPoint(x: 0, y: doc.isFlipped ? doc.frame.height - v.contentView.bounds.height : 0)); v.reflectScrolledClipView(v.contentView)
        }
    }
    wait(1)
    let points = CommandLine.arguments.filter { $0.hasPrefix("@") }.map { $0.dropFirst().split(separator: ",").compactMap { Double($0) } }
    if let n = CommandLine.arguments.firstIndex(of: "--with") { for x in CommandLine.arguments[n + 1].split(separator: ",").map(String.init) { s.toggle(x) }; wait(1) }
    for p in points where p.count == 2 { click(p[0], p[1]); print("click", p, "->", s.accessories, s.skins, s.size, s.footprints, s.contrail, "dot", s.dot, "paused", s.paused, "scrolled to", find(win.contentView!)?.contentView.bounds.minY ?? -1, "real scrolls", scrolls); fflush(stdout) }
    wait(3)
    // --picture <file>: the window as it draws itself, for when the screen is locked (the preview, drawn by the GPU, stays empty)
    if let n = CommandLine.arguments.firstIndex(of: "--picture"), let v = win.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) { v.cacheDisplay(in: v.bounds, to: rep); let whole = NSImage(size: v.bounds.size, flipped: false) { r in win.effectiveAppearance.performAsCurrentDrawingAppearance { NSColor(white: 0.16, alpha: 1).setFill(); r.fill() }; return rep.draw(in: r) }; print("perch", s.perch, s.perchAfter, "distance", s.distance); try? NSBitmapImageRep(data: whole.tiffRepresentation!)?.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: CommandLine.arguments[n + 1])) }
    win.close(); d.removePersistentDomain(forName: name)
}

/// Every item in every skin, on the goose (or another character), as one picture: --render-skins <file> [item,item… or a shelf's name] [character]
func renderSkins(_ out: String, _ only: [String], _ who: String = "meepso") {
    let all = Gear.all.filter { only.isEmpty || only.contains($0.id) }, cell = 190, across = 15, rows = (all.count * 5 + across - 1) / across, beast = Animal.find(who)
    let c = CGContext(data: nil, width: cell * across, height: cell * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height)); c.interpolationQuality = .high
    for (i, g) in all.enumerated() { for n in 0..<5 {
        let r = GooseRig(beast == nil ? Species(rawValue: who) ?? .goose : .animal, beast); r.worn = [g.id]; r.skins = [g.id: n]
        for _ in 0..<90 { r.step(1 / 60, action: .idle, time: 0, progress: 0, heading: g.place == .eyes ? 1.25 : g.place == .back ? -0.6 : 0.5, speed: 0, dot: [1, 0]) }
        guard let s = GoosePainter.shared?.draw(r, pixels: 600, on: GooseCanvas()), let im = GoosePainter.image(s)?.cropping(to: CGRect(x: 50, y: 0, width: 500, height: 500)) else { continue }
        let k = i * 5 + n; c.draw(im, in: CGRect(x: k % across * cell, y: (rows - 1 - k / across) * cell, width: cell, height: cell))
    } }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// Everything the window and the menu list is in alphabetical order, complete, with a picture and a name of its own.
private func checkLists(_ check: (Bool, String) -> Void) {
    func ordered(_ t: [String]) -> Bool { zip(t, t.dropFirst()).allSatisfy { $0.localizedStandardCompare($1) == .orderedAscending } }   // also means no name twice
    let items = Library.accessories().filter { Gear.find($0.id) != nil }
    check(Animal.all.map(\.name) == ["Meepso"], "lists: Meepso and nobody else")
    for s in Gear.Shelf.allCases { let t = items.filter { $0.shelf == s }.map(\.title); check(t.count == (s == .wearables ? 51 : 50) && ordered(t), "lists: \(s.rawValue) by name") }
    check(Pastime.listed.count == 51 && ordered(Pastime.listed.map(\.title)), "lists: idle activities by name")
    check(Footprints.listed.count == 51 && Footprints.listed[0] == .off && ordered(Footprints.listed.dropFirst().map(\.title)), "lists: footprints by name, after Off")
    check(Contrail.listed.count == 51 && Contrail.listed[0] == .off && ordered(Contrail.listed.dropFirst().map(\.title)), "lists: contrails by name, after Off")
    check(ordered(DotLook.shapes.map(\.title)) && ordered(DotLook.icons.map(\.title)) && DotLook.shapes.count + DotLook.icons.count == DotLook.allCases.count, "lists: dot shapes and icons by name")
    func blank(_ s: Stamp?) -> Bool { guard let s, let d = Stamps.image(s).dataProvider?.data as Data? else { return true }; return !d.contains { $0 > 100 } }
    let empty = Footprints.listed.dropFirst().filter { blank($0.stamp) }.map(\.title) + Contrail.listed.dropFirst().filter { blank($0.stamp) }.map(\.title); check(empty.isEmpty, "lists: every trail has a picture \(empty)")
    let plain = Gear.all.map(\.id).filter { Skin.all[$0]?.count != 5 || Set(Skin.all[$0]!.map(\.name)).count != 5 }; check(plain.isEmpty, "lists: five skins for every item \(plain)")
}

/// Every footprint and contrail picture: --render-stamps <file>
func renderStamps(_ out: String) {
    let all = Footprints.listed.compactMap(\.stamp) + Contrail.listed.compactMap(\.stamp), cell = 80, across = 20, rows = (all.count + across - 1) / across
    let c = CGContext(data: nil, width: cell * across, height: cell * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
    for (k, s) in all.enumerated() { c.draw(Stamps.image(s), in: CGRect(x: k % across * cell + 8, y: (rows - 1 - k / across) * cell + 8, width: 64, height: 64)) }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// Every 3D thing the activities use, from two sides and at each stage: --render-stage <file>
func renderStage(_ out: String) {
    let things: [(String, [Int])] = [("piano", [0]), ("stool", [0]), ("drums", [0]), ("djbooth", [0]), ("easel", [1, 4]), ("telescope", [0]), ("blanket", [0]), ("basket", [0]), ("table", [0]), ("tea", [0]), ("cake", [0, 5]), ("pizza", [0, 3]), ("book", [0]), ("lamp", [0]), ("books", [0]), ("arcade", [0]), ("tv", [0]), ("popcorn", [0]), ("desk", [0]), ("sand", [3]), ("dirt", [3]), ("chest", [0, 1]), ("sandcastle", [1, 3]), ("lounger", [0]), ("parasol", [0]), ("swing", [0]), ("seat", [0]), ("rocker", [0]), ("goal", [0]), ("soccer", [0]), ("hoopstand", [0]), ("basketball", [0]), ("bowling", [0]), ("pin", [0]), ("barbell", [0]), ("paperplane", [0]), ("track", [0]), ("toytrain", [0]), ("wagon", [0]), ("toyrocket", [0]), ("pad", [0]), ("well", [0]), ("apple", [0]), ("appletree", [0]), ("honey", [0]), ("bee", [0]), ("pumpkin", [0, 2]), ("xmastree", [0, 4]), ("crystalball", [0]), ("mystictable", [0]), ("jackbox", [0, 1]), ("target", [0]), ("arrow", [0]), ("boomerang", [0]), ("gem", [0])]
    let jobs = things.flatMap { t in t.1.flatMap { f in [0, 15].map { (t.0, f, $0) } } }, cell = 200, across = 14, rows = (jobs.count + across - 1) / across
    let c = CGContext(data: nil, width: cell * across, height: cell * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height)); c.interpolationQuality = .high
    for (k, j) in jobs.enumerated() { if let m = Stage.picture(j.0, j.1, j.2) { c.draw(m.image, in: CGRect(x: k % across * cell, y: (rows - 1 - k / across) * cell, width: cell, height: cell)) } }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// One of those things from eight sides, large: --render-piece <thing> <file>
func renderPiece(_ id: String, _ out: String) {
    let cell = 560, c = CGContext(data: nil, width: cell * 4, height: cell * 2, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
    let bits = id.components(separatedBy: ":")
    for k in 0..<8 { if let m = Stage.picture(bits[0], bits.count > 1 ? Int(bits[1])! : 0, k * 3) { c.draw(m.image, in: CGRect(x: k % 4 * cell, y: (1 - k / 4) * cell, width: cell, height: cell)) } }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// Activities, a row of ten moments each: --render-idles <resources> <file> <activity,activity… or item:activity> [character]
func renderIdles(_ resources: String, _ out: String, _ ids: [String], _ who: String) {
    Library.bundled = URL(fileURLWithPath: resources); let named = who.components(separatedBy: ":"); guard let pack = Library.character(named[0]) else { print("FAIL no such character"); exit(1) }
    let w = 300, h = 250, across = 10, c = CGContext(data: nil, width: w * across, height: h * ids.count, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
    let screen = CGRect(x: 0, y: 0, width: 1400, height: 800), p = CGPoint(x: 700, y: 400), renderer = Renderer(scale: 1)
    for (row, id) in ids.enumerated() {
        let bits = id.split(separator: ":").map(String.init), k = Pastime(rawValue: bits.last!)!, scene = Scene(pack: pack); scene.sleepAfter = 60; scene.coat = Int(named.last!) ?? 0
        if let item = bits.count > 1 ? bits[0] : k.gear.first { scene.accessories = [item].compactMap { Library.accessory($0) } }
        func run(_ t: Double) { for _ in 0..<Int(t * 60) { scene.step(1 / 60, SceneInput(pointer: p, screen: screen)) } }
        run(2); scene.begin(k, screen); let spot = scene.play!.spot, mid = CGPoint(x: (spot.x + scene.root.x) / 2, y: spot.y)
        for n in 0..<across {
            run(n == 0 ? 0.6 : 1.05); scene.paint(scale: 1, offline: true); renderer.draw(scene, origin: CGPoint(x: mid.x - Double(w) / 2, y: mid.y - 70)); CATransaction.flush()
            c.saveGState(); c.translateBy(x: CGFloat(n * w), y: CGFloat((ids.count - 1 - row) * h)); c.clip(to: CGRect(x: 0, y: 0, width: w, height: h)); renderer.root.render(in: c); c.restoreGState()
        }
    }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// How long the GPU takes over a frame of each character, in its size on a sharp screen: --time <animal[:coat]>…
func timeDrawing(_ names: [String]) {
    let sizes = names.compactMap { Int($0) }, names = names.filter { Int($0) == nil }      // numbers among the names are the sizes to try
    for size in sizes.isEmpty ? [240, 480, 960] : sizes { print("\(size) pixels"); for name in names {
        let caped = name.hasSuffix("+cape"), bits = name.replacingOccurrences(of: "+cape", with: "").components(separatedBy: ":"), a = Animal.find(bits[0]), r = GooseRig(a == nil ? Species(rawValue: bits[0])! : .animal, a), c = GooseCanvas(); r.coat = Int(bits.last!) ?? 0; if caped { r.worn = ["cape"] }; var all: [Double] = []
        for i in 0..<90 { r.step(1 / 60, action: .walk, time: Float(i) / 60, progress: 0, heading: Float(i) * 0.07, speed: 2, dot: [1, 0]); _ = GoosePainter.shared?.draw(r, pixels: size, on: c); all.append(GoosePainter.shared?.lastGPU ?? 0) }
        all.sort(); print("\(name): \(String(format: "%.1f, at worst %.1f", all[45] * 1000, all[88] * 1000)) ms")
    } }
}

/// Runs a character at full size as the app does, 60 times a second, and tells how long the dot had to wait and how often there was a new picture: --smooth <animal[:coat]>…
func smoothness(_ names: [String]) -> [(name: String, wait: Double, pictures: Double, detail: Double)] {
    names.compactMap { name in
        let bits = name.components(separatedBy: ":"); guard let pack = Library.character(bits[0]) else { return nil }
        let scene = Scene(pack: pack); scene.coat = Int(bits.last!) ?? 0; scene.sizeScale = 2.5; scene.sleepAfter = 60
        var waits: [Double] = [], seen = 0, last: AnyObject?
        for n in 0..<150 {
            let from = CACurrentMediaTime(), a = Double(n) / 60 * 2.4
            scene.step(1 / 60, SceneInput(pointer: CGPoint(x: 1200 + 700 * cos(a), y: 800 + 400 * sin(a)), screen: CGRect(x: 0, y: 0, width: 2400, height: 1600)))
            scene.paintLive(scale: 2); let took = CACurrentMediaTime() - from
            RunLoop.main.run(until: Date() + max(0.001, 1 / 60 - took))
            let now = scene.sprite().contents as AnyObject?; if n >= 50 { waits.append(took); if now !== last { seen += 1 } }; last = now
        }
        waits.sort(); return (name, waits[95], Double(seen) / 100 * 60, scene.detail)
    }
}

/// Keeping out of the way, keeping a distance, and pouncing, for one character. Gives what went wrong, and some numbers.
func manners(_ pack: CharacterPack, coat: Int = 0, size: Double = 1, places: [Perch] = Perch.spots, wearing: [String] = []) -> (wrong: [String], said: String) {
    let screen = CGRect(x: 0, y: 0, width: 1400, height: 800), safe = CGRect(x: 0, y: 70, width: 1400, height: 705), dt = 1.0 / 60; var wrong: [String] = [], slowest = 0.0, hits = 0.0, high = 0.0, miss = 0.0
    func fresh() -> Scene { let s = Scene(pack: pack); s.coat = coat; s.sizeScale = size; s.sleepAfter = 14; s.accessories = wearing.compactMap { Library.accessory($0) }; return s }
    func away(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(a.x - b.x, (a.y - b.y) / GooseRig.ground) }
    for (n, place) in places.enumerated() {
        let s = fresh(); s.perch = place; s.perchAfter = 3; s.pastimes = n % 2 == 0 || !wearing.isEmpty ? [] : [.dance]; var p = CGPoint(x: 700 + Double(n * 37 % 200) - 100, y: 380)
        func go(_ t: Double, _ i: (inout SceneInput) -> Void = { _ in }, each: (Scene) -> Void = { _ in }) { for _ in 0..<Int(t / dt) { var q = SceneInput(pointer: p, screen: screen, safe: safe); i(&q); s.step(dt, q); each(s) } }
        go(2); p.x += 6; go(2.8); let before = s.away; var took = 0.0; go(4.2, each: { if $0.isMoving || !$0.away { took += dt } }); slowest = max(slowest, took)
        let at = s.root, body = s.body, x = place.at.x == 0 ? at.x < 2 * body : place.at.x == 1 ? at.x > 1400 - 2 * body : abs(at.x - 700) < 20, y = place.at.y == 0 ? at.y < 70 + body : place.at.y == 1 ? at.y > 775 - 2 * body : abs(at.y - 400) < body
        if before || !s.away || !x || !y || at.x < 0.5 * body || at.x > 1400 - 0.5 * body || at.y < 70 || at.y > 775 - 1.2 * body { wrong.append("\(place) at \(Int(at.x)),\(Int(at.y))") }
        var strayed = 0.0; go(0.1, { $0.leftClicked = true; $0.leftDown = true; $0.scrolled = true }, each: { strayed = max(strayed, away($0.root, at)) }); go(0.5, each: { strayed = max(strayed, away($0.root, at)) }); if strayed > 4 { wrong.append("\(place): a click moved it \(Int(strayed))") }
        go(25); if s.action != .sleep || away(s.root, at) > 1.2 * body { wrong.append("\(place): \(s.action), not asleep there, \(Int(away(s.root, at))) off") }
        for _ in 0..<20 { p.x += 4; go(dt) }; go(4 - 1.1); if s.away || away(s.root, p) > 3.2 * body { wrong.append("\(place): didn't come back, \(Int(away(s.root, p))) away") }
    }
    for (n, far) in [80.0, 200, 380].enumerated() {
        let s = fresh(); s.distance = far; var p = CGPoint(x: 500, y: 330 + Double(n) * 60); func go(_ t: Double, click: Bool = false, _ each: (Scene) -> Void = { _ in }) { for i in 0..<Int(t / dt) { s.step(dt, SceneInput(pointer: p, screen: screen, safe: safe, leftClicked: click && i == 0)); each(s) } }
        go(0.5); for _ in 0..<60 { p.x += 6; go(dt) }; go(2.5); let rest = away(s.root, p); if rest < far + 0.5 * s.body { wrong.append("\(Int(far)) pt: stops \(Int(rest)) away") }
        var t = 0.0, hit = -1.0, jumped = false, leg: Float = 0; let fours = pack.animal?.four == true && !s.hopper && pack.animal?.swims != true, stood = fours ? s.rig.legLength : 9; let leaps = wearing.isEmpty && rest > far * 0.99
        go(0.8, click: true) { t += dt; if fours { leg = max(leg, $0.rig.legLength) }; if $0.pounce != nil { jumped = true; high = max(high, $0.hop) } else if hit < 0, $0.action == .peck, $0.time > 0.05 { hit = t; let o = $0.root, b = $0.beakNow(); miss = max(miss, hypot(o.x + b.dx - p.x, o.y + b.dy - p.y) / $0.body) } }
        hits = max(hits, hit); if hit < 0 || hit > 0.62 || leaps && far > 1.6 * s.body && !jumped { wrong.append("\(Int(far)) pt: hit after \(hit), jumped \(jumped)") }
        if leg > stood * 1.45 { wrong.append("\(Int(far)) pt: a leg stretches \(leg / stood) times") }
        do {      // clicked, and the mouse moves off at once, still held down for a moment: one jump without a stop, onto the spot that was clicked, where it stays until it is done
            let s = fresh(); s.distance = far; p = CGPoint(x: 500, y: 330 + Double(n) * 60); func go(_ t: Double, _ each: (Int) -> Void = { _ in }) { for i in 0..<Int(t / dt) { s.step(dt, SceneInput(pointer: p, screen: screen, safe: safe)); each(i) } }
            go(0.5); for _ in 0..<60 { p.x += 6; go(dt) }; go(2.5); let spot = p, began = away(s.root, spot); var last = s.root, halts = 0, flew = false, landed: CGPoint?, slid = 0.0, off = 9.0, up = 0.0, n = 0
            for i in 0..<60 {
                if i > 0 { p.x += 9; p.y += 3 }; s.step(dt, SceneInput(pointer: p, screen: screen, safe: safe, leftDown: i < 6, leftClicked: i == 0)); let step = away(s.root, last); last = s.root; up = max(up, s.hop)
                if s.pounce != nil { if s.pounce!.flying { flew = true; n += 1 }; if n > 1, step < 0.2 { halts += 1 } } else if s.action == .peck { if landed == nil { landed = s.root; let b = s.beakNow(); off = away(CGPoint(x: s.root.x + b.dx, y: s.root.y + b.dy), spot) / s.body }; slid = max(slid, away(s.root, landed!) / s.body) } else if i > 3 { break }
            }
            if began > 1.9 * s.body + 10, wearing.isEmpty, !flew || halts > 0 { wrong.append("\(Int(far)) pt, mouse moving on: jumped \(flew), stopped \(halts) times on the way") }
            if wearing.isEmpty, landed == nil || slid > (flew ? 0.15 : 0.4) || off > 0.6 { wrong.append("\(Int(far)) pt, mouse moving on: landed \(off) from where you clicked and then moved \(slid)") }
            p = spot
        }
        go(3.5); if away(s.root, p) < 0.8 * rest { wrong.append("\(Int(far)) pt: stayed \(Int(away(s.root, p))) away after the click") }
    }
    if miss > 0.5 { wrong.append("lands \(miss) off the dot") }
    return (wrong, String(format: "there within %.1f s, pounces land within %.2f s, %.2f high, %.2f off the dot", slowest, hits, high, miss))
}
/// Letting one character roam for a minute and a half, then nap, then come back. Gives what went wrong, and some numbers.
func roaming(_ pack: CharacterPack, coat: Int = 0, size: Double = 1, wearing: [String] = []) -> (wrong: [String], said: String) {
    var wrong: [String] = [], said: [String] = []; let screen = CGRect(x: 0, y: 0, width: 1400, height: 800), safe = CGRect(x: 0, y: 70, width: 1400, height: 705), dt = 1.0 / 60
    for how in [Perch.roam, .edges] {
        let s = Scene(pack: pack); s.coat = coat; s.sizeScale = size; s.accessories = wearing.compactMap { Library.accessory($0) }; s.perch = how; s.perchAfter = 3; s.sleepAfter = 90; s.pastimes = [.dance]
        var p = CGPoint(x: 700, y: 400), went = 0.0, slow = 0.0, fast = 0.0, still = 0.0, plays = 0, was = false, out = 0, off = 0, there = false, astray = false, box = CGRect.null, stuck = 0.0, longest = 0.0, b = s.body, strolls: [Double] = [], stroll = 0.0, between = 0.0, ways = Set<Int>()
        for n in 0..<Int(88 / dt) {
            let old = s.root; s.step(dt, SceneInput(pointer: p, screen: screen, safe: safe)); b = s.body; guard Double(n) * dt > 3.1 else { continue }
            let d = hypot(s.root.x - old.x, (s.root.y - old.y) / GooseRig.ground), v = d / dt; if s.isPlaying, !was { plays += 1; strolls.append(stroll); stroll = 0 } else if s.isMoving, !s.isPlaying { stroll += dt }; if d > 0.1, !s.isPlaying { ways.insert(Int(floor(atan2(s.root.y - old.y, s.root.x - old.x) / (.pi / 2)))) }; was = s.isPlaying
            if d > 60 { wrong.append("\(how) leaps \(Int(d)) at once") }
            if s.isPlaying { stuck = 0; astray = true; there = false; continue }; went += d; if v < 5 { still += dt; stuck += dt; longest = max(longest, stuck) } else { stuck = 0; if v < 250 { slow += dt } else { fast += dt }; if !s.jumps, wearing.isEmpty, v > 1.1 * b, v < 250 { between += dt } }
            box = box.union(CGRect(origin: s.root, size: CGSize(width: 0.1, height: 0.1)))
            if s.root.x < 0.6 * b || s.root.x > 1400 - 0.6 * b || s.root.y < 72 || s.root.y > 775 - 1.3 * b { if !astray { out += 1 } } else { astray = false }
            let edge = min(s.root.x - 1.15 * b, 1400 - 1.15 * b - s.root.x, s.root.y - 70 - 0.62 * b, 775 - 1.65 * b - s.root.y); if edge < 0.4 * b { there = true } else if there, how == .edges, edge > 1.2 * b { off += 1 }
        }
        said.append(String(format: "%@ %.0f body lengths, walking %.0f s, running %.0f, still %.0f, %d activities", how.rawValue, went / b, slow, fast, still, plays))
        if went < 12 * b || slow < (s.jumps ? 0.3 : 1.5) || fast < 0.5 || still < 6 || plays < 2 || longest > 13 { wrong.append("\(how) doesn't mix it up (still for \(Int(longest)) s)") }
        if between > 2 + 0.4 * fast { wrong.append("\(how) neither walks slowly nor sprints for \(between) s") }
        if strolls.enumerated().contains(where: { $1 < 3 || $1 > ($0 == 0 && how == .edges ? 12 : 8) }) { wrong.append("\(how) wanders for \(strolls.map { ($0 * 10).rounded() / 10 }) s between things to do") }; if ways.count < 2 { wrong.append("\(how) only goes \(ways.count) ways") }
        if box.width < 350 || box.height < 90 { wrong.append("\(how) keeps to \(Int(box.width)) by \(Int(box.height))") }; if out > 0 { wrong.append("\(how) off the screen \(out) times") }; if off > 0 { wrong.append("\(how) leaves the edge \(off) times") }
        for _ in 0..<Int(32 / dt) { s.step(dt, SceneInput(pointer: p, screen: screen, safe: safe)) }; if s.action != .sleep { wrong.append("\(how) \(s.action) at nap time") }
        for _ in 0..<20 { p.x += 4; s.step(dt, SceneInput(pointer: p, screen: screen, safe: safe)) }; for _ in 0..<Int(2.8 / dt) { s.step(dt, SceneInput(pointer: p, screen: screen, safe: safe)) }
        if s.away || hypot(s.root.x - p.x, s.root.y - p.y) > 3.2 * b { wrong.append("\(how) doesn't come back") }
    }
    return (wrong, said.joined(separator: "; "))
}
/// Where it heads first, and which way round, each time you leave the mouse alone: how many different ways out of a dozen.
func starts(_ pack: CharacterPack, coat: Int = 0) -> Int {
    var all = Set<Int>(); for _ in 0..<12 { let s = Scene(pack: pack); s.coat = coat; s.perch = .edges; s.perchAfter = 1; s.sleepAfter = 90; let q = SceneInput(pointer: CGPoint(x: 700, y: 400), screen: CGRect(x: 0, y: 0, width: 1400, height: 800)); for _ in 0..<240 { s.step(1 / 60, q) }; let r = s.root; all.insert(Int(r.x / 280) * 10 + Int(r.y / 200)) }; return all.count
}
/// Roaming the edges for three minutes: how much of the width it uses, how far into the middle it strays (in body lengths), and the way it went.
func banding(_ pack: CharacterPack, coat: Int = 0, size: Double, edge: Double, screen: CGRect) -> (used: Double, strayed: Double, sides: Int, path: [CGPoint], middle: CGRect?) {
    let s = Scene(pack: pack); s.coat = coat; s.sizeScale = size; s.perch = .edges; s.perchAfter = 1; s.edge = edge; s.sleepAfter = 600; s.pastimes = []
    let q = SceneInput(pointer: CGPoint(x: screen.midX, y: screen.midY), screen: screen), m = s.middle(screen), b = s.body, deep = s.band(screen) - 2.3 * b
    var path: [CGPoint] = [], least = Double.infinity, most = 0.0, strayed = 0.0, sides = Set<Int>(), there = false
    for _ in 0..<(180 * 60) {
        s.step(1 / 60, q); guard s.away else { continue }
        let p = s.root, into = [p.x - screen.minX - 1.15 * b, screen.maxX - 1.15 * b - p.x, p.y - screen.minY - 0.62 * b, screen.maxY - 1.65 * b - p.y], n = into.indices.min { into[$0] < into[$1] }!
        if into[n] <= deep + 1 { there = true }; guard there else { continue }
        path.append(p); sides.insert(n); least = min(least, into[n]); most = max(most, into[n]); strayed = max(strayed, (into[n] - deep) / b)
    }
    return (deep > 0 ? (most - least) / deep : 0, strayed, sides.count, path, m)
}
/// On the real screen for five seconds: the edges are shaded while their width changes, and at no other time.
func checkShade() {
    let app = NSApplication.shared; app.setActivationPolicy(.accessory); let s = Scene(pack: Library.character(Animal.all[0].id)!); s.sizeScale = 0.5; let e = Engine(scene: s); e.start(hidingPointer: false)
    func now(_ what: String, _ want: Bool, _ t: Double = 0.5) { RunLoop.main.run(until: Date() + t); print(e.isShading == want ? "ok   " : "FAIL ", "shading: \(what) (\(e.ticks) updates)") }
    now("none to begin with", false); s.perch = .edges; now("shows when the edges are picked", true); now("and goes", false, 1.7); s.edge = 0.3; now("shows while the width changes", true); now("and goes", false, 1.7); s.perch = .roam; s.edge = 0.2; now("none for anything else", false); e.stop()
}
/// A picture of the ways it goes round the edges, for a few widths: --band <file.png> <character:coat>
func renderBand(_ out: String, _ name: String) {
    let bits = name.components(separatedBy: ":"), c = CGContext(data: nil, width: 1720, height: 1500, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(gray: 0.93, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 1720, height: 1500))
    for (n, (edge, size)) in [(0.05, 0.5), (0.15, 0.5), (0.25, 0.5), (0.35, 1), (0.15, 2.5), (0.5, 1)].enumerated() {
        let screen = CGRect(x: 0, y: 0, width: 3440, height: 1440), r = banding(Library.character(bits[0])!, coat: Int(bits.last!) ?? 0, size: size, edge: edge, screen: screen)
        c.saveGState(); c.translateBy(x: Double(n % 2) * 860 + 15, y: Double(2 - n / 2) * 500 + 60); c.scaleBy(x: 0.24, y: 0.24); c.setFillColor(CGColor(gray: 1, alpha: 1)); c.fill(screen)
        c.setFillColor(CGColor(srgbRed: 0, green: 0.48, blue: 1, alpha: 0.25)); c.addPath(Overlay.ring(screen, r.middle)); c.fillPath(using: .evenOdd)
        c.setStrokeColor(CGColor(srgbRed: 0.8, green: 0.2, blue: 0.1, alpha: 0.9)); c.setLineWidth(8); if r.path.count > 1 { c.addLines(between: r.path); c.strokePath() }; c.restoreGState()
        c.textPosition = CGPoint(x: Double(n % 2) * 860 + 15, y: Double(2 - n / 2) * 500 + 20); CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: String(format: "edge %.0f%%, size %.0f%%: uses %.0f%% of the width, strays %.2f", edge * 100, size * 100, r.used * 100, r.strayed), attributes: [.font: NSFont.systemFont(ofSize: 24)])), c)
    }
    try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
}
/// Eating a snack: how much longer its neck gets than when it stands, how many times its head goes down, and how far its mouth ends up from the food, in body lengths.
func eating(_ pack: CharacterPack, coat: Int = 0) -> (stretch: Double, tuck: Double, slide: Double, dips: Int, off: Double) {
    let s = Scene(pack: pack); s.coat = coat; s.pastimes = []; s.sleepAfter = 90; let screen = CGRect(x: 0, y: 0, width: 1400, height: 800), q = SceneInput(pointer: CGPoint(x: 700, y: 400), screen: screen)
    for _ in 0..<200 { s.step(1 / 60, q) }; let rest = s.rig.neckLength, tall = Double(s.rig.noseUp); s.begin(.snack, screen); var most = rest, least = rest, slide = 0.0, dips = 0, down = false, off = 9.0
    while s.isPlaying { s.step(1 / 60, q); guard let y = s.play, y.stage >= 2 else { continue }; most = max(most, s.rig.neckLength); let h = Double(s.rig.noseUp)
        if !down, h < 0.34 + (tall - 0.34) * 0.35 { down = true; dips += 1 } else if down, h > 0.34 + (tall - 0.34) * 0.65 { down = false }
        if y.stage == 2, s.time > 0.6, let f = s.focus { least = min(least, s.rig.neckLength); let g = s.sprite().origin; slide = max(slide, hypot(g.x - s.root.x, g.y - s.root.y) / s.body); let b = s.beakNow(); off = min(off, hypot(s.root.x + b.dx - f.x, s.root.y + b.dy - f.y) / s.body) } }
    return (Double(most / rest), s.rig.necked ? Double(least / rest) : 1, slide, dips, off)
}
/// Close-ups of eating, step by step and from several sides: --eat <file.png> <character:coat>
func renderEat(_ out: String, _ name: String) {
    let args = CommandLine.arguments, kind = args.firstIndex(of: "--doing").flatMap { Pastime(rawValue: args[$0 + 1]) } ?? .snack, gap = kind == .snack ? 9 : 32, from = kind == .snack ? 2 : 3
    let bits = name.components(separatedBy: ":"), w = 340, h = 300, cols = 9, sides = CommandLine.arguments.contains("--side") ? [0.0] : [0.0, 0.8, -0.8, 1.57, -1.57, 2.4], screen = CGRect(x: 0, y: 0, width: 2000, height: 1400), renderer = Renderer(scale: 2)
    let c = CGContext(data: nil, width: w * cols, height: h * sides.count, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
    for (row, way) in sides.enumerated() {
        let s = Scene(pack: Library.character(bits[0])!); s.coat = Int(bits.last!) ?? 0; s.sizeScale = 1.7; s.pastimes = []; s.sleepAfter = 90
        let q = SceneInput(pointer: CGPoint(x: 1000 + cos(way + .pi) * 100, y: 700 + sin(way + .pi) * 60), screen: screen); for _ in 0..<200 { s.step(1 / 60, q) }
        s.begin(kind, screen, toward: way); var n = 0, k = 0
        while s.isPlaying, k < cols { s.step(1 / 60, q); guard let y = s.play, y.stage >= from || y.stage == from - 1 && y.s > 0.25 else { continue }; n += 1; guard n % gap == 0 else { continue }
            s.paint(scale: 2, offline: true); let o = CGPoint(x: s.root.x + cos(way) * 25 - Double(w) / 2, y: s.root.y + 35 - Double(h) / 2)
            renderer.draw(s, origin: o); CATransaction.flush(); c.saveGState(); c.translateBy(x: Double(k * w), y: Double((sides.count - 1 - row) * h)); c.clip(to: CGRect(x: 0, y: 0, width: w, height: h)); renderer.root.render(in: c); c.restoreGState(); k += 1 }
    }
    try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
}
/// Pictures of a pounce, one after another, and of it in all its places: --manners <folder> <character:coat>...
func renderManners(_ out: String, _ names: [String]) {
    let w = 420, h = 250; try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
    for name in names { let bits = name.components(separatedBy: ":"); guard let pack = Library.character(bits[0]) else { continue }
        func picture(_ file: String, _ cols: Int, _ rows: Int, _ w: Int, _ h: Int, _ k: Double, _ draw: (CGContext, Renderer, (Scene, CGPoint, Int) -> Void) -> Void) {
            let c = CGContext(data: nil, width: w * cols, height: h * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!, renderer = Renderer(scale: 2)
            c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height))
            draw(c, renderer) { s, origin, n in
                s.paint(scale: 2, offline: true); renderer.draw(s, origin: origin); CATransaction.flush(); c.saveGState(); c.translateBy(x: Double(n % cols * w), y: Double((rows - 1 - n / cols) * h)); c.clip(to: CGRect(x: 0, y: 0, width: w - 2, height: h - 2)); c.scaleBy(x: k, y: k); renderer.root.render(in: c); c.restoreGState() }
            try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/" + file + "-" + name.replacingOccurrences(of: ":", with: "") + ".png"))
        }
        let coat = Int(bits.last!) ?? 0, screen = CGRect(x: 0, y: 0, width: 1400, height: 800)
        picture("pounce", 5, 5, w, h, 1) { _, _, show in
            let s = Scene(pack: pack); s.coat = coat; s.distance = 160; var p = CGPoint(x: 500, y: 400), n = 0; func go(_ k: Int, click: Bool = false) { for i in 0..<k { s.step(1 / 60, SceneInput(pointer: p, screen: screen, leftClicked: click && i == 0)) } }
            go(30); for _ in 0..<40 { p.x += 6; go(1) }; go(120); let o = CGPoint(x: p.x - 340, y: p.y - 80); show(s, o, 0); n = 1
            go(1, click: true); for _ in 0..<14 { go(2); show(s, o, n); n += 1 }; for _ in 0..<10 { go(12); show(s, o, n); n += 1 }
        }
        picture("places", 3, 3, 700, 400, 0.5) { _, _, show in for (n, place) in [Perch.topLeft, .top, .topRight, .left, .off, .right, .bottomLeft, .bottom, .bottomRight].enumerated() {
            let s = Scene(pack: pack); s.coat = coat; s.perch = place; s.perchAfter = 1; s.sleepAfter = 60; for _ in 0..<270 { s.step(1 / 60, SceneInput(pointer: CGPoint(x: 700, y: 400), screen: screen, safe: CGRect(x: 0, y: 70, width: 1400, height: 705))) }; show(s, .zero, n) } }
    }
}

/// A clip of it going to a corner while you type, coming back, and pouncing from a distance: --manners-clip <file.gif> <character:coat>
func mannersClip(_ out: String, _ name: String) {
    let bits = name.components(separatedBy: ":"), s = Scene(pack: Library.character(bits[0])!), renderer = Renderer(scale: 2), screen = CGRect(x: 0, y: 0, width: 1200, height: 700); s.coat = Int(bits.last!) ?? 0; s.sizeScale = 1.6; s.sleepAfter = 60
    let gif = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, "com.compuserve.gif" as CFString, 2000, nil)!; CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    var p = CGPoint(x: 330, y: 400), n = 0, typed = 0, words = ""; let text = "Dear diary, she is not in the way any more."
    func go(_ t: Double, to e: CGPoint? = nil, click: Bool = false, typing: Bool = false) { let a = p, k = Int(t * 60)
        for i in 1...k {
            if let e { let q = Double(i) / Double(k), m = q * q * (3 - 2 * q); p = CGPoint(x: a.x + (e.x - a.x) * m, y: a.y + (e.y - a.y) * m) }
            if typing, i % 7 == 0, typed < text.count { typed += 1; words = String(text.prefix(typed)) }
            s.step(1 / 60, SceneInput(pointer: p, screen: screen, leftClicked: click && i == 1)); n += 1; if n % 3 != 0 || n < 90 { continue }
            let c = CGContext(data: nil, width: 720, height: 420, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; c.scaleBy(x: 0.6, y: 0.6)
            c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(screen); c.setFillColor(CGColor(gray: 1, alpha: 0.92)); c.fill(CGRect(x: 200, y: 250, width: 700, height: 300))
            c.textPosition = CGPoint(x: 230, y: 480); CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: words + "|", attributes: [.font: NSFont.systemFont(ofSize: 28), .foregroundColor: NSColor.black])), c)
            s.paint(scale: 2, offline: true); renderer.draw(s, origin: .zero); CATransaction.flush(); renderer.root.render(in: c)
            CGImageDestinationAddImage(gif, c.makeImage()!, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.05]] as CFDictionary)
        } }
    s.perch = .bottomRight; s.perchAfter = 2; go(1.5); go(0.8, to: CGPoint(x: 420, y: 470)); go(0.8, click: true); go(6.5, typing: true)
    go(0.9, to: CGPoint(x: 560, y: 360)); go(1.4); s.perch = .off; s.distance = 230; go(0.9, to: CGPoint(x: 900, y: 300)); go(0.9); go(2.6, click: true); go(0.7, to: CGPoint(x: 620, y: 420)); go(1.0); go(2.6, click: true); CGImageDestinationFinalize(gif)
}

/// What the app costs with the mouse left alone, on the real screen: --cost <seconds in> <seconds to measure> <names>. The pointer stays.
func cost(_ skip: Double, _ long: Double, _ names: [String]) {
    func used() -> Double { var u = rusage(); getrusage(RUSAGE_SELF, &u); return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6 }
    for name in names {
        let bits = name.components(separatedBy: ":"); guard let pack = Library.character(bits[0]) else { continue }
        let scene = Scene(pack: pack); scene.coat = Int(bits[1]) ?? 0; scene.sizeScale = 2.5; scene.sleepAfter = bits.last == "sleep" ? 3 : 9999
        let e = Engine(scene: scene); e.start(hidingPointer: false); RunLoop.main.run(until: Date() + skip)
        let a = used(), n = e.ticks, t = CACurrentMediaTime(); RunLoop.main.run(until: Date() + long); let took = CACurrentMediaTime() - t
        print(String(format: "%@: %.2f%% of a core, %.1f updates a second, %.0f s since the mouse was used", name, (used() - a) / took * 100, Double(e.ticks - n) / took, e.pace.still)); fflush(stdout)
        e.leave("off"); let b = used(), m = e.ticks; RunLoop.main.run(until: Date() + 3)
        print(String(format: "%@, screen off: %.2f%%, %d updates", name, (used() - b) / 3 * 100, e.ticks - m)); fflush(stdout); e.stop()
    }
}

/// Every dot shape or icon, large and as big as it is on the screen: --render-dots <file> shapes|icons
func renderDots(_ out: String, _ icons: Bool) {
    let all = icons ? DotLook.icons : DotLook.shapes, w = 170, h = 190, c = CGContext(data: nil, width: w * 10, height: h * 5, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height)); c.interpolationQuality = .high
    for (n, l) in all.enumerated() {
        let x = Double(n % 10 * w), y = Double((4 - n / 10) * h), small = 12 * l.scale * (icons ? 2 : 256 / 190 * 2); c.draw(l.picture(0xFFFFFF), in: CGRect(x: x + 4, y: y + 62, width: 124, height: 124)); c.draw(l.picture(0xFFFFFF), in: CGRect(x: x + 142 - small / 2, y: y + 60 - small / 2, width: small, height: small))
        c.textPosition = CGPoint(x: x + 10, y: y + 14); CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: l.title, attributes: [.font: NSFont.systemFont(ofSize: 17), .foregroundColor: NSColor.white])), c)
    }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// Meepso alone on a clear background, for the app icon: --render-icon <file>
func renderIcon(_ out: String) {
    let r = GooseRig(.animal, Animal.all[0]); for _ in 0..<90 { r.step(1 / 60, action: .idle, time: 0, progress: 0, heading: 1.05, speed: 0, dot: [1, 0]) }
    guard let d = GoosePainter.shared?.draw(r, pixels: 1600, on: GooseCanvas()), let i = GoosePainter.image(d) else { print("FAIL"); exit(1) }
    try? NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// A character in many poses, as one picture: --render-poses <character> <file> [item,item… or turn or sleep or chick or gaze or hop or spin]
/// Row by row: eight directions, then each action, then (if items are given) each item.
func renderPoses(_ name: String, _ out: String, _ items: [String]) {
    let who = name.components(separatedBy: ":")[0], coat = Int(name.components(separatedBy: ":").last!) ?? 0      // cat:5 is the cat in its sixth coat
    let beast = Animal.find(who); guard let kind = beast != nil ? .animal : Species(rawValue: who) else { print("FAIL no such character"); exit(1) }
    var jobs: [(Action, Double, Float, [String])] = []   // action, seconds in, heading, items
    if items.isEmpty {
        for n in 0..<8 { jobs.append((.idle, 1.5, Float(n) * .pi / 4, [])) }
        for (a, t) in [(Action.look, 1.2), (.walk, 1.1), (.walk, 1.35), (.run, 1), (.fly, 1), (.peck, 0.08), (.bite, 0.6), (.honk, 0.35), (.dizzy, 1), (.sleep, 3), (.wake, 0.3), (.swim, 1.2), (.eat, 0.75), (.sit, 2), (.hop, 1), (.dance, 1.1)] { jobs.append((a, t, 0.35, [])) }
        for (a, t) in [(Action.look, 1.2), (.sleep, 3), (.peck, 0.08), (.walk, 1.1)] { jobs.append((a, t, .pi - 0.2, [])); jobs.append((a, t, -1.2, [])) }
    } else if items == ["sleep"] { for n in 0..<8 { jobs.append((.sleep, 4, Float(n) * .pi / 4, [])) }; for n in 0..<4 { jobs.append((.sleep, 0.2 + Double(n) * 0.35, 0.3, [])) }
    } else if items == ["gallop"] { for w in [Float(0.0), 0.6] { for n in 0..<12 { jobs.append((.run, 1.5 + Double(n) / 12 / 2.64, w, ["gallop"])) } }   // one whole bound, moment by moment
    } else if items == ["flow"] { for (a, t) in [(Action.idle, 2.0), (.walk, 2), (.run, 2), (.fly, 2)] { for n in 0..<6 { jobs.append((a, t + Double(n) * 0.13, [0.2, 0.2, 2.7, 2.7, -1.3, -0.6][n], ["cape", "flow"])) } }      // the cape, standing and at every speed
    } else if items == ["flowbig"] { for (a, w) in [(Action.idle, Float(-0.6)), (.walk, 2.6), (.run, 0.3), (.run, -1.3), (.fly, 2.7), (.sleep, 0.3)] { jobs.append((a, 2.4, w, ["cape", "flow"])) }
    } else if items == ["level"] { for w in [Float(1.57), 0, -1.57, 1.57, 1.0, 0.45] { jobs.append((.look, 0.01, w, ["level"])) }   // front, side, back and top, as on a drawing of a character, then from the front corner
    } else if items == ["neck"] { for (a, h) in [(Action.walk, Float(0)), (.run, 0), (.run, 1), (.idle, 0)] { for n in 0..<9 { jobs.append((a, 0.5 + Double(n % 3) * 0.12, [0.0, 0.8, 1.57, 2.4, 3.14, -2.4, -1.57, -0.8, 0.4][n], ["neck", h > 0 ? "fast" : "", n % 2 == 0 ? "left" : "right"])) } }   // turning his head hard while moving
    } else if items == ["halt"] { for w in [Float(0.2), 2.2] { for n in 0..<12 { jobs.append((.walk, 0.5 + 0.045 * Double(n), w, ["halt"])) } }   // walks, and stops after half a second
    } else if items == ["down"] { for w in [Float(0.3), 2.0, -1.2] { for n in 0..<12 { jobs.append((.sleep, 0.08 + Double(n) * 0.12 + (n > 9 ? 1.5 : 0), w, ["down"])) } }   // lying down, moment by moment
    } else if items == ["sit"] { for w in [Float(0.0), 0.7, 1.57, 2.6, -1.57, -0.7] { jobs.append((.sit, 3, w, ["close"])) }   // sitting down, big
    } else if items == ["chick"] { for a in GooseRig.Antic.allCases { for f in [0.2, 0.45, 0.7] { jobs.append((.idle, f * Double(a.lasts), 0.35, ["chick", a.rawValue])) } }   // everything the chick does
    } else if items == ["gaze"] { for n in 0..<12 { let a = Float(n) * .pi / 6; jobs.append((.peck, 0.1, a, [])); jobs.append((.idle, 0.4, a, ["gaze"])) }   // looking at the dot on a click, and at something overhead
    } else if items == ["close"] { for w in [Float(2.0), 1.57, 0.7, 0.0, -1.57, 2.6] { jobs.append((.idle, 1.5, w, ["close"])) }   // big, to look at the details
    } else if items == ["hit"] { for w in [Float(0.35), -0.6, 2.6] { for h in ["stamp", "punch"] { for t in [0.02, 0.05, 0.09, 0.2, 0.3, 0.42] { jobs.append((.peck, t, w, ["hit", h])) } } }   // both of Banana Cat's strikes, moment by moment
    } else if items == ["hop"] { for n in 0..<18 { jobs.append((.walk, 0, n < 18 ? 0.25 : 0, ["hop", String(n)])) }   // one whole jump, stage by stage
    } else if items == ["spin"] { for n in 0..<24 { jobs.append((.idle, Double(n) * 0.045, 0.3, ["spin"])) }   // stands, then turns right round on the spot
    } else if items == ["swim"] { for n in 0..<12 { jobs.append((.walk, 1.5 + Double(n) * 0.0667, 0, ["swim"])) }; for n in 0..<6 { jobs.append((.fly, 1.5 + Double(n) * 0.0667, -1.57, ["swim"])) }; for n in 0..<6 { jobs.append((.idle, 1.5 + Double(n) * 0.25, 0.4, ["swim"])) }   // one beat of the tail
    } else if items == ["turn"] { for n in 0..<24 { jobs.append((.walk, Double(n) * 0.07, 0, ["turn"])) }   // walks, then turns right round
    } else { for i in items { let g = Gear.find(i)!; for a in items.count > 5 ? [g.place == .back ? -0.5 : 0.45] : [0.45, 1.3, 2.6, -2.6, -1.3, -0.5] as [Float] { jobs.append((g.place == .hand && items.count > 5 ? .shoot : .idle, 1.5, a, [i])) } } }
    let big = items == ["close"] || items == ["neck"] || items == ["down"] || items == ["level"] || items == ["sit"] || items == ["flowbig"], cell = big ? 700 : 300, across = big ? 3 : 6, rows = (jobs.count + across - 1) / across
    let c = CGContext(data: nil, width: cell * across, height: cell * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height)); c.interpolationQuality = .high
    for (k, j) in jobs.enumerated() {
        let r = GooseRig(kind, beast); r.coat = coat; r.worn = j.3.first == "chick" || j.3.first == "gaze" || j.3.first == "hop" || j.3.first == "spin" || j.3.first == "hit" || big && j.3.last != "flow" ? [] : Set(j.3).subtracting(["halt", "turn", "swim", "gallop", "flow"]); let speed: Float = j.0 == .run ? 6 : j.0 == .walk ? 2 : j.0 == .fly ? 12 : 0
        for _ in 0..<60 { r.step(1 / 60, action: .idle, time: 0, progress: 0, heading: j.2, speed: 0, dot: [1, 0]) }
        if j.3.first == "gaze" { r.watching = [1.2 * cos(j.2), 1.9] }
        if j.3.first == "hit" { r.strike = j.3[1] == "stamp" ? .stamp : .punch }
        if j.3.first == "chick" { r.perform(GooseRig.Antic(rawValue: j.3[1])!) }
        if j.3.first == "hop" {
            let l = Scene.Leap(1.6, unit: 1, hurry: 0.3), all = l.takes.reduce(0, +), stop = (Double(Int(j.3[1])!) + 0.5) / 18 * all; var at = 0.0
            while at < stop { at += 1 / 240; var t = at, s = 0; while s < 3, t >= l.takes[s] { t -= l.takes[s]; s += 1 }
                r.jump = .init(stage: s, k: Float(min(1, t / l.takes[s])), height: Float(l.height), slid: s == 0 ? 0 : 0.30 * Float(s == 1 ? pow(t / l.takes[1], 2) : 1), power: Float(l.power)); r.step(1 / 240, action: .walk, time: 0, progress: 0, heading: j.2, speed: 0, dot: [1, 0.3]) }
        }
        let fine = j.3 == ["gallop"] ? 240.0 : 60, n = Int(j.1 * fine); for i in 0..<n { let t = Double(i) / fine; let halted = j.3.first == "halt" && t >= 0.5; r.step(Float(1 / fine), action: halted ? .idle : j.0, time: Float(t), progress: Float(t / j.0.duration), heading: j.3.first == "neck" ? j.2 + (j.3[2] == "left" ? 1 : -1) * 6 * Float(max(0, t - j.1 + 0.3)) : j.3 == ["turn"] && t > 0.35 ? 2.6 : j.3 == ["spin"] ? j.2 + 3 : j.2, speed: halted ? 0 : speed, dot: j.3.first == "hit" ? [cos(j.2) * Float(r.stance.best + 0.03), sin(j.2) * Float(r.stance.best + 0.03)] : [cos(j.2) * 0.95, sin(j.2) * 0.95]) }
        GooseRig.seenFrom = items == ["level"] ? k == 3 ? 1.57 : k > 3 ? 0.25 : 0.02 : GooseRig.tilt; defer { GooseRig.seenFrom = GooseRig.tilt }
        guard let s = GoosePainter.shared?.draw(r, pixels: big ? 1400 : 600, on: GooseCanvas()), let im = GoosePainter.image(s) else { print("FAIL"); exit(1) }
        c.draw(im, in: CGRect(x: k % across * cell, y: (rows - 1 - k / across) * cell, width: cell, height: cell))
    }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// Every animal from a few sides and in every coat, one row each: --render-zoo <file> [id,id…]
func renderZoo(_ out: String, _ ids: [String]) {
    let all = Animal.all.filter { ids.isEmpty ? !$0.fights : ids.contains($0.id) }, cell = 190, across = 12
    let c = CGContext(data: nil, width: cell * across, height: cell * all.count, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: 0.42, green: 0.62, blue: 0.56, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: c.width, height: c.height)); c.interpolationQuality = .high
    for (row, a) in all.enumerated() { for n in 0..<across {
        let r = GooseRig(.animal, a); r.coat = n < 8 ? 0 : n - 7
        let (act, t, way): (Action, Float, Float) = [(.idle, 1.5, 1.1), (.idle, 1.5, 0), (.idle, 1.5, -1.3), (.walk, 1.2, 0.5), (.fly, 1.1, 0.3), (.peck, 0.08, 0.4), (.honk, 0.35, 0.9), (.sleep, 3, 0.6), (.idle, 1.5, 0.8), (.idle, 1.5, 0.8), (.idle, 1.5, 0.8), (.idle, 1.5, 0.8)][n]
        for _ in 0..<90 { r.step(1 / 60, action: .idle, time: 0, progress: 0, heading: way, speed: 0, dot: [1, 0]) }
        var k: Float = 0; while k < t { k += 1 / 60; r.step(1 / 60, action: act, time: k, progress: k / Float(act.duration), heading: way, speed: act == .fly ? 5 : act == .walk ? 1.5 : 0, dot: [0.75, 0.3]) }
        guard let s = GoosePainter.shared?.draw(r, pixels: 480, on: GooseCanvas()), let im = GoosePainter.image(s)?.cropping(to: CGRect(x: 55, y: 60, width: 370, height: 370)) else { continue }
        c.draw(im, in: CGRect(x: n * cell, y: (all.count - 1 - row) * cell, width: cell, height: cell))
    } }
    try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
}

/// How much Meepso's skin is pulled out of shape round her neck, whatever she does with her head: standing, walking, running, turning hard, clicking, sitting and lying down.
func neckWarp(_ coat: Int = 0) -> (most: Float, flipped: Int, said: String) {
    guard let queue = MTLCreateSystemDefaultDevice()?.makeCommandQueue(), let m = Model.named("meepso", queue) else { return (99, 99, "no model") }; var most: Float = 0, worst = 0, said = ""
    for (a, speed) in [(Action.idle, Float(0)), (.idle, -1), (.walk, 1.5), (.run, 2), (.run, 5), (.peck, 0), (.sit, 0), (.sleep, 0), (.look, 0)] { for turn in [Float(-6), 0, 6] {
        let g = GooseRig(.animal, Animal.find("meepso")!); g.coat = coat; var here: Float = 0, bad = 0, where_ = SIMD3<Float>()
        for _ in 0..<60 { g.step(1 / 60, action: .idle, time: 0, progress: 0, heading: 0.4, speed: 0, dot: [1, 0]) }
        for i in 0..<60 { let t = Float(i) / 60; if speed < 0 { g.waited = 9 }; g.step(1 / 60, action: speed < 0 && t > 0.4 ? .look : a, time: t, progress: a == .peck ? min(1, t / 0.45) : t, heading: 0.4 + turn * max(0, t - 0.3) * (speed < 0 ? 0 : 1), speed: max(0, speed), dot: [0.74, 0.3]); if i % 3 != 0 { continue }
            let w = m.warp(g.uniforms(pixels: 100), flex: g.flexed); if w.most > here { here = w.most; where_ = w.at }; bad = max(bad, w.flipped) }
        most = max(most, here); worst = max(worst, bad); said += "\n  \(a) \(speed) turning \(turn): \(here) at \(where_), \(bad) inside out"
    } }
    return (most, worst, said)
}

/// Follows the dot in several directions, straight and round a bend, and says what its feet do once it has stopped:
/// how often one is lifted again (at most, for any foot), and how far one slides along the ground.
func stopping(_ id: String, _ coat: Int = 0) -> (lifts: Int, slid: Float, said: String) {
    let s = Scene(pack: Library.character(id)!); s.coat = coat; var most = 0, far: Float = 0, said = ""
    for (speed, bend) in [(150.0, 0.0), (400, 0), (400, 2.5), (900, 0), (900, 2.5)] { for n in 0..<4 {
        var at = CGPoint(x: 3000, y: 2000), way = Double(n) * .pi / 2 + 0.4
        func go(_ v: Double) { way += bend * (v > 0 ? 1 : 0) / 60; at.x += cos(way) * v / 60; at.y += sin(way) * v * 0.7 / 60; s.step(1 / 60, SceneInput(pointer: at, screen: CGRect(x: 0, y: 0, width: 6000, height: 4000))) }
        for _ in 0..<150 { go(0) }; for _ in 0..<70 { go(speed) }
        func feet() -> [SIMD3<Float>] { let r = SIMD3<Float>(Float(s.root.x / s.body), Float(-s.root.y / s.body / s.flatten), 0); return s.rig.treads.map { $0 + r } }
        var was = feet(), root = s.root, stopped = false, up = [Bool](repeating: false, count: 4), lifts = [Int](repeating: 0, count: 4), slid = [Float](repeating: 0, count: 4)
        for _ in 0..<110 {
            go(0); let now = feet(), moved = hypot(s.root.x - root.x, s.root.y - root.y) / s.body * 60; root = s.root
            if !stopped, moved < 0.12 { stopped = true; up = now.map { $0.z > 0.012 } } else if stopped { for i in 0..<4 {
                if now[i].z > 0.012 { if !up[i] { lifts[i] += 1 }; up[i] = true } else { if !up[i] { slid[i] += simd_length(SIMD2(now[i].x - was[i].x, now[i].y - was[i].y)) }; up[i] = false }
            } }
            was = now
        }
        most = max(most, lifts.max()!); far = max(far, slid.max()!); said += " \(Int(speed))\(bend > 0 ? "b" : "")/\(n):\(lifts.reduce(0, +)),\(Int(slid.max()! * 1000))"
    } }
    return (most, far, said)
}

/// Wears a cape standing, running, turning and standing again, and says whether the cloth did what cloth does.
/// `level`: it lies flat in the air as it is, so its cape is out behind it even when it waits.
func capeFlow(_ g: GooseRig, level: Bool = false) -> (ok: Bool, said: String) {
    g.worn = ["cape"]; var bend: Float = 0, low: Float = 9, sound = true
    func go(_ a: Action, _ secs: Double, _ speed: Float, _ way: Float, _ each: (SIMD3<Float>) -> Void) {
        for i in 0..<Int(secs * 60) { g.step(1 / 60, action: a, time: Float(i) / 60, progress: 0, heading: way, speed: speed, dot: [2, 0]); let h = g.hem; sound = sound && h.x.isFinite && h.y.isFinite && h.z.isFinite; bend = max(bend, g.capeBend); low = min(low, g.hemHigh); each(h) }
    }
    var still = SIMD3<Float>(), run = SIMD3<Float>(), most: Float = -9, least: Float = 9, swing: Float = 0, n: Float = 0, end = SIMD3<Float>()
    go(.idle, 3.5, 0, 0) { _ in }; var top: Float = -9, bottom: Float = 9; go(.idle, 1.5, 0, 0) { still += $0 / 90; top = max(top, $0.y); bottom = min(bottom, $0.y) }
    go(.run, 1, 5, 0) { _ in }; go(.run, 1, 5, 0) { run += $0; n += 1; most = max(most, $0.y); least = min(least, $0.y) }; run /= n
    go(.run, 0.6, 5, 1.6) { swing = max(swing, abs($0.z - run.z)) }
    go(.idle, 3.5, 0, 1.6) { _ in }; go(.idle, 1.5, 0, 1.6) { end += $0 / 90 }
    let ok = sound && run.x < -0.2 && (run.y > still.y + 0.03 || run.x < still.x - 0.03 || level && still.x < -0.5) && most - least > 0.02 && swing > 0.03 && abs(end.y - still.y) < 0.12 && top - bottom < 0.25 && bend < 1.6 && low > 0
    return (ok, "hem \(still.y) up (within \(top - bottom)) and \(-still.x) behind standing, \(run.y) and \(-run.x) running, ripples \(most - least), swings \(swing), back to \(end.y), sharpest bend \(bend), lowest \(low)")
}
/// Fetch, frame by frame, from bending down for the ball until it is on its way back: the most the mouth or the ball leaves its path for a single picture, and how far the ball is from the mouth, in body lengths.
func grabbing(_ k: CharacterPack, coat: Int = 0, fps: Double = 60, dotAt far: Double = 600) -> (flash: Double, loose: Double, grabs: Int) {
    let s = Scene(pack: k), wide = CGRect(x: 0, y: 0, width: 1600, height: 900); s.pastimes = []; s.sleepAfter = 60; s.rig.coat = coat
    let q = SceneInput(pointer: CGPoint(x: 800 + far, y: 450), screen: wide); for _ in 0..<Int(fps * 5) { s.step(1 / fps, q) }
    s.begin(.fetch, wide); var mouths = [CGPoint](), balls = [CGPoint](), flash = 0.0, loose = 0.0, grabs = 0, n = 0, was = 0
    func stray(_ l: [CGPoint]) -> Double { guard l.count > 2 else { return 0 }; let a = l[l.count - 3], b = l[l.count - 2], c = l[l.count - 1]; return hypot(b.x - (a.x + c.x) / 2, b.y - (a.y + c.y) / 2) / s.body }
    while s.isPlaying, n < Int(fps * 40) {
        s.step(1 / fps, q); n += 1; guard let y = s.play else { break }; let m = s.beakNow(), mouth = CGPoint(x: s.root.x + m.dx, y: s.root.y + m.dy), ball = CGPoint(x: y.pos.x, y: y.pos.y + y.z + 0.17 * s.body)
        if y.stage == 2, was == 1 { grabs += 1 }; was = y.stage
        guard y.stage == 2 || y.stage == 3 && y.s < 0.3 else { mouths = []; balls = []; continue }
        mouths.append(mouth); flash = max(flash, stray(mouths))
        if y.stage == 3 || y.s > 0.3 { balls.append(ball); flash = max(flash, stray(balls)) }
        if y.stage == 3 { loose = max(loose, abs(ball.x - mouth.x) / s.body) }
    }
    return (flash, loose, grabs)
}
