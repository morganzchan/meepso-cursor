import AppKit

/// An activity built around 3D things from Stage: walk up (or climb on), do it for a while, and finish with a heart or two.
/// Up fast past the face, resting low and high.
/// A bench press, from the time since it lay down: off the rack, three presses, and back. How far along the bench towards the feet the bar is, how high, and how hard that is.
struct Press {
    static let lasts = 7.6, up = 6.9          // when it is over, and when it sits up again
    var along = -0.82, high = 1.17, strain = 0.0
    init(_ s: Double) {
        func ease(_ a: Double, _ b: Double) -> Double { let t = max(0, min(1, (s - a) / (b - a))); return t * t * (3 - 2 * t) }
        let out = ease(0.75, 1.25) * (1 - ease(6.15, 6.65)), k = (s - 1.35) / 1.6
        let down = k > 0 && k < 3 ? { let f = k - floor(k); return f < 0.45 ? ease(1.35 + floor(k) * 1.6, 1.35 + (floor(k) + 0.45) * 1.6) : 1 - ease(1.35 + (floor(k) + 0.50) * 1.6, 1.35 + (floor(k) + 0.95) * 1.6) }() : 0
        along += 0.66 * out + 0.12 * down; high += 0.33 * out - 0.50 * down + 0.05 * sin(.pi * out)
        strain = k > 0 && k < 3 && k - floor(k) > 0.48 && k - floor(k) < 0.92 ? 1 : 0
    }
}

