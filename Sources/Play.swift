import AppKit

/// Things the character does to amuse itself while the pointer is still.
enum Pastime: String, CaseIterable {
    case pond, ball, snack, butterfly, dance, campfire, trampoline, present, ducklings, puddles, snowman, kite, garden, fireworks, bath, fetch
    case piano, drums, disco, painting, sandcastle, pumpkin, christmasTree, picnic, teaParty, birthday, pizza, honeyPot, apples, reading, stargazing, beachDay, crystalBall, wishingWell, arcade, movieNight, laptop
    case jumpRope, hulaHoop, juggling, soccer, basketball, bowling, weights, paperPlane, toyTrain, toyRocket, jackInTheBox, treasure, treeSwing, rockingHorse
    case dig, treat, parade, snap, doodle, target, netting
    case fruit, chop, cans, balloons, drive, wood, batting, blast, squirt, magic, fishing, concert, rain, bubbles
    static let everyday = allCases.filter { $0.gear.isEmpty }
    /// The accessories that bring this one with them. Empty for the everyday ones.
    var gear: [String] { Pastime.tools[self] ?? [] }
    private static let tools = Dictionary(uniqueKeysWithValues: allCases.map { k in (k, k.first + Gear.all.filter { $0.model?.act == k }.map(\.id)) })
    private var first: [String] {
        switch self {
        case .fruit: return ["sword", "katana", "laser-sword"]
        case .chop: return ["knife"]
        case .cans: return ["handgun"]
        case .balloons: return ["assault-rifle"]
        case .wood: return ["battle-axe"]
        case .batting: return ["baseball-bat"]
        case .blast: return ["rocket-launcher"]
        case .squirt: return ["water-blaster"]
        case .magic: return ["magic-wand"]
        case .fishing: return ["fishing-rod"]
        case .concert: return ["guitar"]
        case .rain: return ["umbrella"]
        case .bubbles: return ["bubble-wand"]
        case .drive: return Gear.vehicles
        default: return []
        }
    }
    /// How far away the prop goes, and how much room it needs, in body lengths.
    var reach: Double { Routine.all[self]?.reach ?? [.pond: 2.1, .dance: 1.35, .fruit: 1.9, .wood: 1.9, .batting: 2.2, .chop: 1.6, .cans: 3.3, .blast: 2.9, .balloons: 2.9, .drive: 1.5, .campfire: 1.8, .present: 1.9, .ducklings: 1.2, .squirt: 2.0, .fishing: 2.4, .bath: 2.0, .trampoline: 1.8, .snowman: 1.8][self] ?? 1.7 }
    var room: Double { Routine.all[self]?.room ?? [.pond: 1.6, .drive: 2.3, .ducklings: 1.7, .fishing: 1.3, .bath: 1.1, .trampoline: 1.0, .puddles: 1.7, .garden: 1.6][self] ?? 0.8 }
    var title: String { Routine.all[self]?.title ?? ["pond": "Pond", "ball": "Ball", "snack": "Snack", "butterfly": "Butterfly", "dance": "Dance", "campfire": "Campfire", "trampoline": "Trampoline", "present": "Present", "ducklings": "Ducklings", "puddles": "Puddles",
        "snowman": "Snowman", "kite": "Kite", "garden": "Garden", "fireworks": "Fireworks", "bath": "Bubble bath", "fetch": "Fetch"][rawValue] ?? rawValue.capitalized }
    /// The picture on its card.
    var art: PropArt { Routine.all[self].map { .stage($0.icon.id, $0.icon.frame, 14) } ?? [.pond: .pond, .ball: .ball, .snack: .food(.melon, 1), .dance: .radio, .campfire: .blaze(0), .trampoline: .trampoline, .present: .gift, .ducklings: .duckling, .puddles: .puddle, .snowman: .snowhead, .kite: .kite, .garden: .bloom(0), .fireworks: .burst, .bath: .tubIcon, .fetch: .tennis][self] ?? .wing }
}

/// One go at a pastime, from the prop turning up to it leaving.
struct Play {
    let kind: Pastime, home: CGPoint, spot: CGPoint; var from = CGPoint.zero   // where the character started, and where the prop goes
    var stage = 0, s = 0.0, t = 0.0                   // s: seconds in this stage
    var pos: CGPoint, z = 0.0, vel = CGVector.zero, vz = 0.0, spin = 0.0, count = 0, timer = 0.0, reach = 0.86, food = Food.bread, turn = 1.0, shown = 1.0
    var bits: [Bit] = []
    /// One of several things in a pastime: a can, a balloon, half a melon.
    struct Bit { var art: PropArt, pos: CGPoint, z = 0.0, vel = CGVector.zero, vz = 0.0, angle = 0.0, spin = 0.0, size: Double, alpha = 1.0, loose = false, hit = false }
    /// A bullet in the air: where it is over the ground, how high, and which way it goes (a unit vector).
    struct Shot { var pos: CGPoint, z: Double, dir: (x: Double, y: Double, z: Double), gone = 0.0 }
    var shots: [Shot] = [], fired = 0
    mutating func next() { stage += 1; s = 0; timer = 0 }
}

extension Scene {
    var isPlaying: Bool { play != nil }
    private var toYou: Double { -.pi / 2 }

