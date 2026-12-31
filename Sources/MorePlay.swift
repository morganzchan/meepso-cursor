import AppKit

/// More things to do: the second half of the everyday pastimes, and what each prop brings with it.
extension Scene {
    private var u: Double { tall / 104 }
    private var toYou: Double { -.pi / 2 }
    private func arc(_ k: Double, _ h: Double) -> Double { let x = max(0, min(1, k)); return 4 * h * x * (1 - x) }
    private func smooth(_ x: Double) -> Double { let k = max(0, min(1, x)); return k * k * (3 - 2 * k) }
    /// Slides from one spot to another during a jump.
    private func leap(_ from: CGPoint, _ to: CGPoint, _ k: Double, _ h: Double) {
        let e = smooth(k); root = CGPoint(x: from.x + (to.x - from.x) * e, y: from.y + (to.y - from.y) * e); hop = arc(k, h); velocity = .zero; go(.hop)
    }
    private func puff(_ stamp: Stamp, _ at: CGPoint, _ size: Double, _ vel: CGVector, _ life: Double, gravity: Double = 0, grow: Double = 0, spin: Double = 0, under: Bool = false) {
        add(Particle(stamp: stamp, pos: at, vel: vel, gravity: gravity, angle: spin == 0 ? 0 : .random(in: 0...6), under: under, spin: spin, size: CGSize(width: size * u, height: size * u), grow: grow, life: life))
    }
    func confetti(_ at: CGPoint, _ n: Int, _ power: Double) {
        for _ in 0..<n { let a = Double.random(in: 0...(2 * .pi)), v = Double.random(in: 0.3...1) * power * body; puff(Stamp.party.randomElement()!, at, .random(in: 5...9), CGVector(dx: cos(a) * v, dy: sin(a) * v + 1.2 * body), .random(in: 0.8...1.3), gravity: 4 * body, spin: .random(in: -9...9)) }
    }
    /// The last beat of most pastimes: turn to you, a heart or two, and fade the props.
    private func finish(_ p: inout Play, _ n: Int, after: Double = 0.2, lasts: Double = 1.7) -> Bool {
        if action != .honk { go(.idle) }; velocity = .zero; heading = toYou + 0.5 * p.turn
        if p.s > after, p.count < 99 { p.count = 99; hearts(n) }
        p.shown = max(0, min(1, (lasts - p.s) / 0.35)); return p.s > lasts
    }

    // MARK: everyday