struct Routine {
    /// One of its things. `x` is how far to the far side of the spot, `y` up the screen, `z` off the ground, all in body lengths.
    struct Piece {
        var id: String, x = 0.0, y = 0.0, z = 0.0, frame = 0, turn = 0.0            // turn: radians round from facing away from the character
        var angle = 0.0, size = 1.0, sx = 1.0, sy = 1.0, shade = 1.0, alpha = 1.0, front: Bool? = nil, ground = false
    }
    var title: String, icon: (id: String, frame: Int), reach = 1.7, room = 0.9
    var stop = 0.95                                   // how far from the spot to stand
    var seat: (x: Double, z: Double)?                 // where to climb up to instead, from the spot
    var act = Action.play, lasts = 7.0, hearts = 2, face = 0.0        // face: turned towards you by this much
    var things: (Scene, Play) -> [Piece]
    var tick: (Scene, inout Play, Double) -> Void = { _, _, _ in }
    var more: (Scene, Play) -> [Prop] = { _, _ in [] }
    /// The things as they are drawn, and before that as they are seen in order: x along, y up.
    static let all: [Pastime: Routine] = make()
    private static func make() -> [Pastime: Routine] {
        var r: [Pastime: Routine] = [:]
        let tau = 2 * Double.pi
        func wave(_ t: Double, _ per: Double) -> Double { sin(t / per * tau) }
        /// Which piece of a whole it is on, by time.
        func part(_ p: Play, _ n: Int, _ total: Double) -> Int { p.stage < 3 ? 0 : p.stage > 3 ? n : min(n, Int(p.s / total * Double(n + 1))) }
        func arc(_ k: Double, _ h: Double) -> Double { 4 * h * max(0, min(1, k)) * (1 - max(0, min(1, k))) }

        // Music
        r[.piano] = Routine(title: "Grand piano", icon: ("piano", 0), reach: 2.2, room: 1.9, seat: (-1.24, 0.12), lasts: 9.5, hearts: 3, face: 0.10, things: { _, p in [Piece(id: "piano", front: false), Piece(id: "stool", x: -1.24, shade: 0.6, front: false)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.34; s.sound(.piano, 0.7); s.puff(.note, x: 0.1 + .random(in: -0.4...0.5), z: 1.15, p, 12, up: 0.8, 1.3) } })
        r[.drums] = Routine(title: "Drum kit", icon: ("drums", 0), reach: 1.9, room: 1.1, seat: (-0.98, 0.12), things: { _, p in [Piece(id: "drums", z: p.stage == 3 ? 0.015 * abs(wave(p.s, 0.36)) : 0, front: false), Piece(id: "stool", x: -0.98, shade: 0.6, front: false)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.18; p.count += 1; if p.count % 2 == 0 || p.count % 8 == 5 { s.sound(.drum, p.count % 4 == 0 ? 0.8 : 0.45) }; if p.count % 4 == 0 { s.puff([.note, .star, .bolt].randomElement()!, x: .random(in: -0.4...0.4), z: 1.1, p, 11, up: 1.0, 0.8) } } })
        r[.disco] = Routine(title: "DJ booth", icon: ("djbooth", 0), reach: 1.7, room: 1.2, stop: 0.74, things: { _, p in [Piece(id: "djbooth", frame: Int(p.t * 3) % 3, turn: -0.75, front: false)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.24; s.sound(.drum, 0.4); s.puff(Stamp.party.randomElement()!, x: .random(in: -0.9...0.6), z: 1.5, p, 8, up: -0.3, 1.2, spin: 4); s.puff(.note, x: .random(in: -0.2...0.5), z: 0.95, p, 12, up: 0.9, 1) } })
        // Making things
        r[.painting] = Routine(title: "Painting", icon: ("easel", 4), reach: 1.7, stop: 0.92, act: .idle, lasts: 8, face: 0.35, things: { _, p in [Piece(id: "easel", frame: part(p, 4, 7), turn: -0.85)] },
            tick: { s, p, dt in s.rig.carrying = true; let n = part(p, 4, 7); if n > p.count { p.count = n; for _ in 0..<4 { s.puff(Stamp.party.randomElement()!, x: -0.15, z: 0.9, p, 8, up: 0.4, 0.6, spin: 5) } } },
            more: { s, p in p.stage == 3 ? { let a = s.palm, l = 0.34 * s.body, d = p.turn; return [Prop(art: .stick, pos: CGPoint(x: a.x + d * l * 0.42, y: a.y + l * 0.2), size: CGSize(width: l, height: 0.05 * s.body), layer: .front, angle: d > 0 ? 0.45 : .pi - 0.45), Prop(art: .paint(Int(p.s / 1.4)), pos: CGPoint(x: a.x + d * l * 0.88, y: a.y + l * 0.42), size: CGSize(width: 0.10 * s.body, height: 0.10 * s.body), layer: .front)] }() : [] })
        r[.sandcastle] = Routine(title: "Sandcastle", icon: ("sandcastle", 3), reach: 1.8, stop: 1.05, act: .eat, lasts: 6.4, things: { _, p in [Piece(id: "sandcastle", frame: part(p, 3, 5.6), shade: 0)] },
            tick: { s, p, dt in let n = part(p, 3, 5.6); if p.timer <= 0 { p.timer = 0.3; s.puff(.crumb, x: -0.35, z: 0.2, p, 5, up: 0.8, 0.5) }; if n > p.count { p.count = n; for _ in 0..<5 { s.puff(.dust, x: .random(in: -0.4...0.4), z: 0.4, p, 16, up: 0.4, 0.5) } } })
        r[.pumpkin] = Routine(title: "Pumpkin carving", icon: ("pumpkin", 2), reach: 1.6, stop: 0.92, act: .eat, lasts: 5.4, things: { _, p in [Piece(id: "pumpkin", frame: part(p, 2, 4.6), turn: -0.5)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.26; s.puff(.crumb, x: -0.35, z: 0.3, p, 5, up: 1, 0.5) }; let n = part(p, 2, 4.6); if n > p.count { p.count = n; s.puff(.sparkle, x: -0.3, z: 0.6, p, 16, up: 0.5, 0.7) } })
        r[.christmasTree] = Routine(title: "Christmas tree", icon: ("xmastree", 4), reach: 1.8, room: 1, stop: 1.02, act: .play, lasts: 7.2, hearts: 3, things: { _, p in [Piece(id: "xmastree", frame: part(p, 4, 6.4))] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.22; s.puff(.snowflake, x: .random(in: -1.6...0.9), z: 2.3, p, 9, up: -0.8, 2) }; let n = part(p, 4, 6.4); if n > p.count { p.count = n; for _ in 0..<4 { s.puff(.sparkle, x: .random(in: -0.4...0.4), z: .random(in: 0.5...1.5), p, 13, up: 0.3, 0.6) } } })
        // Eating and drinking
        r[.picnic] = Routine(title: "Picnic", icon: ("basket", 0), reach: 1.5, room: 1.3, stop: 0.55, act: .eat, lasts: 6.5, things: { _, p in [Piece(id: "blanket", x: -0.35, shade: 0, ground: true), Piece(id: "basket", x: 0.42, y: 0.16, shade: 0.6), Piece(id: "apple", x: 0.16, y: -0.26, shade: 0.3, front: true)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.5; s.puff(.crumb, x: -0.1, z: 0.2, p, 5, up: 0.7, 0.5) } },
            more: { s, p in p.stage > 3 ? [] : [Prop(art: .food(p.food, min(3, p.stage < 3 ? 0 : Int(p.s / 1.8))), pos: CGPoint(x: p.spot.x + p.turn * 0.02 * s.body, y: p.spot.y + 0.14 * s.body), size: CGSize(width: 0.42 * s.body, height: 0.42 * s.body), layer: .front, alpha: min(1, p.t * 4))] })
        r[.teaParty] = Routine(title: "Tea party", icon: ("tea", 0), reach: 1.7, stop: 0.92, act: .sit, lasts: 7, things: { _, p in [Piece(id: "table"), Piece(id: "tea", z: 0.52, shade: 0)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.35; s.puff(.dust, x: [-0.22, -0.14].randomElement()!, z: 0.76, p, 9, up: 0.45, 1.1) }; if Int(p.s / 2.2) > p.count { p.count += 1; s.hearts(1) } })
        r[.birthday] = Routine(title: "Birthday cake", icon: ("cake", 0), reach: 1.6, stop: 0.95, act: .sit, lasts: 6, hearts: 3, things: { _, p in [Piece(id: "cake", frame: p.stage > 3 ? 5 : p.stage < 3 || p.s < 3 ? 0 : min(5, Int((p.s - 3) / 0.12)))] },
            tick: { s, p, dt in if p.s < 2.8 { if p.timer <= 0 { p.timer = 0.45; s.puff(.note, x: -0.8, z: 1.5, p, 12, up: 0.7, 1); s.sound(.piano, 0.4) } } else if p.count == 0 { p.count = 1; s.restart(.honk) } else if p.count == 1, p.s > 3.7 { p.count = 2; s.confetti(CGPoint(x: p.spot.x, y: p.spot.y + 1.2 * s.body), 26, 2.2); s.go(.dance); for _ in 0..<4 { s.puff(.dust, x: .random(in: -0.1...0.1), z: 0.7, p, 9, up: 0.6, 0.8) } } else if p.count == 2 { s.go(.dance) } })
        r[.pizza] = Routine(title: "Pizza", icon: ("pizza", 1), reach: 1.6, stop: 1.0, act: .eat, lasts: 7.2, things: { _, p in [Piece(id: "pizza", frame: part(p, 6, 7))] },
            tick: { s, p, dt in let n = part(p, 6, 7); if n > p.count { p.count = n; for _ in 0..<3 { s.puff(.crumb, x: -0.4, z: 0.15, p, 5, up: 0.9, 0.5) } } })
        r[.honeyPot] = Routine(title: "Honey and bees", icon: ("honey", 0), reach: 1.6, stop: 0.85, act: .eat, lasts: 7, things: { _, p in [Piece(id: "honey")] + (0..<3).map { n in let a = p.t * (2.1 + 0.3 * Double(n)) + Double(n) * 2.1; return Piece(id: "bee", frame: Int(p.t * 22 + Double(n)) % 2, turn: -a - .pi / 2, size: 1.2, shade: 0.25).at(cos(a) * 0.85 - 0.3, sin(a) * 0.55, 0.95 + 0.14 * sin(p.t * 5 + Double(n))) } })
        r[.apples] = Routine(title: "Apple tree", icon: ("appletree", 0), reach: 1.8, room: 1, stop: 0.72, act: .idle, lasts: 6.6, things: { _, p in
            let hit = p.stage == 3 ? p.s : 0; return [Piece(id: "appletree", angle: hit > 0.6 && hit < 1.4 ? 0.035 * sin(hit * 40) * (1.4 - hit) : 0)] + (0..<3).compactMap { n in let k = hit - 0.75 - Double(n) * 0.16; let fall = k <= 0 ? 0 : min(1, k * k * 5); let eaten = p.stage > 3 || hit > 2.4 + Double(n) * 1.3; return k <= 0 || eaten ? nil : Piece(id: "apple", x: [-0.52, -0.40, -0.62][n], y: [-0.10, -0.30, 0.10][n], z: 1.3 * (1 - fall), size: 1.2, shade: 0.35, front: n == 1) } },
            tick: { s, p, dt in if p.count == 0, p.s > 0.5 { p.count = 1; s.restart(.honk); for _ in 0..<5 { s.puff(.leaf, x: .random(in: -0.5...0.4), z: 1.3, p, 10, up: -0.5, 1.3, spin: 3) } } else if p.s > 1.9, p.s < 6.2 { s.go(.eat); if p.timer <= 0 { p.timer = 0.4; s.puff(.crumb, x: -0.5, z: 0.15, p, 5, up: 0.8, 0.5) } } })
        // Quiet things
        r[.reading] = Routine(title: "Good book", icon: ("book", 0), reach: 1.3, stop: 0.60, act: .sit, lasts: 8, things: { _, p in [Piece(id: "lamp", x: 0.35, y: 0.42, shade: 0.5, front: false), Piece(id: "books", x: 0.52, y: -0.02, shade: 0.5), Piece(id: "book", x: -0.02, y: -0.06, z: 0.02, shade: 0.7, front: true)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.9; s.puff([.sparkle, .star, .heart, .flower, .leaf].randomElement()!, x: .random(in: -0.1...0.1), z: 0.3, p, 11, up: 0.8, 1.5) } },
            more: { s, p in [Prop(art: .glow, pos: p.spot, size: CGSize(width: 2.6 * s.body, height: 2.6 * s.body), layer: .ground, alpha: 0.6 * p.shown * min(1, p.t), flat: true)] })
        r[.stargazing] = Routine(title: "Stargazing", icon: ("telescope", 0), reach: 1.4, stop: 0.72, act: .sit, lasts: 8, things: { _, p in [Piece(id: "telescope", front: false)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.28; s.puff(Bool.random() ? .sparkle : .star, x: .random(in: -1.3...1.6), z: .random(in: 1.9...2.6), p, .random(in: 6...12), up: 0, 1.2) }; if Int(p.s / 2.4) > p.count { p.count += 1; s.comet(CGPoint(x: p.spot.x - p.turn * 1.2 * s.body, y: p.spot.y + 2.7 * s.body), p.turn) } })
        r[.beachDay] = Routine(title: "Beach day", icon: ("parasol", 0), reach: 1.6, room: 1.1, seat: (-0.12, 0.10), act: .sleep, lasts: 7.5, face: 0.4, things: { _, p in [Piece(id: "parasol", x: 0.42, y: 0.42, shade: 1.3, front: false), Piece(id: "lounger", front: false)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 1.1; s.puff(.zed, x: 0.1, z: 1.2, p, 13, up: 0.5, 1.5) } })
        r[.crystalBall] = Routine(title: "Crystal ball", icon: ("crystalball", 0), reach: 1.6, stop: 0.76, lasts: 7, things: { _, p in [Piece(id: "mystictable"), Piece(id: "crystalball", z: 0.52, frame: p.stage == 3 ? Int(p.s / 1.7) % 4 : 0, shade: 0)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.24; let n = Int(p.s / 1.7) % 4; s.puff([.sparkle, .heart, .star, .coin][n], x: .random(in: -0.25...0.25), z: 1.0, p, 11, up: 0.75, 1.1) } })
        r[.wishingWell] = Routine(title: "Wishing well", icon: ("well", 0), reach: 1.8, stop: 1.0, act: .idle, lasts: 4.6, hearts: 3, things: { _, p in [Piece(id: "well")] },
            tick: { s, p, dt in if p.count == 0, p.s > 0.5 { p.count = 1; s.restart(.hop) }; if p.s > 1, p.count == 1 { s.go(.sit); if p.s > 1.35 { p.count = 2; s.splash(CGPoint(x: p.spot.x, y: p.spot.y + 0.4 * s.body), 5, 0.6) } }; if p.count == 2, p.timer <= 0 { p.timer = 0.14; s.puff([.sparkle, .star].randomElement()!, x: .random(in: -0.35...0.35), z: 0.55, p, 11, up: 1.2, 1.1) } },
            more: { s, p in guard p.stage == 3, p.s > 0.5, p.s < 1.35 else { return [] }; let k = (p.s - 0.5) / 0.85, from = CGPoint(x: p.spot.x - p.turn * 0.85 * s.body, y: p.spot.y + 0.7 * s.body); return [Prop(art: .coin, pos: CGPoint(x: from.x + p.turn * 0.85 * s.body * k, y: from.y - 0.22 * s.body * k + arc(k, 0.9) * s.body), size: CGSize(width: 0.17 * s.body, height: 0.17 * s.body), layer: .front, sx: cos(k * 22))] })
        // Screens
        r[.arcade] = Routine(title: "Arcade", icon: ("arcade", 1), reach: 1.6, stop: 0.78, things: { _, p in [Piece(id: "arcade", frame: Int(p.t * 4) % 12, turn: -0.7)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.45; s.puff([.coin, .star, .bolt, .heart].randomElement()!, x: -0.2, z: 1.35, p, 11, up: 0.9, 0.9) } })
        r[.movieNight] = Routine(title: "Movie night", icon: ("tv", 0), reach: 1.9, stop: 1.25, act: .sit, lasts: 8, things: { _, p in [Piece(id: "tv", frame: Int(p.t / 0.8) % 3, turn: -0.8), Piece(id: "popcorn", x: -0.80, y: -0.22, shade: 0.4, front: true)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.42; s.puff(.popcorn, x: -0.80, z: 0.15, p, 7, up: 1.9, 0.7, gravity: 5, spin: 5) }; if Int(p.s / 2.6) > p.count { p.count += 1; s.hearts(1) } })
        r[.laptop] = Routine(title: "Laptop", icon: ("desk", 0), reach: 1.6, seat: (-0.72, 0.10), lasts: 7.5, things: { _, p in [Piece(id: "desk", turn: -0.3), Piece(id: "stool", x: -0.72, shade: 0.6, front: false)] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.6; s.puff([.sparkle, .bolt, .smiley, .note].randomElement()!, x: 0.12, z: 0.95, p, 11, up: 0.8, 1) } })
        // Games
        r[.jumpRope] = Routine(title: "Jump rope", icon: ("rope", 0), reach: 0.9, stop: 0.9, act: .hop, lasts: 6.2, face: 1.2, things: { _, _ in [] },
            tick: { s, p, dt in let k = (p.s / 0.52).truncatingRemainder(dividingBy: 1); s.go(.hop); s.hop = arc(k, 0.26); p.spin = k; let n = Int(p.s / 0.52); if n > p.count { p.count = n; s.puff(.dust, x: -0.9, z: 0.05, p, 12, up: 0.2, 0.35) } },
            more: { s, p in
                guard p.stage == 3 else { return [] }; let b = s.body, a = (p.spin + 0.5) * tau, up = -cos(a), near = sin(a) > 0
                let swing: Double = up * 0.92 * b - sin(a) * 0.30 * b, mid = CGPoint(x: s.root.x, y: s.root.y + 0.72 * b)
                func at(_ n: Int) -> CGPoint { let k: Double = Double(n) / 12 * Double.pi; let x: Double = mid.x + cos(k) * 0.62 * b; return CGPoint(x: x, y: mid.y + sin(k) * swing) }
                let layer: Prop.Layer = near ? .front : .back; return (0..<12).map { n -> Prop in s.line(at(n), at(n + 1), .band(0), 0.05, layer) } })
        r[.hulaHoop] = Routine(title: "Hula hoop", icon: ("hoop", 0), reach: 0.9, stop: 0.9, act: .dance, lasts: 6.4, face: 1.2, things: { _, _ in [] },
            tick: { s, p, dt in if p.timer <= 0 { p.timer = 0.5; s.puff([.note, .star].randomElement()!, x: -0.9 + .random(in: -0.6...0.6), z: 1.3, p, 11, up: 0.6, 0.9) } },
            more: { s, p in
                guard p.stage == 3 else { return [] }; let b = s.body, turn = p.s * 8, waist: Double = 0.62 + 0.05 * sin(p.s * 3), c = CGPoint(x: s.root.x + cos(turn) * 0.10 * b, y: s.root.y + waist * b)
                func at(_ n: Int) -> CGPoint { let k: Double = Double(n) / 24 * tau; let x: Double = c.x + cos(k) * 0.72 * b; let y: Double = c.y + sin(k) * 0.40 * b; return CGPoint(x: x, y: y + 0.07 * b * cos(k - turn)) }
                return (0..<24).map { n -> Prop in let art = PropArt.band(n % 4 < 2 ? 1 : 2), layer: Prop.Layer = n < 12 ? .back : .front; return s.line(at(n), at(n + 1), art, 0.075, layer) } })
        r[.juggling] = Routine(title: "Juggling", icon: ("balls", 0), reach: 0.9, stop: 0.9, act: .play, lasts: 6.4, face: 1.2, things: { _, _ in [] },
            more: { s, p in
                guard p.stage == 3 else { return [] }; let b = s.body
                return (0..<4).map { n -> Prop in let q: Double = p.s / 1.15 + Double(n) / 4, k = q.truncatingRemainder(dividingBy: 1), d: Double = Int(q) % 2 == 0 ? 1 : -1, w = 0.19 * b; let x: Double = s.root.x + d * (k - 0.5) * 0.95 * b, y: Double = s.root.y + (0.75 + arc(k, 1.35)) * b; return Prop(art: .paint(n), pos: CGPoint(x: x, y: y), size: CGSize(width: w, height: w), layer: .front) } })
        r[.soccer] = Routine(title: "Soccer", icon: ("soccer", 0), reach: 2.7, room: 1, stop: 2.1, act: .idle, lasts: 6.9, hearts: 3, things: { _, p in
            let t = p.stage == 3 ? p.s.truncatingRemainder(dividingBy: 2.3) : 0, k = p.stage > 3 ? 1 : max(0, min(1, (t - 0.55) / 0.55)); return [Piece(id: "goal", front: false), Piece(id: "soccer", x: -1.55 + 1.75 * k, y: 0.22 * k * sin(Double(p.count) * 2.4), z: arc(k, 0.55), angle: -k * 9 * p.turn, shade: 0.4, front: true)] },
            tick: { s, p, dt in let n = Int(p.s / 2.3), t = p.s.truncatingRemainder(dividingBy: 2.3); if t < 0.5 { p.count = n } else if p.vz <= Double(n), n < 3 { p.vz = Double(n) + 1; s.restart(.peck) } else if t > 1.1, p.z <= Double(n), n < 3 { p.z = Double(n) + 1; s.confetti(CGPoint(x: p.spot.x, y: p.spot.y + 0.7 * s.body), 10, 1.4); s.restart(.hop) } else if s.action == .hop { s.hop = arc(s.time / 0.5, 0.3); if s.time > 0.5 { s.hop = 0; s.go(.idle) } } })
        r[.basketball] = Routine(title: "Basketball", icon: ("hoopstand", 0), reach: 2.3, room: 0.9, stop: 1.65, act: .idle, lasts: 6.9, hearts: 3, things: { _, p in
            let t = p.stage == 3 ? p.s.truncatingRemainder(dividingBy: 2.3) : 0, k = max(0, min(1, (t - 0.5) / 0.7)), d = max(0, t - 1.2); return [Piece(id: "hoopstand", front: false), Piece(id: "basketball", x: p.stage > 3 ? -0.3 : -1.28 + 1.12 * k - 0.35 * d, y: -0.02, z: p.stage > 3 ? 0 : t < 0.5 ? abs(sin(t * 12)) * 0.4 : t < 1.2 ? 0.4 + 0.94 * k + arc(k, 0.75) : abs(cos(min(d * 3, 4.71))) * 1.34 * exp(-d * 1.2), angle: -t * 5 * p.turn, shade: 0.4, front: true)] },
            tick: { s, p, dt in let n = Int(p.s / 2.3), t = p.s.truncatingRemainder(dividingBy: 2.3); if t > 0.45, p.vz <= Double(n), n < 3 { p.vz = Double(n) + 1; s.restart(.hop) } else if s.action == .hop { s.hop = arc(s.time / 0.5, 0.35); if s.time > 0.5 { s.hop = 0; s.go(.idle) } }; if t > 1.2, p.z <= Double(n), n < 3 { p.z = Double(n) + 1; for _ in 0..<4 { s.puff(.star, x: -0.16 + .random(in: -0.2...0.2), z: 1.3, p, 11, up: 0.8, 0.7) } } })
        r[.bowling] = Routine(title: "Bowling", icon: ("pin", 0), reach: 2.9, room: 1, stop: 2.3, act: .idle, lasts: 4.4, hearts: 3, things: { _, p in
            let t = p.stage == 3 ? p.s : p.stage > 3 ? 9 : 0, k = max(0, min(1.35, (t - 0.55) / 1.0)); let pins = [(-0.25, 0.0), (0.0, 0.17), (0.0, -0.17), (0.25, 0.34), (0.25, 0.0), (0.25, -0.34)]
            return pins.enumerated().map { n, q in let hit = max(0, t - 1.45 - q.0 * 0.35), f = min(1, hit * 3.2); return Piece(id: "pin", x: q.0 + f * (0.12 + 0.09 * Double(n % 3)), y: q.1 * (1 + 0.7 * f), z: hit > 0 ? arc(f, 0.30) : 0, angle: -f * (1.45 + 0.1 * Double(n % 2)) * p.turn * (n % 3 == 0 ? -1 : 1), shade: 0.25, front: q.1 < 0) } + (k < 1.35 ? [Piece(id: "bowling", x: -1.95 + 2.3 * k, angle: -k * 14 * p.turn, shade: 0.4, front: true)] : []) },
            tick: { s, p, dt in if p.count == 0, p.s > 0.45 { p.count = 1; s.restart(.peck) }; if p.count == 1, p.s > 1.4 { p.count = 2; s.sound(.clank, 0.5); for _ in 0..<4 { s.puff(.star, x: .random(in: -0.3...0.3), z: 0.5, p, 11, up: 0.8, 0.6) }; s.go(.dance) } })
        let lies = Double.pi * 2 / 3      // feet towards you, head by the rack
        r[.weights] = Routine(title: "Bench press", icon: ("bench", 1), reach: 1.7, room: 1.3, seat: (0, 0.26), act: .play, lasts: Press.lasts, face: lies, things: { _, p in
            let b = Press(p.stage == 3 ? p.s : 0); return [Piece(id: "bench", turn: lies, shade: 1.3, front: false), Piece(id: "barbell", turn: lies, shade: 0, front: p.stage == 3).at(cos(lies) * b.along, -sin(lies) * b.along, b.high * cos(Double(GooseRig.tilt)))] },
            tick: { s, p, dt in let b = Press(p.s); s.go(.play); if b.strain > 0, p.timer <= 0 { p.timer = 0.3; s.puff(.drop, x: .random(in: -0.1...0.5), z: 1.3, p, 7, up: 0.5, 0.5) }
                if p.count == 0, p.s > 0.8 { p.count = 1; s.sound(.clank, 0.35) }; if p.count == 1, p.s > 6.6 { p.count = 2; s.sound(.clank, 0.5) } })
        r[.paperPlane] = Routine(title: "Paper plane", icon: ("paperplane", 0), reach: 1.2, room: 1.3, stop: 0.9, act: .idle, lasts: 7.4, face: 0.5, things: { _, p in
            guard p.stage == 3 else { return [] }; let a = p.s * 1.9 - .pi / 2; return [Piece(id: "paperplane", turn: -a - .pi / 2, size: 1.25, shade: 0.3).at(-0.9 + cos(a) * 1.35, sin(a) * 1.0, 1.25 + 0.3 * sin(p.s * 1.3) - (p.s > 6.6 ? (p.s - 6.6) * 1.4 : 0))] },
            tick: { s, p, dt in let a = p.s * 1.9 - .pi / 2; s.heading = a; if Int(p.s / 1.8) > p.count { p.count += 1; s.restart(.hop) }; if s.action == .hop { s.hop = arc(s.time / 0.45, 0.3); if s.time > 0.45 { s.hop = 0; s.go(.idle) } } })
        r[.toyTrain] = Routine(title: "Toy train", icon: ("toytrain", 0), reach: 0.9, room: 1.4, stop: 0.9, act: .sit, lasts: 8, things: { _, p in
            let g = min(1, p.t / 0.5), a = p.s * 1.7 * (p.stage == 3 ? 1 : 0); return [Piece(id: "track", x: -0.9, size: g, shade: 0, ground: true)] + (0..<3).map { n in let b = -(a - Double(n) * 0.42); return Piece(id: n == 0 ? "toytrain" : "wagon", turn: b - .pi / 2 + (p.turn < 0 ? .pi : 0), shade: 0.3).ring(-0.9, b, 1.05, p.turn) } },
            tick: { s, p, dt in s.heading = -p.s * 1.7; if p.timer <= 0 { p.timer = 0.3; let b = -p.s * 1.7; s.add(Particle(stamp: .dust, pos: CGPoint(x: s.root.x + cos(b) * 1.05 * s.body, y: s.root.y + sin(b) * 1.05 * s.body * s.flatten + 0.45 * s.body), vel: CGVector(dx: 0, dy: 0.5 * s.body), size: CGSize(width: 0.16 * s.body, height: 0.16 * s.body), grow: 0.8, life: 0.9)) } })
        r[.toyRocket] = Routine(title: "Rocket launch", icon: ("toyrocket", 0), reach: 2.0, room: 0.9, stop: 1.35, act: .idle, lasts: 5.6, hearts: 3, things: { _, p in
            let t = p.stage == 3 ? p.s : p.stage > 3 ? 9 : 0, up = t < 2 ? 0 : pow(t - 2, 2) * 2.6; return [Piece(id: "pad")] + (up < 5.2 ? [Piece(id: "toyrocket", x: t > 1 && t < 2 ? 0.012 * sin(t * 70) : 0, z: 0.07 + up, shade: max(0, 0.6 - up), front: true)] : []) },
            tick: { s, p, dt in if p.s > 1, p.s < 3.2, p.timer <= 0 { p.timer = 0.03; let z = p.s < 2 ? 0 : pow(p.s - 2, 2) * 2.6; s.puff(.flame, x: .random(in: -0.08...0.08), z: z + 0.12, p, 16, up: -1.2, 0.35); if p.s < 2.5 { s.puff(.cloud, x: .random(in: -0.5...0.5), z: 0.1, p, 20, up: 0.2, 0.9) } }
                if p.count == 0, p.s > 2 { p.count = 1; s.sound(.launch, 0.5); s.go(.hop) }; if s.action == .hop { s.hop = arc((p.s - 2) / 0.6, 0.35); if p.s > 2.6 { s.hop = 0; s.go(.idle) } }; if p.count == 1, p.s > 3.5 { p.count = 2; s.confetti(CGPoint(x: p.spot.x, y: p.spot.y + 3.2 * s.body), 30, 2.6); s.sound(.pop, 0.6); s.go(.dance) } })
        r[.jackInTheBox] = Routine(title: "Jack-in-the-box", icon: ("jackbox", 1), reach: 1.6, stop: 0.95, act: .play, lasts: 5.4, things: { _, p in
            let out = p.stage > 3 || p.stage == 3 && p.s > 2.6, k = max(0, p.s - 2.6); return [Piece(id: "jackbox", frame: out ? 1 : 0, angle: out ? 0.16 * sin(k * 15) * exp(-k * 1.4) : p.stage == 3 ? 0.02 * sin(p.s * 24) : 0, sy: out && p.stage == 3 ? 1 + 0.18 * cos(k * 13) * exp(-k * 2.2) : 1)] },
            tick: { s, p, dt in if p.s < 2.5 { if p.timer <= 0 { p.timer = 0.36; s.sound(.piano, 0.4); s.puff(.note, x: 0, z: 0.7, p, 11, up: 0.8, 0.8) } } else if p.count == 0, p.s > 2.6 { p.count = 1; s.sound(.pop, 0.8); s.confetti(CGPoint(x: p.spot.x, y: p.spot.y + 0.9 * s.body), 16, 1.8); s.restart(.hop) }; if p.count == 1 { let k = p.s - 2.6; if k < 0.6 { s.go(.hop); s.hop = arc(k / 0.6, 0.6) } else if k < 1.5 { s.hop = 0; s.go(.dizzy) } else { s.go(.dance) } } })
        r[.treasure] = Routine(title: "Treasure hunt", icon: ("chest", 1), reach: 1.7, stop: 0.98, act: .peck, lasts: 6.4, hearts: 3, things: { _, p in
            let t = p.stage == 3 ? p.s : p.stage > 3 ? 9 : 0, up = max(0, min(1, (t - 2.7) / 0.6)); return (t > 2.7 ? [Piece(id: "chest", z: -0.45 + 0.52 * up, frame: t > 4 ? 1 : 0, turn: -0.4, sy: 0.4 + 0.6 * up, shade: 0)] : []) + [Piece(id: "sand", x: t > 2.7 ? 0.10 : 0, y: t > 2.7 ? -0.14 : 0, frame: t < 1 ? 1 : t < 2 ? 2 : 3, shade: 0, front: t > 2.7 ? true : nil)] },
            tick: { s, p, dt in if p.s < 2.6 { if p.timer <= 0 { p.timer = 0.42; s.restart(.peck); for _ in 0..<5 { s.puff(.crumb, x: .random(in: -0.4...0), z: 0.15, p, 6, up: 1.6, 0.6, gravity: 5) } } } else if p.s < 4 { s.go(.idle) } else { if p.count == 0 { p.count = 1; s.restart(.honk) }; if p.timer <= 0 { p.timer = 0.12; s.puff([.coin, .coin, .sparkle].randomElement()!, x: .random(in: -0.1...0.1), z: 0.6, p, 12, up: 2.4, 1.0, gravity: 4, spread: 1) }; if p.s > 5 { s.go(.dance) } } })
        // Things to climb on
        r[.treeSwing] = Routine(title: "Tree swing", icon: ("swing", 0), reach: 2.2, room: 1.3, seat: (-0.80, 0.16), act: .sit, lasts: 7.6, face: 0.25, things: { s, p in
            let k = p.spin; return [Piece(id: "swing", front: false), Piece(id: "seat", x: -0.80 + 1.15 * sin(k), z: 0.36 + 1.15 * (1 - cos(k)), angle: k * p.turn, shade: 0.5, front: false)] },
            tick: { s, p, dt in let grow = min(1, p.s / 2.5) * min(1, max(0, (7.6 - p.s) / 1.4)); p.spin = 0.62 * grow * sin(p.s * 2.9); s.root = CGPoint(x: p.spot.x + p.turn * (-0.80 + 1.15 * sin(p.spin)) * s.body, y: p.spot.y); s.hop = 0.16 + 1.15 * (1 - cos(p.spin)); if p.timer <= 0 { p.timer = 0.8; s.puff(.leaf, x: .random(in: -0.8...0.3), z: 1.7, p, 10, up: -0.5, 1.6, spin: 2) } },
            more: { s, p in let k = p.spin; return [0.0, 1].map { n in let foot = CGPoint(x: p.spot.x + p.turn * (-0.80 + 1.15 * sin(k)) * s.body, y: p.spot.y + (0.36 + 1.15 * (1 - cos(k)) + (n == 0 ? -0.15 : 0.15)) * s.body), top = CGPoint(x: p.spot.x - p.turn * 0.80 * s.body, y: p.spot.y + 1.36 * s.body + (n == 0 ? -0.04 : 0.04) * s.body); return s.line(foot, top, .cord, 0.030, n == 0 ? .front : .back, alpha: p.shown * min(1, p.t * 4)) } })
        r[.rockingHorse] = Routine(title: "Rocking horse", icon: ("rocker", 0), reach: 1.7, room: 1, seat: (-0.05, 0.40), act: .sit, lasts: 6.8, things: { _, p in [Piece(id: "rocker", x: 0.10 * p.spin, angle: -p.spin * p.turn, front: false)] },
            tick: { s, p, dt in p.spin = 0.20 * sin(p.s * 6) * min(1, p.s) * min(1, max(0, 6.8 - p.s)); s.root = CGPoint(x: p.spot.x + p.turn * (-0.05 + 0.32 * p.spin) * s.body, y: p.spot.y); s.hop = 0.40 + 0.10 * p.spin; if p.timer <= 0 { p.timer = 0.55; s.puff([.heart, .star, .note].randomElement()!, x: .random(in: -0.4...0.2), z: 1.7, p, 11, up: 0.6, 0.9) } })
        return addTools(r)
    }

    /// What the newer props bring with them.
    private static func addTools(_ given: [Pastime: Routine]) -> [Pastime: Routine] {
        var r = given
        func arc(_ k: Double, _ h: Double) -> Double { 4 * h * max(0, min(1, k)) * (1 - max(0, min(1, k))) }
        r[.dig] = Routine(title: "Digging", icon: ("dirt", 3), reach: 1.8, stop: 1.0, act: .idle, lasts: 5.8, things: { _, p in let t = p.stage == 3 ? p.s : p.stage > 3 ? 9 : 0; return [Piece(id: "dirt", frame: t < 1.2 ? 1 : t < 2.6 ? 2 : 3, shade: 0)] + (t > 4 ? [Piece(id: "gem", z: 0.35 + arc((t - 4) / 0.7, 0.7) + 0.05 * sin(t * 4), size: 2.2, shade: 0, front: true)] : []) },
            tick: { s, p, dt in if p.s < 3.9 { let n = Int(p.s / 0.75); if n >= p.count { p.count = n + 1; s.restart(.slash); p.timer = 0.17 } else if p.timer <= 0 { p.timer = 9; s.sound(.clank, 0.25); for _ in 0..<7 { s.puff(.crumb, x: .random(in: -0.3...0.2), z: 0.2, p, 6, up: 1.8, 0.6, gravity: 5, spread: 0.7) } } } else { s.go(p.s > 4.6 ? .dance : .idle); if p.count < 90 { p.count = 90; p.timer = 0 }; if p.timer <= 0 { p.timer = 0.16; s.puff(.sparkle, x: .random(in: -0.35...0.35), z: .random(in: 0.4...0.9), p, 11, up: 0.4, 0.6) } } })
        r[.treat] = Routine(title: "Treat", icon: ("cake", 0), reach: 0.9, stop: 0.9, act: .sit, lasts: 6.4, face: 0.7, things: { _, _ in [] },
            tick: { s, p, dt in let k = p.s.truncatingRemainder(dividingBy: 1.5); s.heading = -.pi / 2 + 0.7 * p.turn; s.rig.nibble = Float(k < 0.8 ? sin(k / 0.8 * .pi) : 0); if Int(p.s / 1.5) >= p.count, k > 0.4 { p.count += 1; s.hearts(1); for _ in 0..<3 { s.add(Particle(stamp: .crumb, pos: s.tip, vel: CGVector(dx: .random(in: -0.6...0.6) * s.body, dy: 0.7 * s.body), gravity: 5 * s.body, size: CGSize(width: 0.05 * s.body, height: 0.05 * s.body), life: 0.5)) } } })
        r[.parade] = Routine(title: "Parade", icon: ("pad", 0), reach: 1.3, room: 1.5, stop: 1.1, act: .walk, lasts: 7, things: { _, _ in [] },
            tick: { s, p, dt in
                let w = 1.35 * min(1, p.s * 2) * min(1, max(0.1, 7 - p.s)); if p.count == 0 { p.count = 1; let e = s.onGround(p.spot, s.root); p.spin = atan2(e.dy, e.dx); p.vz = hypot(e.dx, e.dy) }
                p.spin += w * p.turn * dt; let old = s.root; s.root = CGPoint(x: p.spot.x + cos(p.spin) * p.vz, y: p.spot.y + sin(p.spin) * p.vz * s.flatten); s.velocity = CGVector(dx: (s.root.x - old.x) / max(dt, 0.001), dy: (s.root.y - old.y) / s.flatten / max(dt, 0.001))
                s.heading = p.spin + p.turn * .pi / 2; s.go(.walk); if p.timer <= 0 { p.timer = 0.2; let kinds: [String: [Stamp]] = ["bouquet": [.flower, .petal], "heart-balloon": [.heart], "torch": [.flame], "lantern": [.sparkle], "foam-finger": [.star], "pirate-flag": [.bolt, .coin]]
                    s.add(Particle(stamp: (kinds[s.heldID] ?? [.star]).randomElement()!, pos: s.tip, vel: CGVector(dx: .random(in: -0.4...0.4) * s.body, dy: 0.5 * s.body), size: CGSize(width: 0.15 * s.body, height: 0.15 * s.body), life: 1)) }
            })
        r[.snap] = Routine(title: "Snapshots", icon: ("telescope", 0), reach: 1.0, stop: 0.95, act: .shoot, lasts: 6.4, things: { _, _ in [] },
            tick: { s, p, dt in let n = Int(p.s / 1.6), k = p.s.truncatingRemainder(dividingBy: 1.6); s.heading = [-0.4, -2.5, -1.3, -0.9][min(3, n)]; if s.action != .shoot { s.go(.shoot) }; if n >= p.count, k > 0.8 { p.count = n + 1; let flash = s.heldID == "camera"; if flash { s.restart(.shoot) }; s.add(Particle(stamp: flash ? .flash : .sparkle, pos: s.tip, size: CGSize(width: (flash ? 0.7 : 0.3) * s.body, height: (flash ? 0.7 : 0.3) * s.body), life: flash ? 0.13 : 0.7)); s.puff(flash ? .heart : [.star, .flower, .leaf].randomElement()!, x: -0.9 + cos(s.heading) * 0.9, z: 0.9, p, 14, up: 0.5, 1) } })
        r[.doodle] = Routine(title: "Doodle", icon: ("easel", 4), reach: 1.2, room: 1.2, stop: 1.0, act: .walk, lasts: 7.6, hearts: 3, things: { _, _ in [] },
            tick: { s, p, dt in    // walks the outline of a heart, painting it behind
                let k = min(1, p.s / 6.6); func at(_ k: Double) -> CGPoint { let a = k * 2 * .pi; return CGPoint(x: p.spot.x + p.turn * pow(sin(a), 3) * 1.05 * s.body, y: p.spot.y + (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 17 * 1.05 * s.body * s.flatten) }
                if p.count == 0 { p.count = 1; p.from = s.root }; let to = at(k), e = min(1, p.s / 0.5), old = s.root; s.root = CGPoint(x: p.from.x + (to.x - p.from.x) * e, y: p.from.y + (to.y - p.from.y) * e)
                let v = s.onGround(old, s.root); s.velocity = CGVector(dx: v.dx / max(dt, 0.001), dy: v.dy / max(dt, 0.001)); if hypot(v.dx, v.dy) > 0.05 * dt * 60 { s.heading = atan2(v.dy, v.dx) }; s.go(k < 1 ? .walk : .dance)
                if p.s > 0.5, k < 1, p.bits.count < Int(k * 64) { p.bits.append(.init(art: .paint(p.bits.count / 8), pos: s.root, size: 0.26)) } },
            more: { s, p in p.bits.map { Prop(art: $0.art, pos: $0.pos, size: CGSize(width: 0.26 * s.body, height: 0.26 * s.body), layer: .ground, alpha: p.shown, flat: true) } })
        r[.target] = Routine(title: "Target practice", icon: ("target", 0), reach: 2.8, stop: 2.3, act: .shoot, lasts: 6.3, hearts: 3, things: { s, p in
            let t = p.stage == 3 ? p.s : p.stage > 3 ? 6.3 : 0, spins = s.heldID == "boomerang"; var out = [Piece(id: "target", angle: { let k = t.truncatingRemainder(dividingBy: 2) - 1; return t > 0 && k > 0 && p.stage == 3 ? 0.10 * sin(k * 30) * exp(-k * 6) : 0 }())]
            for n in 0..<3 { let k = (t - Double(n) * 2 - 0.55) / 0.45; guard k > 0 else { continue }; let y = [0.02, -0.10, 0.09][n], z = [0.80, 0.70, 0.90][n]
                if spins { let q = k * 0.45; if q < 1.3 { let a = q / 1.3 * 2 * .pi; out.append(Piece(id: "boomerang", x: -1.9 + 1.85 * (1 - cos(a)) / 2, y: 0.55 * sin(a), z: 0.7 + 0.12 * sin(a), turn: q * 26, size: 1.3, shade: 0.3, front: true)) } }
                else { out.append(Piece(id: "arrow", x: k < 1 ? -1.75 + 1.45 * k : -0.30, y: y * min(1, k), z: 0.6 + (z - 0.6) * min(1, k), size: 1.1, shade: 0, front: true)) } }
            return out },
            tick: { s, p, dt in let n = Int(p.s / 2), k = p.s.truncatingRemainder(dividingBy: 2), spins = s.heldID == "boomerang"; s.rig.emptyHanded = spins && k > 0.55 && k < 1.12 + 0.72 && n < 3; if n >= p.count, k > 0.5, n < 3 { p.count = n + 1; s.restart(spins ? .slash : .shoot) }; if p.vz <= Double(n), k > (spins ? 1.15 : 1.0), n < 3 { p.vz = Double(n) + 1; s.sound(.clank, 0.3); for _ in 0..<4 { s.puff(.star, x: -0.1 + .random(in: -0.2...0.2), z: 0.85, p, 11, up: 0.7, 0.6) } }; if s.action == .slash, s.time > 0.7 { s.go(.idle) } })
        r[.netting] = Routine(title: "Butterfly net", icon: ("bee", 0), reach: 1.7, stop: 1.35, act: .idle, lasts: 6.2, hearts: 3, things: { _, _ in [] },
            tick: { s, p, dt in let n = Int(p.s / 1.5), k = p.s.truncatingRemainder(dividingBy: 1.5); if n >= p.count, k > 0.6, n < 3 { p.count = n + 1; s.restart(.slash) }; if s.action == .slash, s.time > 0.7 { s.go(.idle) }; if n == 2, k > 0.75, p.vz == 0 { p.vz = 1; for _ in 0..<5 { s.puff(.sparkle, x: -0.35 + .random(in: -0.3...0.3), z: 0.6, p, 13, up: 0.7, 0.7) } }; if p.s > 4.8 { s.go(.dance) } },
            more: { s, p in
                let caught = p.stage == 3 && p.s > 3.75 && p.s < 4.8, dodge = p.stage == 3 ? 0.5 * abs(sin(min(p.s, 3.0) / 1.5 * .pi)) : 0, away = p.stage > 3 ? p.s * 1.6 : max(0, p.s - 4.8) * 1.2 * (p.stage == 3 ? 1 : 0); if caught { return [] }
                let c = CGPoint(x: p.spot.x + p.turn * (-0.35 + 0.15 * sin(p.t * 2.3)) * s.body, y: p.spot.y + (0.55 + dodge + away + 0.08 * sin(p.t * 5)) * s.body), flap = 0.58 + 0.42 * sin(p.t * 26), w = 0.33 * s.body, a = p.shown * min(1, p.t * 3)
                return [1.0, -1].map { Prop(art: .wing, pos: CGPoint(x: c.x + $0 * w * flap / 2, y: c.y), size: CGSize(width: w, height: w * 1.15), layer: .front, angle: $0 * 0.15, sx: $0 * flap, alpha: a) } + [Prop(art: .bug, pos: c, size: CGSize(width: 0.30 * s.body, height: 0.30 * s.body), layer: .front, alpha: a)] })
        return r
    }
}
extension Routine.Piece {
    func at(_ x: Double, _ y: Double, _ z: Double) -> Self { var p = self; p.x = x; p.y = y * GooseRig.ground; p.z = z; return p }
    /// On a circle round (x, 0), `a` from the right of the screen whichever side the spot is on.
    func ring(_ x: Double, _ a: Double, _ r: Double, _ turn: Double) -> Self { at(x + cos(a) * r * turn, sin(a) * r, 0) }
}