    func begin(_ kind: Pastime, _ screen: CGRect, toward: Double? = nil) {
        // Beside the character and away from the dot, wherever there is room
        let far = kind.reach * body, room = kind.room * body
        let area = screen.shrunk(room, room * flatten), away = heading + .pi
        func at(_ a: Double) -> CGPoint { CGPoint(x: root.x + cos(a) * far, y: root.y + sin(a) * far * flatten) }
        let side = cos(away) > 0 ? -0.35 : .pi + 0.35   // off to one side and a little nearer to you, so its face shows
        let tries = ([side, side > 0 ? side + 0.35 : side - 0.35, .pi - side] + [0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1].map { away + $0 }).map(at)
        // A grand piano opens to the player's right, so it is played from its left to let you look in: right of the character, or behind or in front if the dot is there
        let grand = kind == .piano, near = [1.5, -1.5].map { CGPoint(x: root.x + 0.9 * body, y: root.y + $0 * body * flatten) }
        let places = grand ? (cos(away) > 0 ? tries.filter { $0.x > root.x + 1.6 * body } + near : near) : tries
        var spot = toward.map(at) ?? places.first { area.contains($0) } ?? (grand ? near[root.y > screen.midY ? 1 : 0] : at(away))
        spot.x = max(area.minX, min(spot.x, area.maxX)); spot.y = max(area.minY, min(spot.y, area.maxY))
        var p = Play(kind: kind, home: root, spot: spot, pos: spot)
        p.turn = grand || spot.x > root.x ? 1 : -1; p.food = Food.snacks.randomElement()!
        switch kind {
        case .ball: p.pos.x += p.turn * 2.6 * body; p.vel.dx = -p.turn * 4.2 * body; p.z = 0.9 * body
        case .snack, .dance: p.z = 4 * body
        case .fetch:   // thrown from the dot, or from that side if the dot is far off
            let e = onGround(root, dot), n = max(1, hypot(e.dx, e.dy)), far = min(n, 1.3 * body)
            p.from = CGPoint(x: root.x + e.dx / n * far, y: root.y + e.dy / n * far * flatten); p.pos = p.from; p.z = 0.5 * body
        case .butterfly: p.pos = CGPoint(x: root.x + p.turn * 4 * body, y: root.y + 2 * body); p.z = 1.6 * body
        case .cans, .blast:
            let e = onGround(root, spot), n = max(1, hypot(e.dx, e.dy)), side = CGVector(dx: -e.dy / n, dy: e.dx / n)
            for k in 0..<3 { let d = Double(k - 1) * 0.75 * body; p.bits.append(.init(art: .can, pos: CGPoint(x: spot.x + side.dx * d, y: spot.y + side.dy * d * flatten), z: (3 + Double(k)) * body, size: 0.50, loose: true)) }
        case .balloons:
            for k in 0..<6 { p.bits.append(.init(art: .balloon(k), pos: CGPoint(x: spot.x + (Double(k % 3) - 1) * 0.55 * body + (k > 2 ? 0.25 * body : 0), y: spot.y), z: (k > 2 ? -1.2 : -0.6) * body, size: 0.66)) }
        case .chop, .present, .bath, .squirt: p.z = 4 * body
        case .puddles: p.bits = [CGPoint(x: spot.x, y: spot.y), CGPoint(x: spot.x + p.turn * 0.85 * body, y: spot.y + 0.75 * body), CGPoint(x: spot.x - p.turn * 0.55 * body, y: spot.y + 0.95 * body)].map { .init(art: .puddle, pos: $0, size: 1.15) }
        case .garden: p.bits = (0..<4).map { .init(art: .bloom($0), pos: CGPoint(x: spot.x + p.turn * (Double($0) - 1.5) * 0.72 * body, y: spot.y + (Double($0 % 2) - 0.5) * 0.34 * body), size: 0.02) }
        case .kite: p.pos = CGPoint(x: root.x + p.turn * 0.6 * body, y: root.y + 0.5 * body)
        default: break
        }
        let was = riding; stowed = heldID.isEmpty || kind == .drive || kind.gear.contains(heldID) ? nil : heldID; leaving = []; play = p; velocity = .zero; go(.idle); if was != riding { poof() }
    }
    /// Clears the prop away. Used when it is finished, and at once when you move.
    func endPlay() {
        guard play != nil else { return }
        let was = riding; leaving = props; leavingAge = 0; props = []; play = nil; stowed = nil; focus = nil; rig.aimUp = nil; rig.carrying = false; rig.emptyHanded = false; rig.nibble = 0; hop = 0; if was != riding { poof() }
        if action != .peck, action != .honk { go(.idle) }
    }

    /// Walks towards a point on the ground. True once it is `stop` away from it.
    func drive(_ to: CGPoint, _ dt: Double, speed: Double, stop: Double) -> Bool {
        let e = onGround(root, to), off = hypot(e.dx, e.dy), left = off - stop
        if off > 4 { heading = atan2(e.dy, e.dx); if abs(e.dx) > 10 { facing = e.dx > 0 ? 1 : -1 } }
        if jumps {
            if leap == nil, left <= 3 { velocity = .zero; go(.idle); return true }
            bound(dt, CGPoint(x: to.x - e.dx / max(off, 1) * stop, y: to.y - e.dy / max(off, 1) * stop * flatten), ready: left > 3, most: max(speed * 0.62, 0.5 * body))
            if let l = leap { go(l.gait == .fly ? .run : l.gait) }; return false
        }
        guard left > 3 else { velocity = .zero; go(.idle); return true }
        let ux = e.dx / off, uy = e.dy / off, want = min(max(left * 6, 50), speed), k = 1 - exp(-dt * 9)
        velocity.dx += (ux * want - velocity.dx) * k; velocity.dy += (uy * want - velocity.dy) * k
        let along = velocity.dx * ux + velocity.dy * uy, over = along - left * 9
        if over > 0 { velocity.dx -= ux * over; velocity.dy -= uy * over }
        root.x += velocity.dx * dt; root.y += velocity.dy * dt * flatten
        let v = hypot(velocity.dx, velocity.dy); go(v > (action == .run ? 170 : 240) ? .run : .walk)
        return false
    }
    func face(_ p: CGPoint) { let e = onGround(root, p); if hypot(e.dx, e.dy) > 4 { heading = atan2(e.dy, e.dx); if abs(e.dx) > 10 { facing = e.dx > 0 ? 1 : -1 } } }
    func fall(_ p: inout Play, _ dt: Double, bounce: Double) {
        p.vz -= 26 * body * dt; p.z += p.vz * dt
        if p.z < 0 { p.z = 0; p.vz = p.vz < -2.2 * body ? -p.vz * bounce : 0 }
    }
    func splash(_ at: CGPoint, _ n: Int, _ power: Double) {
        for _ in 0..<n {
            let a = Double.random(in: 0...(2 * .pi)), v = Double.random(in: 0.5...1.3) * body * power, s = Double.random(in: 5...10) * tall / 104
            add(Particle(stamp: .drop, pos: CGPoint(x: at.x + cos(a) * body * 0.35, y: at.y + sin(a) * body * 0.2), vel: CGVector(dx: cos(a) * v, dy: Double.random(in: 1.4...3.2) * body * power), gravity: 8 * body,
                         size: CGSize(width: s, height: s), life: 0.62))
        }
    }
    func ripple(_ at: CGPoint, _ size: Double) {
        add(Particle(stamp: .ripple, pos: at, flat: true, size: CGSize(width: size * body, height: size * body), grow: 1.1, alpha: 0.8, life: 1.1))
    }
    func hearts(_ n: Int) {
        for k in 0..<n {
            let x = (Double(k) - Double(n - 1) / 2) * 0.35 * body
            add(Particle(stamp: .love, pos: CGPoint(x: root.x + x, y: root.y + tall * 1.05), vel: CGVector(dx: x * 0.5, dy: 26), size: CGSize(width: 13 * tall / 104, height: 13 * tall / 104), grow: 0.4, life: 1.2))
        }
    }

    func stepLeaving(_ dt: Double) { leavingAge += dt; if leavingAge > 0.25 { leaving = [] } }