    func campfire(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: face(p.spot); if p.s > 0.9 { p.next() }
        case 1: if drive(p.spot, dt, speed: 260, stop: 1.12 * body) || p.s > 3 { go(.sit); p.next() }
        case 2:
            rig.carrying = p.s < 7.7; face(p.spot); if p.timer <= 0 { p.timer = 0.16; puff(.flame, CGPoint(x: p.spot.x + .random(in: -8...8) * u, y: p.spot.y + 34 * u), .random(in: 3...6), CGVector(dx: .random(in: -9...9), dy: 42), 0.9) }
            if p.s > 4, p.count == 0 { p.count = 1; hearts(1) }
            if p.s > 8 { p.next() }
        default: return finish(&p, 2)
        }
        return false
    }

    func trampoline(_ p: inout Play, _ dt: Double) -> Bool {
        let top = 0.24, beat = 0.86
        switch p.stage {
        case 0: face(p.spot); if p.s > 0.8 { p.next() }
        case 1: if drive(p.spot, dt, speed: 260, stop: 1.05 * body) || p.s > 3 { p.from = root; p.next() }
        case 2: leap(p.from, p.spot, p.s / 0.42, 0.45); hop = max(hop, top * smooth(p.s / 0.42)); if p.s > 0.42 { p.next() }
        case 3:
            // Higher each time, with a turn in the air on the later ones
            let n = Int(p.s / beat), k = (p.s / beat).truncatingRemainder(dividingBy: 1); go(.hop); root = p.spot; velocity = .zero
            hop = top + arc(k, min(0.50, 0.26 + 0.07 * Double(n))); heading = toYou + 0.5 * p.turn + (n % 2 == 1 && n > 1 ? smooth(k) * 2 * .pi * p.turn : 0)
            if n > p.count { p.count = n; for a in [0.6, 2.5, 4.0, 5.4] { puff(.star, CGPoint(x: p.spot.x, y: p.spot.y + 0.2 * body), 8, CGVector(dx: cos(a) * 70, dy: sin(a) * 40), 0.35) } }
            p.spin = k < 0.14 ? 1 - k / 0.14 : k > 0.9 ? (k - 0.9) / 0.1 : 0
            if p.s > beat * 7 { p.spin = 0; p.next() }
        case 4: face(p.from); leap(p.spot, p.from, p.s / 0.45, 0.45); hop = max(hop, top * (1 - smooth(p.s / 0.3))); if p.s > 0.45 { hop = 0; p.next() }
        default: return finish(&p, 2)
        }
        return false
    }

    func present(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: fall(&p, dt, bounce: 0.35); face(p.spot); if p.s > 0.9 { p.next() }
        case 1: if drive(p.spot, dt, speed: 300, stop: 1.02 * body) || p.s > 3 { restart(.peck); p.next() }
        case 2:
            // Two pecks, then it bursts open
            focus = CGPoint(x: p.spot.x - cos(heading) * 0.28 * body, y: p.spot.y - sin(heading) * 0.28 * body * flatten + 0.32 * body); p.spin = 0.12 * sin(p.s * 40) * exp(-p.s * 7)
            if p.s > 0.75 { p.count += 1; p.s = 0; if p.count < 3 { restart(.peck) } else { focus = nil; p.spin = 0; go(.idle); p.next()
                let at = CGPoint(x: p.spot.x, y: p.spot.y + 0.5 * body); confetti(at, 34, 3.4); p.bits.append(.init(art: .lid, pos: p.spot, z: 0.4 * body, vel: CGVector(dx: p.turn * 1.5 * body, dy: 0), vz: 5.5 * body, spin: -7 * p.turn, size: 0.72, loose: true, hit: true))
                p.bits.append(.init(art: [.bunny, .cake, .balloon(0), .balloon(2)].randomElement()!, pos: p.spot, z: 0.1 * body, size: 0.72)); restart(.wake) } }
        case 3:
            if let n = p.bits.indices.last { p.bits[n].z = body * (0.1 + 0.62 * smooth(p.s / 0.5) + 0.05 * sin(p.s * 4)) }
            if p.s > 0.7 { go(.idle); face(p.spot) }; if p.s > 2.6 { p.next() }
        default: return finish(&p, 3)
        }
        return false
    }

    func ducklings(_ p: inout Play, _ dt: Double) -> Bool {
        // Mother goose: three little ones in a line behind her
        let r = 1.2 * body
        switch p.stage {
        case 0:
            let e = onGround(p.spot, root); p.spin = atan2(e.dy, e.dx); p.vz = max(0.4 * body, hypot(e.dx, e.dy)); if p.s > 0.4 { p.next() }
        case 1:
            let w = 0.95 * min(1, p.s / 0.6) * min(1, max(0.05, (8 - p.s) / 0.6)), old = root; p.spin += w * p.turn * dt; p.vz += (r - p.vz) * (1 - exp(-dt * 1.5))
            root = CGPoint(x: p.spot.x + cos(p.spin) * p.vz, y: p.spot.y + sin(p.spin) * p.vz * flatten); velocity = CGVector(dx: (root.x - old.x) / max(dt, 0.001), dy: (root.y - old.y) / flatten / max(dt, 0.001))
            heading = p.spin + p.turn * .pi / 2; facing = cos(heading) > 0 ? 1 : -1; go(.walk); if p.s > 8 { p.next() }
        default:
            if p.s < dt * 1.5 { restart(.honk); emitHonk() }
            return finish(&p, 3, after: 0.5, lasts: 2)
        }
        return false
    }

    func puddles(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: face(p.bits[0].pos); if p.s > 0.7 { p.next() }
        case 1: if drive(p.bits[min(2, p.count)].pos, dt, speed: 300, stop: 0.62 * body) || p.s > 3 { p.from = root; p.next() }
        case 2:
            let to = p.bits[min(2, p.count)].pos; leap(p.from, to, p.s / 0.46, 0.55)
            if p.s > 0.46 { hop = 0; splash(to, 16, 1.2); ripple(to, 0.8); ripple(to, 1.2); p.count += 1; p.next() }
        case 3: go(.idle); heading = toYou + 0.6 * p.turn; if p.s > 0.45 { p.stage = p.count < 3 ? 0 : 3; p.next() }
        default:
            if p.timer <= 0, p.s < 0.5 { p.timer = 0.05; splash(CGPoint(x: root.x, y: root.y + tall * 0.4), 2, 0.8) }
            return finish(&p, 2, after: 0.7)
        }
        return false
    }

    func snowman(_ p: inout Play, _ dt: Double) -> Bool {
        if p.timer <= 0, p.stage < 6 { p.timer = 0.05; let x = root.x * 0.5 + p.spot.x * 0.5 + .random(in: -2.6...2.6) * body; puff(.snowflake, CGPoint(x: x, y: p.spot.y + .random(in: 1.6...3.4) * body), .random(in: 5...10), CGVector(dx: .random(in: -14...14), dy: -48 * max(0.6, u)), 1.7, spin: .random(in: -2...2)) }
        switch p.stage {
        case 0: face(p.spot); if p.s > 1.2 { p.next() }
        case 1: if drive(p.spot, dt, speed: 260, stop: 1.15 * body) || p.s > 3 { p.next() }
        case 2, 3, 4:
            // Base, middle, head: each drops on and gets a pat
            let n = p.stage - 2, rest = [0, 0.52, 0.93][n] * body
            if p.count == n { p.count = n + 1; p.vz = 0; p.bits.append(.init(art: n == 2 ? .snowhead : .snowball, pos: p.spot, z: rest + 2.2 * body, size: [0.80, 0.60, 0.72][n])) }
            if p.bits[n].z > rest { p.vz -= 16 * body * dt; p.bits[n].z = max(rest, p.bits[n].z + p.vz * dt); if p.bits[n].z == rest { restart(.peck); for _ in 0..<9 { puff(.cloud, CGPoint(x: p.spot.x, y: p.spot.y + rest + 0.2 * body), .random(in: 8...13), CGVector(dx: .random(in: -80...80), dy: .random(in: -10...50)), 0.4, grow: 0.5) } } }
            focus = CGPoint(x: p.spot.x - cos(heading) * 0.35 * body, y: p.spot.y - sin(heading) * 0.35 * body * flatten + 0.30 * body); if p.s > 1.05 { focus = nil; go(.idle); p.next() }
        case 5: focus = nil; if p.s < dt * 1.5 { restart(.dance) }; heading = toYou + 0.6 * sin(p.s * 3) * p.turn; if p.s > 2.5 { p.next() }
        default: return finish(&p, 3)
        }
        return false
    }

    func kite(_ p: inout Play, _ dt: Double, _ i: SceneInput) -> Bool {
        // Up on the wind while the goose runs back and forth with the string
        let up = p.stage == 0 ? smooth(p.s / 1.4) : p.stage < 5 ? 1 : 1 - 0.5 * smooth(p.s / 1.5)
        var to = CGPoint(x: root.x - velocity.dx * 0.28 + sin(p.t * 0.9) * 0.5 * body, y: root.y + (0.8 + 2.1 * up) * body + sin(p.t * 1.7) * 0.18 * body); to.y = min(to.y, i.screen.maxY - 0.35 * body)
        let k = 1 - exp(-dt * 3); p.pos.x += (to.x - p.pos.x) * k; p.pos.y += (to.y - p.pos.y) * k; p.spin += (max(-0.5, min(0.5, (to.x - p.pos.x) / body * 0.9)) - p.spin) * k
        rig.carrying = p.stage < 5 || p.s < 1.5; p.from = palm      // the string is in its hand
        switch p.stage {
        case 0: heading = toYou + 0.6 * p.turn; if p.s > 1.4 { p.next() }
        case 1, 2, 3, 4:
            let side = p.stage % 2 == 1 ? p.turn : -p.turn, area = i.screen.shrunk(body * 0.6, body * 0.6), x = p.home.x + side * 1.5 * body
            if drive(CGPoint(x: max(area.minX, min(x, area.maxX)), y: p.home.y), dt, speed: 330, stop: 0) || p.s > 3 { p.next() }
        default: return finish(&p, 2, after: 0.4, lasts: 1.9)
        }
        return false
    }

    func garden(_ p: inout Play, _ dt: Double) -> Bool {
        for n in p.bits.indices where p.bits[n].spin > 0 {   // grown a little more, with a wobble at the end
            p.bits[n].spin += dt; let k = min(1, (p.bits[n].spin - 0.2) / 0.55) - 1, g = max(0, 1 + 2.6 * k * k * k + 1.6 * k * k); p.bits[n].size = 0.02 + 0.68 * g; p.bits[n].angle = 0.07 * sin(p.t * 2 + Double(n) * 1.8)
        }
        let n = min(3, p.count), spot = p.bits[n].pos
        switch p.stage {
        case 0: face(spot); if p.s > (p.count == 0 ? 0.6 : 0.1) { p.next() }
        case 1: if drive(spot, dt, speed: 270, stop: 0.80 * body) || p.s > 3 { restart(.peck); p.next() }
        case 2:
            focus = spot
            if p.s > 0.12, p.bits[n].spin == 0 { p.bits[n].spin = 0.001; for _ in 0..<5 { puff(.crumb, spot, .random(in: 3...6), CGVector(dx: .random(in: -60...60), dy: .random(in: 40...110)), 0.45, gravity: 8 * body) } }
            if p.s > 0.5 { focus = nil; p.count += 1; p.stage = p.count < 4 ? -1 : 2; p.next() }
        default:
            if p.s < dt * 1.5 { restart(.dance) }
            if p.s < 1.6 { heading = toYou + 0.4 * sin(p.s * 4); return false }
            p.shown = max(0, min(1, (3.3 - p.s) / 0.35)); go(.idle); if p.count < 99 { p.count = 99; hearts(3) }; return p.s > 3.3
        }
        return false
    }

    func fireworks(_ p: inout Play, _ dt: Double, _ i: SceneInput) -> Bool {
        switch p.stage {
        case 0: go(.sit); heading = toYou + 0.4 * p.turn; if p.s > 0.6 { p.next(); p.s = 9 }
        case 1:
            if p.s > 0.95 {   // light the next one
                if p.count == 9 { p.next(); return false }
                p.s = 0; p.count += 1; p.vz = 0; p.from = CGPoint(x: p.home.x + .random(in: -1.9...1.9) * body, y: p.home.y + 0.1 * body)
                p.pos = CGPoint(x: p.from.x + .random(in: -0.4...0.4) * body, y: min(i.screen.maxY - 0.6 * body, p.home.y + .random(in: 2.1...3.1) * body))
            }
            let k = p.s / 0.5
            if k < 1 { let e = 1 - (1 - k) * (1 - k); if p.timer <= 0 { p.timer = 0.025; puff(.flame, CGPoint(x: p.from.x + (p.pos.x - p.from.x) * e, y: p.from.y + (p.pos.y - p.from.y) * e), 9, CGVector(dx: 0, dy: -20), 0.3, grow: -0.6) } }
            else if p.vz == 0 {
                p.vz = 1; let stamp: Stamp = [.confetti, .confettiBlue, .confettiPink, .confettiGreen, .star, .heart][p.count % 6]
                puff(.flash, p.pos, 44, .zero, 0.14, grow: 0.5)
                for ring in 0..<2 { for n in 0..<14 { let a = Double(n) / 14 * 2 * .pi + Double(ring) * 0.28, v = (ring == 0 ? 2.3 : 1.25) * body; puff(ring == 0 ? stamp : .sparkle, p.pos, ring == 0 ? 13 : 14, CGVector(dx: cos(a) * v, dy: sin(a) * v), 0.95, gravity: 1.2 * body, grow: -0.5) } }
            }
        default:
            if p.s < dt * 1.5 { restart(.honk); emitHonk() }
            return finish(&p, 2, after: 0.7)
        }
        return false
    }

    func bath(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: fall(&p, dt, bounce: 0.2); face(p.spot); if p.s > 0.9 { p.next() }
        case 1: if drive(p.spot, dt, speed: 260, stop: 1.25 * body) || p.s > 3 { p.from = root; p.next() }
        case 2: leap(p.from, p.spot, p.s / 0.5, 0.62); hop = max(hop, 0.24 * smooth(p.s / 0.5)); if p.s > 0.5 { splash(p.spot, 16, 1.1); p.next() }
        case 3:
            root = p.spot; velocity = .zero; let flap = p.s.truncatingRemainder(dividingBy: 2.6) > 1.7; hop = 0.24 + 0.02 * sin(p.s * 3) + (flap ? 0.03 * sin(p.s * 26) : 0); go(flap ? .hop : .sit); heading = toYou + 0.75 * sin(p.s * 0.8) * p.turn
            if p.timer <= 0 { p.timer = 0.20; puff(.bubble, CGPoint(x: p.spot.x + .random(in: -0.6...0.6) * body, y: p.spot.y + 0.62 * body), .random(in: 6...14), CGVector(dx: .random(in: -12...12), dy: .random(in: 20...44)), 1.5, grow: 0.3); if flap { splash(CGPoint(x: p.spot.x, y: p.spot.y + 0.5 * body), 2, 0.8) } }
            if p.s > 7.6 { p.next() }
        case 4: face(p.from); leap(p.spot, p.from, p.s / 0.5, 0.62); hop = max(hop, 0.24 * (1 - smooth(p.s / 0.35))); if p.s > 0.5 { hop = 0; restart(.wake); p.next() }
        default:
            if p.timer <= 0, p.s < 0.5 { p.timer = 0.05; splash(CGPoint(x: root.x, y: root.y + tall * 0.4), 2, 0.9) }
            if p.s < 0.6 { return false }
            return finish(&p, 2, after: 0.8, lasts: 2)
        }
        return false
    }

    // MARK: with a prop

    /// One rocket, three cans and rather a lot of smoke.
    func blast(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: face(p.spot); if p.s > 1.1 { p.next(); go(.shoot) }
        case 1: face(p.spot); if p.s > 0.7 { p.from = tip; restart(.shoot); sound(.launch, 0.9); for _ in 0..<5 { puff(.cloud, CGPoint(x: root.x - cos(heading) * 0.5 * body, y: root.y + 0.7 * body - sin(heading) * 0.5 * body * flatten), .random(in: 14...22), CGVector(dx: -cos(heading) * 70, dy: -sin(heading) * 45), 0.6, grow: 1) }; p.count = 1; p.next() }
        case 2:
            let k = pow(p.s / 0.5, 1.7), to = CGPoint(x: p.spot.x, y: p.spot.y + 0.25 * body); p.pos = CGPoint(x: p.from.x + (to.x - p.from.x) * k, y: p.from.y + (to.y - p.from.y) * k); p.spin = atan2(to.y - p.from.y, to.x - p.from.x)
            if p.timer <= 0 { p.timer = 0.02; puff(.flame, p.pos, 12, .zero, 0.25, grow: -0.6); puff(.cloud, p.pos, 9, .zero, 0.5, grow: 0.8) }
            if k >= 1 {
                p.count = 2; sound(.boom); puff(.flash, to, 70, .zero, 0.16, grow: 0.5)
                for n in 0..<14 { let a = Double(n) / 14 * 2 * .pi; puff(n % 2 == 0 ? .flame : .cloud, to, .random(in: 24...38), CGVector(dx: cos(a) * 110, dy: sin(a) * 80 + 30), 0.6, grow: 0.7) }
                for n in p.bits.indices { p.bits[n].hit = true; p.bits[n].z = 0.01; p.bits[n].vz = .random(in: 7...10) * body; p.bits[n].vel = CGVector(dx: (Double(n) - 1) * 2.8 * body, dy: .random(in: 0...2) * body); p.bits[n].spin = 13 * (n == 0 ? 1 : -1) }
                p.next()
            }
        default: if p.s < 0.9 { return false }; return finish(&p, 2, after: 1, lasts: 2.3)
        }
        return false
    }

    /// Waters a sunflower until it's taller than the goose.
    func squirt(_ p: inout Play, _ dt: Double) -> Bool {
        let to = CGPoint(x: p.spot.x, y: p.spot.y + 0.35 * body)
        switch p.stage {
        case 0: fall(&p, dt, bounce: 0.3); face(p.spot); if p.s > 1 { p.next(); go(.shoot) }
        case 1:
            face(p.spot); go(.shoot)
            if p.timer <= 0 { p.timer = 0.03; let a = tip, t = 0.42, g = 7 * body; puff(.drop, a, .random(in: 6...10), CGVector(dx: (to.x - a.x) / t, dy: (to.y - a.y) / t + g * t / 2), t, gravity: g); if Int(p.s * 30) % 4 == 0 { splash(p.spot, 1, 0.5) } }
            p.vel.dx = min(1, p.s / 3.6); if p.s > 3.8 { go(.idle); p.next() }
        default: p.vel.dx = 1; return finish(&p, 3, after: 0.4, lasts: 2.4)
        }
        return false
    }

    /// Three flicks of the wand, three things out of nowhere.
    func magic(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: face(p.spot); if p.s > 0.6 { p.next(); restart(.slash) }
        case 1:
            face(p.spot); if p.timer <= 0 { p.timer = 0.04; puff(.sparkle, tip, .random(in: 7...12), CGVector(dx: .random(in: -25...25), dy: -25), 0.6, grow: -0.4) }
            if p.s > 0.24, p.bits.count <= p.count {
                p.bits = p.bits.map { var b = $0; b.alpha = 0; return b }; p.bits.append(.init(art: [.bunny, .cake, .bloom(1)][p.count], pos: p.spot, size: 0.86))
                for n in 0..<8 { let a = Double(n) / 8 * 2 * .pi; puff(.cloud, CGPoint(x: p.spot.x, y: p.spot.y + 0.35 * body), 24, CGVector(dx: cos(a) * 70, dy: sin(a) * 50), 0.5, grow: 0.7); puff(.star, CGPoint(x: p.spot.x, y: p.spot.y + 0.4 * body), 9, CGVector(dx: cos(a + 0.4) * 110, dy: sin(a + 0.4) * 90 + 20), 0.7) }
            }
            if let n = p.bits.indices.last { p.bits[n].z = arc((p.s - 0.24) / 0.45, 0.4) * body }
            if p.s > 0.7 { go(.idle) }; if p.s > 1.7 { p.count += 1; if p.count < 3 { p.s = 0; restart(.slash) } else { p.next() } }
        default: return finish(&p, 3)
        }
        return false
    }

    func fishing(_ p: inout Play, _ dt: Double) -> Bool {
        let float = CGPoint(x: p.spot.x - cos(heading) * 0.15 * body, y: p.spot.y)
        switch p.stage {
        case 0: face(p.spot); if p.s > 0.8 { p.next() }
        case 1: if drive(p.spot, dt, speed: 250, stop: 1.75 * body) || p.s > 3 { restart(.slash); p.next() }
        case 2: face(p.spot); if p.s > 0.45 { splash(float, 3, 0.5); ripple(float, 0.4); go(.sit); p.pos = float; p.next() }
        case 3:   // wait for it...
            go(.sit); face(p.spot); let bite = p.s > 2.4; p.pos = CGPoint(x: float.x, y: float.y + (bite ? -5 * u + 3 * u * sin(p.s * 30) : 2 * u * sin(p.s * 2.6)))
            if p.timer <= 0 { p.timer = bite ? 0.2 : 0.9; ripple(float, bite ? 0.45 : 0.3) }
            if p.s > 3.1 { restart(.slash); p.from = float; splash(float, 12, 1); p.next() }
        case 4:   // up it comes
            let k = p.s / 0.7, to = CGPoint(x: root.x + cos(heading) * 0.75 * body, y: root.y + sin(heading) * 0.75 * body * flatten); p.pos = CGPoint(x: p.from.x + (to.x - p.from.x) * min(1, k), y: p.from.y + (to.y - p.from.y) * min(1, k)); p.z = arc(k, 1.5) * body; p.spin = p.s * 9
            if k >= 1 { p.z = 0; p.next(); restart(.honk); emitHonk() }
        default: p.spin = 0.25 * sin(p.s * 22) * max(0, 1 - p.s); if p.s > 0.8, action == .honk { go(.idle) }; return finish(&p, 3, after: 0.7, lasts: 2.4)
        }
        return false
    }

    func concert(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: heading = toYou + 0.35 * p.turn; if p.s > 0.6 { p.next(); restart(.dance) }
        case 1:
            go(.dance); heading = toYou + 0.35 * sin(p.s * .pi) + (p.s > 5 ? smooth((p.s - 5) / 0.8) * 2 * .pi * p.turn : 0)
            if p.timer <= 0 { p.timer = 0.24; p.count += 1; puff(p.count % 3 == 0 ? .star : .note, CGPoint(x: root.x + .random(in: -0.7...0.7) * body, y: root.y + .random(in: 0.7...1.3) * body), 15, CGVector(dx: .random(in: -30...30), dy: 46), 1.2, grow: 0.3) }
            if p.s > 6.4 { p.next(); restart(.honk); emitHonk(); confetti(CGPoint(x: root.x, y: root.y + 1.3 * body), 26, 3) }
        default: if p.s < 0.8 { return false }; return finish(&p, 3, after: 0.9, lasts: 2.1)
        }
        return false
    }

    func rain(_ p: inout Play, _ dt: Double) -> Bool {
        p.pos = CGPoint(x: root.x, y: root.y + 3.0 * body); velocity = .zero
        switch p.stage {
        case 0: heading = toYou + 0.5 * p.turn; if p.s > 0.8 { p.next() }
        case 1:
            // It falls all round, and runs off the umbrella
            if p.timer <= 0 { p.timer = 0.022; let x = Double.random(in: -1.35...1.35) * body, dry = abs(x) < 0.62 * body, ground = root.y + .random(in: -0.35...0.45) * body, land = dry ? root.y + 1.62 * body : ground, from = p.pos.y - 0.2 * body, v = 6.5 * body, t = max(0.05, (from - land) / v)
                puff(.drop, CGPoint(x: root.x + x, y: from), .random(in: 6...9), CGVector(dx: 0, dy: -v), t); if !dry, Int.random(in: 0..<4) == 0 { ripple(CGPoint(x: root.x + x, y: ground), 0.28) } }
            let k = (p.s / 1.4).truncatingRemainder(dividingBy: 1); if k < 0.35 { hop = arc(k / 0.35, 0.18); go(.hop) } else { hop = 0; go(.idle) }
            heading = toYou + 0.5 * p.turn * cos(p.s * 0.9); if p.s > 6.2 { hop = 0; p.next() }
        default: return finish(&p, 2)
        }
        return false
    }

    func bubbles(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: heading = toYou + 0.6 * p.turn; if p.s > 0.5 { p.next() }
        case 1:
            let k = p.s / 1.7, n = Int(k); if n >= p.count { p.count = n + 1; restart(.slash) }
            heading = toYou + 0.7 * p.turn * cos(p.s * 0.9); if action == .slash, time > 0.75 { go(.idle) }
            if action == .slash, p.timer <= 0 { p.timer = 0.05; puff(.bubble, tip, .random(in: 9...22), CGVector(dx: .random(in: -0.8...0.8) * body, dy: .random(in: 0.35...1.0) * body), .random(in: 1.6...2.6), grow: 0.25) }
            if p.s > 6.8 { p.next(); restart(.hop) }
        case 2: hop = arc(p.s / 0.5, 0.4); go(.hop); if p.s > 0.5 { hop = 0; puff(.pop, CGPoint(x: root.x, y: root.y + 1.7 * body), 30, .zero, 0.25, grow: 1); splash(CGPoint(x: root.x, y: root.y + 1.6 * body), 5, 0.6); p.next() }
        default: return finish(&p, 2)
        }
        return false
    }

    // MARK: drawing

    /// The props for this file's pastimes. `things` are the loose bits, already laid out.
    func drawMore(_ p: Play, _ things: [Prop]) -> [Prop] {
        let b = body, a = p.shown * min(1, p.t / 0.2), layer: Prop.Layer = p.spot.y > root.y ? .back : .front, grow = { let k = min(1, p.t / 0.5) - 1; return 1 + 2.4 * k * k * k + 1.4 * k * k }()
        func shade(_ at: CGPoint, _ w: Double) -> Prop { Prop(art: .shadow, pos: at, size: CGSize(width: w * b, height: w * b), layer: .ground, alpha: a, flat: true) }
        func stand(_ art: PropArt, _ at: CGPoint, _ w: Double, _ h: Double, _ l: Prop.Layer, angle: Double = 0, sx: Double = 1, sy: Double = 1, z: Double = 0) -> Prop {   // its foot is on the spot
            Prop(art: art, pos: CGPoint(x: at.x, y: at.y + z + h * b * sy / 2 - 0.06 * b), size: CGSize(width: w * b, height: h * b), layer: l, angle: angle, sx: sx, sy: sy, alpha: a)
        }
        func cord(_ from: CGPoint, _ to: CGPoint, _ w: Double, _ art: PropArt = .cord) -> Prop {
            Prop(art: art, pos: CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2), size: CGSize(width: max(1, hypot(to.x - from.x, to.y - from.y)), height: w * u), layer: .front, angle: atan2(to.y - from.y, to.x - from.x), alpha: a)
        }
        switch p.kind {
        case .campfire:
            var out = [Prop(art: .glow, pos: p.spot, size: CGSize(width: 3.4 * b, height: 3.4 * b), layer: .ground, alpha: a * (0.75 + 0.12 * sin(p.t * 9)), flat: true), stand(.logs, p.spot, 0.80, 0.40, layer), stand(.blaze(Int(p.t * 9) % 3), CGPoint(x: p.spot.x, y: p.spot.y + 0.10 * b), 0.62, 0.86, layer, sx: grow, sy: grow * (1 + 0.05 * sin(p.t * 13)))]
            if p.stage == 2 { let from = palm, to = CGPoint(x: from.x + (p.spot.x - from.x) * 0.80, y: from.y + (p.spot.y + 0.72 * b - from.y) * 0.80); out += [cord(from, to, 3, .stick), Prop(art: .marshmallow, pos: to, size: CGSize(width: 0.20 * b, height: 0.20 * b), layer: .front, angle: 0.2, alpha: a)] }
            return out
        case .trampoline:
            let dip = p.spin * 0.10; return [shade(p.spot, 1.7), Prop(art: .trampoline, pos: CGPoint(x: p.spot.x, y: p.spot.y + 0.10 * b), size: CGSize(width: 1.55 * b, height: 1.55 * b), layer: .ground, sx: grow * p.shown, sy: grow * p.shown * (1 - dip), alpha: a)]
        case .present:
            let open = p.stage > 2; return [shade(p.spot, 1.0)] + (open ? things.suffix(1) : []) + [stand(open ? .boxOpen : .gift, p.spot, 0.76, 0.76, layer, angle: p.spin, z: p.z)] + (open ? things.prefix(things.count - 1) : [])
        case .ducklings:
            return (0..<3).flatMap { n -> [Prop] in
                let back = p.spin - p.turn * (0.66 + 0.40 * Double(n)), at = CGPoint(x: p.spot.x + cos(back) * p.vz, y: p.spot.y + sin(back) * p.vz * flatten), dir = -sin(back) * p.turn, step = p.stage == 1 ? abs(sin(p.t * 11 + Double(n) * 1.3)) : 0
                return [shade(at, 0.42), stand(.duckling, at, 0.46, 0.46, at.y > root.y ? .back : .front, angle: p.stage == 1 ? 0.10 * sin(p.t * 11 + Double(n) * 1.3) : 0, sx: dir >= 0 ? 1 : -1, z: step * 0.05 * b)]
            }
        case .puddles: return p.bits.map { Prop(art: .puddle, pos: $0.pos, size: CGSize(width: 1.15 * b, height: 1.15 * b), layer: .ground, sx: grow * p.shown, sy: grow * p.shown, alpha: a, flat: true) }
        case .snowman:
            return [shade(p.spot, 1.1)] + p.bits.map { t in Prop(art: t.art, pos: CGPoint(x: t.pos.x, y: t.pos.y + t.z + t.size * b * 0.42), size: CGSize(width: t.size * b, height: t.size * b), layer: layer, alpha: a) }
        case .kite:
            let tail = CGPoint(x: p.pos.x, y: p.pos.y); return [cord(p.from, tail, 1.6), Prop(art: .kite, pos: p.pos, size: CGSize(width: 1.0 * b, height: 1.25 * b), layer: .front, angle: -p.spin + 0.08 * sin(p.t * 3), alpha: a)]
        case .garden: return p.bits.enumerated().flatMap { n, t -> [Prop] in t.spin == 0 ? [] : [shade(t.pos, 0.5), stand(.bloom(n), t.pos, t.size, t.size, t.pos.y > root.y ? .back : .front, angle: t.angle)] }
        case .bath:
            let z = p.z; return [shade(p.spot, 2.0), stand(.tubBack, p.spot, 1.75, 1.10, .back, z: z), stand(.tubFront, p.spot, 1.75, 1.10, p.stage == 0 || p.stage == 1 || p.stage > 4 ? layer : .front, z: z)]
        case .blast: return things + (p.stage == 2 ? [Prop(art: .rocket, pos: p.pos, size: CGSize(width: 0.5 * b, height: 0.5 * b), layer: .front, angle: p.spin, alpha: 1)] : [])
        case .squirt: let g = 0.12 + 0.88 * smooth(p.vel.dx); return [shade(p.spot, 0.8), stand(.sunflower, CGPoint(x: p.spot.x, y: p.spot.y + 0.30 * b), 0.86 * g, 1.45 * g, layer, angle: 0.05 * sin(p.t * 2), z: p.z), stand(.pot, p.spot, 0.55, 0.50, layer, z: p.z)]
        case .fishing:
            var out = [Prop(art: .pond, pos: p.spot, size: CGSize(width: 2.3 * b, height: 2.3 * b), layer: .ground, sx: grow * p.shown, sy: grow * p.shown, alpha: a, flat: true)]
            if p.stage == 3 { out += [cord(tip, CGPoint(x: p.pos.x, y: p.pos.y + 6 * u), 1.4), Prop(art: .bobber, pos: CGPoint(x: p.pos.x, y: p.pos.y + 3 * u), size: CGSize(width: 0.17 * b, height: 0.17 * b), layer: .front, alpha: a)] }
            if p.stage >= 4 { let at = CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.18 * b); if p.stage == 4 { out.append(cord(tip, at, 1.4)) }; out += [Prop(art: .fish, pos: at, size: CGSize(width: 0.62 * b, height: 0.62 * b), layer: .front, angle: p.spin, alpha: a)] }
            return out
        case .concert:
            return (0..<4).flatMap { n -> [Prop] in   // a small but keen audience
                let x = (Double(n) - 1.5) * 0.66, at = CGPoint(x: p.home.x + x * b, y: p.home.y - (0.78 - 0.10 * abs(x)) * b), up = p.stage == 1 ? abs(sin(p.t * 2 * .pi + Double(n) * 0.5)) * 0.13 * b : 0
                return [shade(at, 0.4), stand(.duckling, at, 0.44, 0.44, .front, sx: n < 2 ? 1 : -1, z: up)]
            }
        case .rain: return [Prop(art: .cloud, pos: p.pos, size: CGSize(width: 2.7 * b, height: 1.35 * b), layer: .back, sx: grow, sy: grow, alpha: a)]
        case .magic: return things
        default: return []
        }
    }
}