extension Scene {
    /// Where its hand is.
    var palm: CGPoint { let p = rig.palm, k = height / Double(GooseRig.canvas); return CGPoint(x: root.x + Double(p.x) * k, y: root.y + Double(p.y) * k) }
    /// What it is holding.
    var heldID: String { accessories.first { Gear.find($0.id)?.place == .hand }?.id ?? "" }

    func puff(_ s: Stamp, x: Double, z: Double, _ p: Play, _ size: Double, up: Double, _ life: Double, gravity: Double = 0, spin: Double = 0, spread: Double = 0.25) {
        let g = tall / 104; add(Particle(stamp: s, pos: CGPoint(x: p.spot.x + p.turn * x * body, y: p.spot.y + z * body), vel: CGVector(dx: .random(in: -spread...spread) * body, dy: up * body * .random(in: 0.8...1.2)), gravity: gravity * body, angle: spin == 0 ? 0 : .random(in: 0...6), spin: spin == 0 ? 0 : .random(in: -spin...spin), size: CGSize(width: size * g, height: size * g), grow: s == .dust || s == .cloud ? 0.8 : 0, life: life))
    }
    func comet(_ at: CGPoint, _ way: Double) { for n in 0..<9 { let k = Double(n) / 9; add(Particle(stamp: n == 0 ? .star : .sparkle, pos: CGPoint(x: at.x - way * k * 0.5 * body, y: at.y + k * 0.24 * body), vel: CGVector(dx: way * 3.2 * body, dy: -1.5 * body), size: CGSize(width: (0.17 - 0.12 * k) * body, height: (0.17 - 0.12 * k) * body), alpha: 1 - k * 0.7, life: 0.8)) } }
    func line(_ a: CGPoint, _ b: CGPoint, _ art: PropArt, _ w: Double, _ layer: Prop.Layer, alpha: Double = 1) -> Prop {
        Prop(art: art, pos: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2), size: CGSize(width: hypot(b.x - a.x, b.y - a.y) + w * body * 0.7, height: w * body), layer: layer, angle: atan2(b.y - a.y, b.x - a.x), alpha: alpha)
    }
    /// The picture of one 3D thing, standing where it should.
    func piece(_ p: Play, _ q: Routine.Piece, at spot: CGPoint? = nil, x: Double? = nil) -> Prop? {
        let way = (p.turn > 0 ? 0 : Double.pi) + q.turn * (p.turn > 0 ? 1 : -1), n = Int((way / (2 * .pi) * Double(Stage.turns)).rounded()), turn = (n % Stage.turns + Stage.turns) % Stage.turns
        let art = PropArt.stage(q.id, q.frame, turn); guard let across = Stage.picture(q.id, q.frame, turn)?.across else { return nil }
        let b = body, s = across * b * q.size, foot = CGPoint(x: (spot ?? p.spot).x + p.turn * (x ?? q.x) * b, y: (spot ?? p.spot).y + q.y * b), lift = across * (0.5 + Double(GooseRig.bottom / GooseRig.canvas)) * q.size * q.sy
        let pop = min(1, p.t / 0.45) - 1, grow = 1 + 2.4 * pop * pop * pop + 1.4 * pop * pop
        let front = q.front ?? (foot.y <= root.y)
        // It leans about its foot
        let up = lift * b * grow; return Prop(art: art, pos: CGPoint(x: foot.x - sin(q.angle) * up, y: foot.y + q.z * b + cos(q.angle) * up), size: CGSize(width: s, height: s), layer: q.ground ? .ground : front ? .front : .back, angle: q.angle, sx: q.sx * grow, sy: q.sy * grow, alpha: q.alpha * p.shown * min(1, p.t / 0.15))
    }

    func routine(_ p: inout Play, _ dt: Double) -> Bool {
        guard let r = Routine.all[p.kind] else { return true }
        let side = p.turn > 0 ? -r.face : .pi + r.face, at = r.seat.map { CGPoint(x: p.spot.x + p.turn * $0.x * body, y: p.spot.y) }
        func leap(_ a: CGPoint, _ b: CGPoint, _ k: Double, _ from: Double, _ to: Double) {
            let e = max(0, min(1, k)), m = e * e * (3 - 2 * e); root = CGPoint(x: a.x + (b.x - a.x) * m, y: a.y + (b.y - a.y) * m); hop = from + (to - from) * m + 4 * 0.42 * e * (1 - e); velocity = .zero; go(.hop)
        }
        switch p.stage {
        case 0: face(p.spot); if p.s > 0.7 { p.reach = r.stop; if r.act == .eat, rig.necked { p.reach = Double(rig.mealAhead(0.30)) + min(0.45, r.stop * 0.4) }; p.next() }
        case 1:
            // Up to it from its own side, so it is seen in profile
            let to = CGPoint(x: p.spot.x - p.turn * (at == nil ? p.reach : -(r.seat!.x) + 0.55) * body, y: p.spot.y - 0.02 * body)
            if p.kind == .piano, p.s < 5, root.x > p.spot.x - 0.95 * body {      // round the piano, not through it
                _ = drive(CGPoint(x: p.spot.x - 1.5 * body, y: p.spot.y + (root.y >= p.spot.y ? 1.15 : -1.15) * body * flatten), dt, speed: 250, stop: 0); p.count = 1
            } else if drive(to, dt, speed: 250, stop: 0) || p.s > (p.kind == .piano ? 6 : 3.2) { p.from = root; p.next() }
        case 2:
            if let at { heading = side; leap(p.from, at, p.s / 0.45, 0, r.seat!.z); if p.s >= 0.45 { p.next(); p.count = 0; go(r.act) } } else { heading = side; if p.s > 0.25 { p.next(); p.count = 0; restart(r.act) } }
        case 3:
            velocity = .zero; heading = side; if at == nil { if r.act == .eat, !licks { meal(p.spot, near: rig.necked ? min(0.45, r.stop * 0.4) : max(0.1, min(0.45, r.stop * 0.4, r.stop - Double(rig.noseAhead) + 0.06)), up: 0.30) } else { focus = CGPoint(x: p.spot.x - p.turn * min(0.45, r.stop * 0.4) * body, y: p.spot.y + 0.12 * body) } }; if let at { root = at; hop = r.seat!.z }
            if [.play, .sit, .eat, .dance, .sleep].contains(r.act), !busy, r.act != action, action == .idle || action == .hop, at != nil || hop == 0 { go(r.act) }
            r.tick(self, &p, dt); facing = cos(heading) > 0 ? 1 : -1
            if p.s > r.lasts { rig.carrying = false; rig.emptyHanded = false; rig.nibble = 0; focus = nil; velocity = .zero; if at == nil { hop = 0 }; p.next(); p.count = 0; p.vel.dx = at == nil ? 0 : 1; p.vel.dy = hop }
        default:
            if let at, p.s < 0.45, p.vel.dx > 0 { heading = side; leap(at, CGPoint(x: at.x, y: at.y - 0.55 * body), p.s / 0.45, p.vel.dy, 0); return false }
            hop = 0; let s = p.s - (at == nil ? 0 : 0.45); go(.idle); velocity = .zero; heading = -.pi / 2 + 0.5 * p.turn
            if s > 0.2, p.count < 99 { p.count = 99; hearts(r.hearts) }
            p.shown = max(0, min(1, (1.7 - s) / 0.35)); return s > 1.7
        }
        return false
    }
    func drawRoutine(_ p: Play) -> [Prop] {
        guard let r = Routine.all[p.kind] else { return [] }
        var out: [Prop] = []
        for q in r.things(self, p) {
            if q.shade > 0 { let w = q.shade * 1.25 * body; out.append(Prop(art: .shadow, pos: CGPoint(x: p.spot.x + p.turn * q.x * body, y: p.spot.y + q.y * body), size: CGSize(width: w, height: w), layer: .ground, alpha: p.shown * min(1, p.t / 0.3) * max(0.2, 1 - q.z / 3), flat: true)) }
            if let d = piece(p, q) { out.append(d) }
        }
        return out + r.more(self, p)
    }
}