    func stepPlay(_ dt: Double, _ i: SceneInput) {
        guard var p = play else { return }
        p.t += dt; p.s += dt; p.timer -= dt
        var done = false
        switch p.kind {
        case .pond: done = pond(&p, dt)
        case .ball: done = ball(&p, dt, i)
        case .snack: done = snack(&p, dt)
        case .fetch: done = fetch(&p, dt, i)
        case .butterfly: done = butterfly(&p, dt, i)
        case .dance: done = dance(&p, dt)
        case .fruit: done = fruit(&p, dt)
        case .chop: done = chop(&p, dt)
        case .cans: done = cans(&p, dt)
        case .balloons: done = balloons(&p, dt)
        case .drive: done = drive(&p, dt)
        case .wood, .batting: done = fruit(&p, dt)
        case .campfire: done = campfire(&p, dt)
        case .trampoline: done = trampoline(&p, dt)
        case .present: done = present(&p, dt)
        case .ducklings: done = ducklings(&p, dt)
        case .puddles: done = puddles(&p, dt)
        case .snowman: done = snowman(&p, dt)
        case .kite: done = kite(&p, dt, i)
        case .garden: done = garden(&p, dt)
        case .fireworks: done = fireworks(&p, dt, i)
        case .bath: done = bath(&p, dt)
        case .blast: done = blast(&p, dt)
        case .squirt: done = squirt(&p, dt)
        case .magic: done = magic(&p, dt)
        case .fishing: done = fishing(&p, dt)
        case .concert: done = concert(&p, dt)
        case .rain: done = rain(&p, dt)
        case .bubbles: done = bubbles(&p, dt)
        default: done = routine(&p, dt)
        }
        stepShots(&p, dt)
        for n in p.bits.indices where p.bits[n].loose { stepLoose(&p.bits[n], dt) }
        play = p; props = draw(p)
        if done { endPlay() }
    }

    // MARK: things with weight

    /// Falls, bounces and comes to rest. Tins and shells clatter: they keep more of each bounce, tumble at random and stay where they stop.
    private func stepLoose(_ b: inout Play.Bit, _ dt: Double) {
        let shell = b.art == .casing || b.art == .longCasing, metal = shell || b.art == .can
        b.vz -= 16 * body * dt; b.z += b.vz * dt; b.angle += b.spin * dt
        b.pos.x += b.vel.dx * dt; b.pos.y += b.vel.dy * dt * flatten
        if b.z < 0 {
            let hard = -b.vz; b.z = 0
            guard metal else {
                b.vz = hard > 2.5 * body ? hard * 0.35 : 0; b.vel.dx *= 0.5; b.vel.dy *= 0.5; b.spin *= 0.4; if b.hit { b.alpha = max(0, b.alpha - dt * 1.1) }; return
            }
            if hard > 0.9 * body {
                sound(shell ? (b.art == .casing ? .shell : .longShell) : .clank, min(1, pow(hard / (5.5 * body), 1.3)) * (shell ? 0.5 : 0.7))   // quieter with every bounce
                b.vz = hard * (shell ? 0.48 : 0.40); b.vel.dx *= 0.72; b.vel.dy *= 0.72
                if b.hit {
                    b.spin = -b.spin * .random(in: 0.2...0.6) + .random(in: -1...1) * hard / body * (shell ? 3.5 : 1.2)
                    let kick = hard * (shell ? 0.22 : 0.08); b.vel.dx += .random(in: -kick...kick); b.vel.dy += .random(in: -kick...kick)
                    if hard > 2 * body { let s = (shell ? 5 : 9) * tall / 104; for k in [-1.0, 1] { add(Particle(stamp: .dust, pos: b.pos, vel: CGVector(dx: k * 40 * tall / 104, dy: 14 * tall / 104), under: true, size: CGSize(width: s, height: s), life: 0.22)) } }
                } else { b.spin = 0 }
            } else {   // on the ground: slides and rolls to a stop
                let drag = exp(-dt * (shell ? 7 : 4)); b.vz = 0; b.vel.dx *= drag; b.vel.dy *= drag; b.spin *= exp(-dt * 12)
                if b.hit, b.art == .can { let flat = (floor(b.angle / .pi) + 0.5) * .pi; b.angle += (flat - b.angle) * (1 - exp(-dt * 16)) }   // over on its side
            }
        }
        if b.hit, !metal { b.alpha = max(0, b.alpha - dt * 1.1) }
    }

    /// Where a point on the gun is: over the ground, and how high.
    private func world(_ p: SIMD3<Float>) -> (CGPoint, Double) {
        let h = -Double(rig.yaw), x = Double(p.x) * body, side = Double(p.z) * body
        return (CGPoint(x: root.x + cos(h) * x + sin(h) * side, y: root.y + (sin(h) * x - cos(h) * side) * flatten), Double(p.y) * upright * body)
    }
    var upright: Double { Double(rig.project([0, 1, 0]).y) }   // how tall a unit of height looks from above

    /// Points the gun at something.
    private func aim(at pos: CGPoint, _ z: Double) {
        face(pos); let (m, h) = world(rig.muzzle), e = onGround(m, pos)
        rig.aimUp = Float(max(-0.6, min(0.75, atan2((z - h) / upright, max(0.5 * body, hypot(e.dx, e.dy))))))
    }
    /// One round: a bullet out of the front, a flash and smoke, and the empty case out of the side.
    private func fire(_ p: inout Play, at pos: CGPoint, _ z: Double) {
        let (m, h) = world(rig.muzzle), e = onGround(m, pos), rise = z - h, d = max(1, sqrt(e.dx * e.dx + e.dy * e.dy + rise * rise)), u = tall / 104, rifle = rig.worn.contains("assault-rifle")
        p.shots.append(.init(pos: m, z: h, dir: (e.dx / d, e.dy / d, rise / d))); p.fired += 1
        let flash = CGPoint(x: m.x, y: m.y + h), way = heading, right = heading - .pi / 2
        add(Particle(stamp: .flash, pos: flash, angle: .random(in: 0...1), size: CGSize(width: 26 * u, height: 26 * u), grow: 0.4, life: 0.07))
        add(Particle(stamp: .cloud, pos: flash, vel: CGVector(dx: cos(way) * 34 * u, dy: 16 * u), size: CGSize(width: 11 * u, height: 11 * u), grow: 1.4, alpha: 0.55, life: 0.5))
        let (o, top) = world(rig.port), out = Double.random(in: 1.5...2.3) * body, aft = Double.random(in: 0.2...0.9) * body
        p.bits.append(.init(art: rifle ? .longCasing : .casing, pos: o, z: top, vel: CGVector(dx: cos(right) * out - cos(way) * aft, dy: sin(right) * out - sin(way) * aft), vz: .random(in: 3.0...4.2) * body,
                            angle: way, spin: .random(in: 14...24) * (Bool.random() ? 1 : -1), size: rifle ? 0.18 : 0.15, loose: true, hit: true))
        sound(rifle ? .rifle : .pistol)
        restart(.shoot)
    }
    /// Moves the bullets, and works out what each one passes through on the way.
    private func stepShots(_ p: inout Play, _ dt: Double) {
        let step = 17 * body * dt
        p.shots = p.shots.compactMap { shot in
            var s = shot, nearest = step, struck: Int?
            for n in p.bits.indices where !p.bits[n].hit {
                let b = p.bits[n], can = b.art == .can, e = onGround(s.pos, b.pos), up = b.z + (can ? 0.21 : 0.40) * body - s.z, size = (can ? 0.21 : 0.27) * body
                let along = e.dx * s.dir.x + e.dy * s.dir.y + up * s.dir.z, off = sqrt(max(0, e.dx * e.dx + e.dy * e.dy + up * up - along * along))
                if off < size, along < step + size * 0.5, along > -size, max(0, along - size * 0.5) <= nearest { nearest = max(0, along - size * 0.5); struck = n }
            }
            let go = struck == nil ? step : nearest
            s.pos.x += s.dir.x * go; s.pos.y += s.dir.y * go * flatten; s.z += s.dir.z * go; s.gone += go
            if let n = struck {
                strike(&p, n, s); if p.bits[n].art == .can { return nil }   // a tin stops it; it goes straight on through a balloon
            }
            if s.z < 0 {   // into the dirt
                for k in [-1.0, 0, 1] { add(Particle(stamp: .dust, pos: s.pos, vel: CGVector(dx: (k * 40 - s.dir.x * 30) * tall / 104, dy: 60 * tall / 104), gravity: 5 * body, size: CGSize(width: 7 * tall / 104, height: 7 * tall / 104), life: 0.35)) }
                return nil
            }
            return s.gone > 9 * body ? nil : s
        }
    }
    private func strike(_ p: inout Play, _ n: Int, _ s: Play.Shot) {
        let at = CGPoint(x: s.pos.x, y: s.pos.y + s.z), u = tall / 104; p.bits[n].hit = true
        add(Particle(stamp: .pop, pos: at, angle: .random(in: 0...1), size: CGSize(width: 24 * u, height: 24 * u), grow: 1.1, life: 0.18))
        guard p.bits[n].art == .can else { p.bits[n].alpha = 0; sound(.pop, 0.8); confetti(at, 7, 1.6); return }
        sound(.tin, 0.8)
        // The push goes the bullet's way. A low hit lifts it and flips it forward, a high one knocks it over backwards
        let low = max(-1, min(1, (p.bits[n].z + 0.21 * body - s.z) / (0.16 * body))), v = Double.random(in: 3.0...3.8) * body, side = Double.random(in: -0.5...0.5) * body
        p.bits[n].vel = CGVector(dx: s.dir.x * v - s.dir.y * side, dy: s.dir.y * v + s.dir.x * side); p.bits[n].vz = (4.4 + 1.8 * low) * body; p.bits[n].z = max(0.01, p.bits[n].z)
        p.bits[n].spin = (s.dir.x >= 0 ? -1 : 1) * (low > 0.2 ? -1 : 1) * .random(in: 9...15)
        burst(.star, at, 4, 6, 2)
    }

    // MARK: pastimes

    private func pond(_ p: inout Play, _ dt: Double) -> Bool {
        let edge = 1.0 * body
        switch p.stage {
        case 0: face(p.spot); if p.s > 0.8 { p.next() }
        case 1: if drive(p.spot, dt, speed: 250, stop: edge * 0.75) || p.s > 3 { splash(root, 14, 1.2); p.next(); go(.swim) }
        case 2:
            // Paddle round in a little loop, flapping and dunking now and then
            let a = p.s * 0.95 * p.turn, to = CGPoint(x: p.spot.x + cos(a) * edge * 0.42, y: p.spot.y + sin(a) * edge * 0.36 * flatten), k = 1 - exp(-dt * 2.2), old = root
            root.x += (to.x - root.x) * k; root.y += (to.y - root.y) * k
            velocity = CGVector(dx: (root.x - old.x) / max(dt, 0.001), dy: (root.y - old.y) / flatten / max(dt, 0.001))
            if p.s > 0.5 { heading = atan2(velocity.dy, velocity.dx); if abs(velocity.dx) > 12 { facing = velocity.dx > 0 ? 1 : -1 } }
            let m = GooseRig.swim(Float(time))
            if p.timer <= 0 {
                p.timer = m.splash > 0.5 || m.dunk > 0.6 ? 0.09 : 0.42
                if m.splash > 0.5 { splash(root, 3, 1) } else if m.dunk > 0.6 { let b = beakNow(); splash(CGPoint(x: root.x + b.dx * 0.8, y: root.y), 1, 0.7) } else { ripple(root, 0.9) }
            }
            if p.s > 8 { p.next() }
        case 3:
            if p.timer <= 0, p.s < 0.6 { p.timer = 0.15; splash(root, 2, 0.6) }
            if drive(p.home, dt, speed: 250, stop: 0) || p.s > 3 { p.next(); restart(.wake) }
        default:
            // Shake dry
            if p.timer <= 0, p.s < 0.5 { p.timer = 0.05; splash(CGPoint(x: root.x, y: root.y + tall * 0.4), 2, 0.9) }
            p.shown = max(0, 1 - p.s / 0.5); return p.s > 0.6
        }
        return false
    }

    private func ball(_ p: inout Play, _ dt: Double, _ i: SceneInput) -> Bool {
        let r = 0.29 * body, area = i.screen.shrunk(r * 1.5, r * 1.5)
        fall(&p, dt, bounce: 0.62)
        let drag = exp(-dt * (p.z > 0 ? 0.3 : 1.5)); p.vel.dx *= drag; p.vel.dy *= drag
        p.pos.x += p.vel.dx * dt; p.pos.y += p.vel.dy * dt * flatten; p.spin -= (p.vel.dx + p.vel.dy * 0.4) / r * dt
        if p.t > 1 {   // bounces off the edges of the screen
            if p.pos.x < area.minX && p.vel.dx < 0 || p.pos.x > area.maxX && p.vel.dx > 0 { p.vel.dx *= -0.8 }
            if p.pos.y < area.minY && p.vel.dy < 0 || p.pos.y > area.maxY - body && p.vel.dy > 0 { p.vel.dy *= -0.8 }
        }
        switch p.stage {
        case 0: face(p.pos); if p.s > 0.9 { p.next() }
        case 1: if drive(p.pos, dt, speed: 430, stop: 0.80 * body), p.z < 0.5 * body || p.s > 3 { face(p.pos); restart(.peck); p.timer = 0.05; p.next() }
        case 2:
            focus = CGPoint(x: p.pos.x - cos(heading) * r * 0.8, y: p.pos.y - sin(heading) * r * 0.8 * flatten + r * 0.5)
            if p.timer <= 0, p.count >= 0, p.s < 0.2 {
                p.timer = 9; p.count += 1
                // Kick it on, bending back towards where it all began so it stays nearby
                let h = onGround(p.pos, p.home), back = remainder(atan2(h.dy, h.dx) - heading, 2 * .pi), far = min(1, hypot(h.dx, h.dy) / (2.5 * body))
                let a = heading + max(-1.3, min(1.3, back * far)) + .random(in: -0.35...0.35), v = Double.random(in: 3.6...4.8) * body
                p.vel = CGVector(dx: cos(a) * v, dy: sin(a) * v); p.vz = Double.random(in: 3...7) * body
                for n in 0..<4 { let a = Double(n) * 1.6; add(Particle(stamp: .star, pos: CGPoint(x: focus!.x, y: focus!.y), vel: CGVector(dx: cos(a) * 60, dy: sin(a) * 60), size: CGSize(width: 8 * tall / 104, height: 8 * tall / 104), life: 0.3)) }
            }
            if p.s > 0.12 { focus = nil }
            if p.s > 0.4 { p.stage = p.count < 5 ? 0 : 2; p.next() }
        default:
            face(p.pos)
            if p.s > 0.5, p.count < 9 { p.count = 9; restart(.honk); emitHonk(); hearts(2) }
            p.shown = max(0, min(1, (1.9 - p.s) / 0.3)); return p.s > 1.9
        }
        return false
    }

    /// A tennis ball is thrown, and it is chased, picked up in the mouth, brought back and dropped, three times.
    /// Seconds to bend down for the ball and come up with it. It has it a little before halfway.
    static let pickup = 0.5
    /// The ball stays in the mouth, wherever that has just moved to.
    func keepHold() {
        guard var p = play, p.kind == .fetch, p.stage == 3 || p.stage == 4 && p.s < 0.25 else { return }
        let b = beakNow(); p.pos = CGPoint(x: root.x + b.dx * 0.93, y: root.y); p.z = max(0, b.dy - 0.17 * body); play = p; props = draw(p)
    }
    private func fetch(_ p: inout Play, _ dt: Double, _ i: SceneInput) -> Bool {
        let area = (i.safe ?? i.screen).shrunk(1.3 * body, 1.3 * body), fast = min(jumps ? 290 : 900, 280 + 2.9 * body)
        func roll() {
            let was = p.vz; fall(&p, dt, bounce: 0.55); if was < -2.2 * body, p.vz > 0 { p.vel.dx *= 0.75; p.vel.dy *= 0.75 }
            let drag = exp(-dt * (p.z > 0 ? 0.1 : 2.6)); p.vel.dx *= drag; p.vel.dy *= drag
            p.pos.x += p.vel.dx * dt; p.pos.y += p.vel.dy * dt * flatten; p.spin -= p.vel.dx / (0.17 * body) * dt
            if p.pos.x < area.minX && p.vel.dx < 0 || p.pos.x > area.maxX && p.vel.dx > 0 { p.vel.dx *= -0.5 }
            if p.pos.y < area.minY && p.vel.dy < 0 || p.pos.y > area.maxY && p.vel.dy > 0 { p.vel.dy *= -0.5 }
        }
        func hold() {   // in the mouth
            let b = beakNow(), up = { (s: Double) in let x = max(0, min(1, (s / Scene.pickup - 0.42) / 0.40)); return x * x * (3 - 2 * x) }, was = up(p.s - dt), k = p.stage == 2 && was < 1 ? (up(p.s) - was) / (1 - was) : 1
            p.pos.x += (root.x + b.dx * 0.93 - p.pos.x) * k; p.z += p.pos.y - root.y; p.pos.y = root.y; p.z += (max(0, b.dy - 0.17 * body) - p.z) * k; p.spin = 0
        }
        switch p.stage {
        case 0:   // up and down in your hand
            face(p.from); p.z = (0.5 + 0.55 * abs(sin(p.s * .pi / 0.4))) * body; p.spin += dt * 5
            if p.s > 0.8 {
                // Away over the ground to where there is most room, but not far from a corner it is keeping to
                let long = (away && perch != .roam ? 5.0 : .random(in: 8...11)) * body, turn = Double.random(in: 0...(2 * .pi))
                func inside(_ a: Double) -> CGPoint { CGPoint(x: max(area.minX, min(p.home.x + cos(a) * long, area.maxX)), y: max(area.minY, min(p.home.y + sin(a) * long * flatten, area.maxY))) }
                func score(_ q: CGPoint) -> Double { let d = onGround(p.home, q), o = onGround(dot, q); return min(hypot(d.dx, d.dy), long) + min(hypot(o.dx, o.dy), 2 * body) * 0.5 }
                let to = (0..<12).map { inside(turn + Double($0) * .pi / 6) }.max { score($0) < score($1) }!
                let e = onGround(p.from, to), air = 0.85; p.vel = CGVector(dx: e.dx / air * 0.72, dy: e.dy / air * 0.72); p.vz = 13 * body * air - p.z / air; p.next()
            }
        case 1:
            roll(); if p.s < 0.16 { face(p.pos); return false }
            if drive(p.pos, dt, speed: fast, stop: 0.62 * body), p.z < 0.35 * body || p.s > 8 { face(p.pos); restart(.peck); focus = CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.17 * body); p.vel = .zero; p.next() }
        case 2:
            if p.s >= Scene.pickup * 0.45 { hold() }
            if p.s > Scene.pickup { focus = nil; p.next() }
        case 3: if drive(p.home, dt, speed: fast * 0.8, stop: 0) || p.s > 10 { velocity = .zero; go(.idle); p.next() }; hold()
        case 4:   // drops it at your feet and looks up for more
            face(p.from)
            if p.s < 0.25 { hold() } else {
                if p.timer <= 0 { p.timer = 9; let e = onGround(p.pos, p.from); p.vel = CGVector(dx: e.dx * 1.6, dy: e.dy * 1.6); p.vz = 0.8 * body; p.count += 1 }
                roll()
            }
            if p.s > 0.85 { if p.count < 3 { p.stage = -1; p.from = p.pos; p.next() } else { p.next(); restart(.honk); emitHonk(); hearts(2) } }
        default: roll(); face(p.from); p.shown = max(0, min(1, (1.6 - p.s) / 0.3)); return p.s > 1.6
        }
        return false
    }

    var licks: Bool { pack.species == .froggo }      // eats with his tongue
    /// Eats something: `near` is how far this side of its middle, and `up` how high.
    func meal(_ at: CGPoint, near: Double, up: Double) {
        focusUp = up; let e = onGround(root, at), n = max(1, hypot(e.dx, e.dy)); focus = CGPoint(x: at.x - e.dx / n * near * body, y: at.y - e.dy / n * near * body * flatten + (up - 0.07) * upright * body)
    }
    private func snack(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: fall(&p, dt, bounce: 0.35); face(p.spot); if p.s > 0.9 { p.reach = licks ? 0.86 : rig.necked ? Double(rig.mealAhead(0.34)) + (rig.settles ? 0.21 : 0.28) : max(0.6, min(1.4, Double(rig.noseAhead) + (rig.fruity ? 0.46 : 0.22))); p.next() }      // as far off as its neck is long
        case 1: if drive(p.spot, dt, speed: 300, stop: p.reach * body) || p.s > 3 { restart(.eat); p.next() }
        case 2:
            meal(p.pos, near: licks ? 0.12 : rig.settles ? 0.21 : rig.fruity ? 0.46 : 0.28, up: licks ? 0.20 : 0.34)
            let n = Int((time + GooseRig.chew * 0.2) / GooseRig.chew)   // bites taken so far
            if n > p.count {
                p.count = n
                for _ in 0..<5 {
                    let s = Double.random(in: 3...6) * tall / 104
                    add(Particle(stamp: .crumb, pos: focus!, vel: CGVector(dx: .random(in: -1...1) * body, dy: .random(in: 0.8...2) * body), gravity: 8 * body, size: CGSize(width: s, height: s), life: 0.5))
                }
            }
            if p.count >= 4 { p.shown = 0 }
            if time > GooseRig.chew * 4.3 { focus = nil; p.next(); go(.idle) }
        default:
            if p.s > 0.3 { heading = toYou + 0.5 * p.turn }
            if p.s > 0.5, p.count < 9 { p.count = 9; hearts(3) }
            return p.s > 1.9
        }
        return false
    }

    private func butterfly(_ p: inout Play, _ dt: Double, _ i: SceneInput) -> Bool {
        let head = headTop, perch = CGPoint(x: root.x + head.dx, y: root.y + head.dy)
        switch p.stage {
        case 0:
            // Loops around overhead; the goose runs underneath and jumps for it
            let a = p.s * 1.15 * p.turn, area = i.screen.shrunk(body, body)
            var to = CGPoint(x: p.home.x + cos(a) * 1.9 * body, y: p.home.y + sin(a * 2) * 0.8 * body)
            to.x = max(area.minX, min(to.x, area.maxX)); to.y = max(area.minY - body * 0.8, min(to.y, area.maxY - 1.6 * body))
            let k = 1 - exp(-dt * 2.4); p.pos.x += (to.x - p.pos.x) * k; p.pos.y += (to.y - p.pos.y) * k
            p.z = (1.75 + 0.16 * sin(p.t * 7) + 0.1 * sin(p.t * 3.1)) * body
            if !busy, drive(p.pos, dt, speed: 260, stop: 0.55 * body), p.timer <= 0 { p.timer = 1.1; restart(.wake) }
            if p.s > 6.5, !busy { velocity = .zero; go(.idle); p.next() }
        case 1:
            // Then it settles on the goose's head
            heading = toYou + 0.45 * p.turn; let k = 1 - exp(-dt * 4)
            p.pos.x += (perch.x - p.pos.x) * k; p.pos.y += (root.y - p.pos.y) * k; p.z += (head.dy + body * 0.1 * (1 - min(1, p.s)) - p.z) * k
            if p.s > 1.4 { p.next(); hearts(1) }
        case 2: p.pos = CGPoint(x: perch.x, y: root.y); p.z = head.dy; if p.s > 2.8 { p.next() }
        default:
            p.pos.x += p.turn * dt * 1.6 * body; p.z += dt * 1.8 * body
            p.shown = max(0, min(1, (1.5 - p.s) / 0.5)); return p.s > 1.5
        }
        return false
    }

    private func dance(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: fall(&p, dt, bounce: 0.3); face(p.spot); if p.s > 1 { p.next(); restart(.dance) }
        case 1:
            // Two beats a second, with a full spin in the middle and at the end
            func spin(_ from: Double) -> Double { let k = max(0, min(1, (p.s - from) / 0.9)); return k * k * (3 - 2 * k) * 2 * .pi }
            heading = toYou + 0.5 * sin(p.s * .pi) + (spin(2.6) + spin(6.0)) * p.turn; facing = sin(p.s * .pi) * p.turn > 0 ? 1 : -1
            if p.timer <= 0 {
                p.timer = 0.5; p.count += 1; let u = tall / 104
                add(Particle(stamp: .note, pos: CGPoint(x: p.pos.x + .random(in: -14...14) * u, y: p.pos.y + 34 * u), vel: CGVector(dx: .random(in: -12...12), dy: 30), angle: .random(in: -0.25...0.25),
                             size: CGSize(width: 17 * u, height: 17 * u), grow: 0.3, life: 1.5))
            }
            if p.s > 7.4 { p.next(); go(.idle); hearts(2) }
        default: heading = toYou + 0.3; p.shown = max(0, min(1, (1.2 - p.s) / 0.3)); return p.s > 1.2
        }
        return false
    }

    // MARK: showing off its gear

    /// The end of the blade or barrel, on screen.
    var tip: CGPoint {
        let t = rig.tipOfHand, unit = height / Double(GooseRig.canvas); return CGPoint(x: root.x + Double(t.x) * unit, y: root.y + Double(t.y) * unit)
    }
    private func burst(_ stamp: Stamp, _ at: CGPoint, _ n: Int, _ size: Double, _ speed: Double) {
        for _ in 0..<n {
            let a = Double.random(in: 0...(2 * .pi)), v = Double.random(in: 0.4...1) * speed * body, s = size * Double.random(in: 0.6...1.2) * tall / 104
            add(Particle(stamp: stamp, pos: at, vel: CGVector(dx: cos(a) * v, dy: sin(a) * v + body), gravity: 9 * body, size: CGSize(width: s, height: s), life: 0.5))
        }
    }
    private func fruit(_ p: inout Play, _ dt: Double) -> Bool {
        face(p.spot); let e = onGround(p.spot, root), d = max(1, hypot(e.dx, e.dy)), dir = CGVector(dx: e.dx / d, dy: e.dy / d), flight = 0.62
        switch p.stage {
        case 0: go(.idle); if p.s > 0.6 { p.next() }
        case 1:
            // Thrown towards it, and sliced at the top of the swing
            if p.count == 0 { p.count = 1; p.food = p.kind == .wood ? .log : p.spin == 3 ? .cookie : .melon
                p.bits.append(.init(art: p.kind == .batting ? .baseball : .food(p.food, 0), pos: p.spot, vel: CGVector(dx: dir.dx * (d - 0.95 * body) / flight, dy: dir.dy * (d - 0.95 * body) / flight), vz: (0.75 + 8 * flight * flight) / flight * body, spin: 5, size: p.kind == .batting ? 0.34 : 0.60, loose: true)) }
            if p.s > flight - 0.15, p.count == 1 { p.count = 2; restart(.slash) }
            if p.s > flight, p.count == 2, p.kind == .batting {   // back over the pitcher's head
                p.count = 3; let n = p.bits.count - 1, c = CGPoint(x: p.bits[n].pos.x, y: p.bits[n].pos.y + p.bits[n].z + 0.15 * body), a = Double.random(in: -0.4...0.4), v = 6.5 * body
                p.bits[n].hit = true; p.bits[n].vz = 8 * body; p.bits[n].spin = -16; p.bits[n].vel = CGVector(dx: -(dir.dx * cos(a) - dir.dy * sin(a)) * v, dy: -(dir.dx * sin(a) + dir.dy * cos(a)) * v)
                burst(.star, c, 6, 9, 2.4); add(Particle(stamp: .pop, pos: c, size: CGSize(width: 36 * tall / 104, height: 36 * tall / 104), grow: 1, life: 0.2))
            }
            if p.s > flight, p.count == 2 {
                p.count = 3; let f = p.bits.removeLast(), c = CGPoint(x: f.pos.x, y: f.pos.y + f.z + 0.2 * body)
                for n in 0..<2 { let k = n == 0 ? -1.0 : 1; p.bits.append(.init(art: .half(p.food, n), pos: f.pos, z: f.z, vel: CGVector(dx: k * 1.6 * body - dir.dx * body, dy: -dir.dy * body), vz: 3.2 * body, angle: f.angle, spin: -k * 7, size: 0.60, loose: true, hit: true)) }
                burst(p.food == .melon ? .juice : .crumb, c, 9, 8, 2.4); add(Particle(stamp: .pop, pos: c, size: CGSize(width: 34 * tall / 104, height: 34 * tall / 104), grow: 1, life: 0.2))
            }
            if p.s > 1.25 { p.stage = p.spin >= 4 ? 1 : 0; p.spin += 1; p.next(); p.count = 0; if p.stage == 1 { p.s = 0 } }
        default: go(.idle); heading = toYou + 0.5 * p.turn; if p.count == 0 { p.count = 1; hearts(2) }; p.shown = max(0, min(1, (1.4 - p.s) / 0.3)); return p.s > 1.4
        }
        return false
    }

    private func chop(_ p: inout Play, _ dt: Double) -> Bool {
        let cut = CGPoint(x: p.pos.x + (0.44 - 0.117 * Double(p.count + 1)) * body * 1.0, y: p.pos.y + 0.12 * body)
        switch p.stage {
        case 0: fall(&p, dt, bounce: 0.3); face(p.spot); if p.s > 0.9 { p.next() }
        case 1: if drive(p.spot, dt, speed: 300, stop: 0.92 * body) || p.s > 3 { p.next() }
        case 2:
            // Quick little chops, each leaving a slice
            if p.timer <= 0 { p.timer = 0.36; restart(.peck); p.vz = 1 }
            focus = cut
            if p.vz > 0, time > 0.06 {
                p.vz = 0; p.count += 1; let k = Double(p.count)
                p.bits.append(.init(art: .slice, pos: CGPoint(x: p.pos.x + (0.62 - 0.05 * k) * body, y: p.pos.y - (0.05 + 0.03 * k) * body), z: 0.1 * body, vel: CGVector(dx: .random(in: 0.2...0.9) * body, dy: .random(in: -0.8...0.4) * body), vz: 2.4 * body, spin: 4, size: 0.20, loose: true))
                burst(.crumb, cut, 2, 4, 1)
            }
            if p.count >= 5, time > 0.3 { focus = nil; p.next(); go(.idle) }
        default:
            if p.s > 0.2, p.count < 9 { p.count = 9; hearts(2) }
            heading = toYou + 0.5 * p.turn; p.shown = max(0, min(1, (1.6 - p.s) / 0.3)); return p.s > 1.6
        }
        return false
    }

    private func cans(_ p: inout Play, _ dt: Double) -> Bool {
        switch p.stage {
        case 0: face(p.spot); if p.s > 1.1 { p.next(); go(.shoot) }
        case 1:
            // One round each, waiting to see it land. Anything missed gets another
            guard let n = (0..<3).first(where: { !p.bits[$0].hit }), p.fired < 9 else { p.next(); break }
            let c = p.bits[n], z = c.z + (0.12 + 0.09 * Double(p.fired % 3)) * body; aim(at: c.pos, z)
            if p.s > 0.55, p.shots.isEmpty { fire(&p, at: c.pos, z); p.s = 0 }
        default: if p.s > 1.1, p.count < 9 { p.count = 9; go(.idle); hearts(2) }; if p.s > 1.1 { heading = toYou + 0.5 * p.turn }; return p.s > 2.6
        }
        return false
    }

    private func balloons(_ p: inout Play, _ dt: Double) -> Bool {
        for n in p.bits.indices where !p.bits[n].hit {   // drift up into place, then bob
            let up = (n > 2 ? 1.75 : 1.15) * body + sin(p.t * 2 + Double(n) * 1.7) * 0.08 * body; p.bits[n].z += (up - p.bits[n].z) * (1 - exp(-dt * 3)); p.bits[n].angle = sin(p.t * 1.6 + Double(n)) * 0.12; p.bits[n].alpha = min(1, p.t / 0.6)
        }
        switch p.stage {
        case 0: face(p.spot); if p.s > 1.5 { p.next(); go(.shoot) }
        case 1:
            // Two bursts of three. Anything still up after that gets another
            let left = (0..<6).filter { !p.bits[$0].hit }
            guard let first = left.first, p.fired < 18 else { p.next(); break }
            let n = p.fired < 6 && !p.bits[p.fired].hit ? p.fired : first, c = p.bits[n], z = c.z + 0.40 * body; aim(at: c.pos, z)
            if p.s > 0.35, p.timer <= 0, p.fired < 6 || p.shots.isEmpty { fire(&p, at: c.pos, z); p.timer = p.fired % 3 == 0 ? 0.7 : 0.12 }
        default: if p.s > 0.9, p.count < 9 { p.count = 9; go(.idle); hearts(2) }; if p.s > 0.9 { heading = toYou + 0.5 * p.turn }; return p.s > 2.2
        }
        return false
    }

    private func drive(_ p: inout Play, _ dt: Double) -> Bool {
        let r = 1.25 * body
        switch p.stage {
        case 0: if p.s > 0.2 { let e = onGround(p.spot, root); p.spin = atan2(e.dy, e.dx); p.vz = max(r, hypot(e.dx, e.dy)); p.next() }
        case 1:
            // Doughnuts round the spot, speeding up and throwing up dust
            let w = 3.6 * min(1, p.s / 0.8) * min(1, max(0.12, (6.4 - p.s) / 0.8)), old = root; p.spin += w * p.turn * dt; p.vz += (r - p.vz) * (1 - exp(-dt * 2))
            root = CGPoint(x: p.spot.x + cos(p.spin) * p.vz, y: p.spot.y + sin(p.spin) * p.vz * flatten)
            velocity = CGVector(dx: (root.x - old.x) / max(dt, 0.001), dy: (root.y - old.y) / flatten / max(dt, 0.001))
            heading = p.spin + p.turn * (.pi / 2 + 0.28 * min(1, w / 3)); facing = cos(heading) > 0 ? 1 : -1; go(w > 1.5 ? .run : .walk)
            if wake == .tyres || wake == .tyre, p.timer <= 0, w > 2 { p.timer = 0.07; let s = .random(in: 12...20) * tall / 104, b = heading + .pi; add(Particle(stamp: .cloud, pos: CGPoint(x: root.x + cos(b) * 0.6 * body, y: root.y + sin(b) * 0.6 * body * flatten + 4), vel: CGVector(dx: cos(b) * 40, dy: 14), size: CGSize(width: s, height: s), grow: 1.2, alpha: 0.6, life: 0.6)) }
            if p.s > 6.4 { velocity = .zero; p.next(); restart(.honk); emitHonk() }
        default: if p.s > 0.8 { go(.idle) }; return p.s > 1.3
        }
        return false
    }

    // MARK: drawing

    private func draw(_ p: Play) -> [Prop] {
        let b = body, layer: Prop.Layer = p.pos.y > root.y ? .back : .front, a = p.shown * min(1, p.t / 0.2)
        func shade(_ w: Double) -> Prop { Prop(art: .shadow, pos: p.pos, size: CGSize(width: w * b, height: w * b), layer: .ground, alpha: a * max(0.25, 1 - p.z / (3 * b)), flat: true) }
        func things() -> [Prop] {
            p.bits.flatMap { t -> [Prop] in
                let lean: Double = abs(sin(t.angle)), g = a * t.alpha, tall = t.size * b, mid: Double = t.art == .can ? 0.42 - 0.18 * lean : 0.42   // a tin on its side lies lower
                return [Prop(art: .shadow, pos: t.pos, size: CGSize(width: t.size * 1.2 * b, height: t.size * 1.2 * b), layer: .ground, alpha: g * max(0.12, 1 - max(0, t.z) / (1.4 * b)), flat: true),
                        Prop(art: t.art, pos: CGPoint(x: t.pos.x, y: t.pos.y + t.z + tall * mid), size: CGSize(width: tall, height: tall), layer: t.pos.y > root.y ? .back : .front, angle: t.angle, alpha: g)]
            } + p.shots.map { s in
                let dx: Double = s.dir.x, dy: Double = s.dir.y * flatten + s.dir.z, long: Double = max(0.16, 0.50 * hypot(dx, dy)) * b, a: Double = atan2(dy, dx), at = CGPoint(x: s.pos.x, y: s.pos.y + s.z)
                return Prop(art: .bullet, pos: CGPoint(x: at.x - cos(a) * long / 2, y: at.y - sin(a) * long / 2), size: CGSize(width: long, height: 0.09 * b), layer: s.pos.y > root.y ? .back : .front, angle: a)
            }
        }
        switch p.kind {
        case .fruit, .wood, .batting, .cans, .balloons: return things()
        case .drive:
            guard wake == .water else { return [] }   // boats bring their own lake
            let k = min(1, p.t / 0.6) - 1, g = 1 + 2.0 * k * k * k + 1.0 * k * k, out = max(0, min(1, p.stage < 2 ? 1 : (1.3 - p.s) / 0.3))
            return [Prop(art: .pond, pos: p.spot, size: CGSize(width: 5.2 * b, height: 5.2 * b), layer: .ground, sx: g, sy: g, alpha: min(1, p.t / 0.2) * out, flat: true)]
        case .chop:
            return [shade(1.2), Prop(art: .board, pos: CGPoint(x: p.pos.x, y: p.pos.y + p.z), size: CGSize(width: 1.15 * b, height: 1.15 * b), layer: layer, alpha: a, flat: true),
                    Prop(art: .carrot(min(5, p.count)), pos: CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.12 * b), size: CGSize(width: 0.95 * b, height: 0.95 * b), layer: layer, alpha: a)] + things()
        case .pond:
            let k = min(1, p.t / 0.55) - 1, pop = 1 + 2.4 * k * k * k + 1.4 * k * k, g = pop * p.shown   // grows with a little overshoot
            return [Prop(art: .pond, pos: p.spot, size: CGSize(width: 2.9 * b, height: 2.9 * b), layer: .ground, sx: g, sy: g, alpha: min(1, p.t / 0.15) * min(1, p.shown * 3), flat: true)]
        case .ball:
            let c = CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.26 * b), s = CGSize(width: 0.62 * b, height: 0.62 * b)
            return [shade(0.8), Prop(art: .ball, pos: c, size: s, layer: layer, angle: p.spin, alpha: a), Prop(art: .gloss, pos: c, size: s, layer: layer, alpha: a)]
        case .fetch:
            let held = p.stage == 2 && p.s >= Scene.pickup * 0.45 || p.stage == 3 || p.stage == 4 && p.s < 0.25, s = CGSize(width: 0.34 * b, height: 0.34 * b), over: Prop.Layer = held ? (sin(-Double(rig.yaw)) > 0.35 ? .back : .front) : layer
            let c = CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.17 * b)
            return (held ? [] : [shade(0.45)]) + [Prop(art: .tennis, pos: c, size: s, layer: over, angle: p.spin, alpha: a)]
        case .snack:
            return [shade(0.7), Prop(art: .food(p.food, min(3, p.stage < 2 ? 0 : p.count)), pos: CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.22 * b), size: CGSize(width: 0.62 * b, height: 0.62 * b), layer: layer, angle: 0.12 * p.turn, sx: -p.turn, alpha: a)]      // bitten from its side
        case .butterfly:
            let resting = p.stage == 2, bug = Prop(art: .bug, pos: CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.12 * b), size: CGSize(width: 0.30 * b, height: 0.30 * b), layer: .front, alpha: a)
            let flap = resting ? 0.62 + 0.36 * sin(p.t * 4) : 0.58 + 0.42 * sin(p.t * 26), c = CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.13 * b), w = 0.33 * b
            let wings = [1.0, -1].map { Prop(art: .wing, pos: CGPoint(x: c.x + $0 * w * flap / 2, y: c.y), size: CGSize(width: w, height: w * 1.15), layer: .front, angle: $0 * 0.15, sx: $0 * flap, alpha: a) }
            return (p.stage == 0 ? [shade(0.35)] : []) + wings + [bug]
        case .dance:
            let beat = p.stage == 1 ? 0.07 * pow(abs(cos(p.s * 2 * .pi)), 4) : 0
            return [shade(1.0), Prop(art: .radio, pos: CGPoint(x: p.pos.x, y: p.pos.y + p.z + 0.27 * b * (1 + beat)), size: CGSize(width: 0.82 * b, height: 0.64 * b), layer: layer, sx: 1 - beat * 0.5, sy: 1 + beat, alpha: a)]
        default: return Routine.all[p.kind] == nil ? drawMore(p, things()) : drawRoutine(p)
        }
    }
}

extension CGRect {
    /// `insetBy` gives an endless rectangle when there isn't room. This always keeps a sliver in the middle.
    func shrunk(_ dx: Double, _ dy: Double) -> CGRect { insetBy(dx: min(dx, width * 0.45), dy: min(dy, height * 0.45)) }
}
