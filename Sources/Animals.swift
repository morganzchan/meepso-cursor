import simd

/// An animal made from lists: a round-headed body on two or four legs, plus ears, nose, tail and markings. Drawn by AnimalShader.
/// Colors: 0 coat, 1 pale parts, 2 second color, 3 nose or beak, 4 inside the ears and cheeks, 5 dark, 6 spare. Each coat option gives the first five.
struct Animal {
    let id: String, name: String, four: Bool, word: String, foot: Footprints
    var head: Float = 1.2, skull = SIMD3<Float>(1, 1, 1)                                     // how big, and its proportions
    var eye = SIMD4<Float>(0.80, -0.02, 0.185, 0.235), eyeColor = 0x3A1520, wide = false       // round, up, width, height; wide: white all round
    var mouth = SIMD4<Float>(-0.100, 0.20, 0.050, 1), tip = SIMD2<Float>(0.42, -0.10)          // 1 a cat's, 2 a smile, 3 a sad one with tears, 0 none
    var body = SIMD3<Float>(0.335, 0.350, 0.325), melt: Float = 0.10, long: Float = 0.80, sink: Float = 0.17, leg: Float = 1
    var sock: (color: Int, high: Float) = (0, 0), arm = 0, flipper = false, foot2 = 0, blush: Float = 0.75, flies = false
    /// Never on the ground: it swims through the air, lying level, with no legs. `poise` is how far its head is ahead of and above its middle; `fluke` moves with the end of its tail.
    /// How it stands: on its toes like a cat, flat on its feet like a bear, on hooves, on pillars like an elephant, or low down with its legs out to the sides: thin ones with long fingers, or a turtle's stout ones with claws.
    enum Stance: Int { case toes, flat, hoof, pillar, sprawl, shell }
    var stance = Stance.flat, tall: Float = 0      // and how much further its body is off the ground
    var low: Bool { stance == .sprawl || stance == .shell }
    var fights = false     // on two legs, all one piece from head to bottom, and on a click it stamps on the dot or punches it
    var berry = false      // round like a strawberry rather than long like a banana
    var loaf = false       // head and body all one round loaf, on four stubs
    var neck = SIMD2<Float>()        // how much further ahead and up its head is held
    var hops = false       // gets about in jumps, like Froggo
    var swims = false, poise = SIMD2<Float>(0.44, 0.05), fluke: [Solid] = []
    /// Thickness at the root and tip, how much bushier in the middle, length, how far it curls up, its second color, stripes a joint, where that starts (0 to 8).
    /// For a swimmer, `stripes` is how far apart the spots on its skin are.
    var tail: (root: Float, tip: Float, bush: Float, long: Float, rise: Float, color: Int, stripes: Float, from: Float)?
    var face: [Solid] = [], on: [Solid] = [], mask: [Solid] = [], jaw: [Solid] = []            // on the head: part of it, stuck to it, painted on it, the lower beak
    var hump: [Solid] = [], pack: [Solid] = [], marks: [Solid] = []                            // the same for the body
    var extra = [0x3A2030, 0xFFFFFF]
    var coats: [(String, [Int])] = []
    /// Coats copied from photos: painted by `meepso` in AnimalShader instead of with the usual markings.
    var portraits: [Int] = []
    var portrait: Int? { portraits.first }
    /// Itself, in that coat.
    func dressed(_ coat: Int) -> Animal { portraits.contains(coat) ? meepso : self }

    /// What `meepso` is built on, a big doodle on long legs: a curly coat, a domed head, long wavy ears, a bearded muzzle and a plume of a tail. His curls, plume and green collar are in AnimalShader.
    /// His last colors: 5 dark, 6 collar, 7 buckle, 8 its ring.
    private var doodle: Animal {
        var a = self; a.mask = []; a.marks = []; a.sock = (0, 0); a.blush = 0; a.extra = [0x3A2030, 0x7E8B58, 0x26252B, 0xE2B64C]; a.eyeColor = 0x20130F; a.eye = [0.57, 0.05, 0.158, 0.172]
        a.tall = 0.37; a.long = 1.0; a.body = [0.53, 0.270, 0.235]; a.leg = 1.10; a.head = 0.92; a.skull = [0.93, 0.98, 0.98]; a.neck = [0.12, 0.09]; a.tip = [0.565, -0.085]; a.mouth = [-0.190, 0.36, 0.058, 1]
        // A puff of curls on top, hanging a little over his brow, then a deep square muzzle with a beard all round it
        a.face = [ball(-0.02, 0.125, 0, 0.310, 0.245, 0.290, 0).melt(0.05), ball(0.17, 0.165, 0.10, 0.130, 0.095, 0.125, 0).melt(0.06).both, rod(0.24, -0.080, 0, 0.375, -0.090, 0, 0.175, 0.165, 0).melt(0.06), ball(0.33, -0.150, 0.075, 0.170, 0.135, 0.120, 0).melt(0.05).both, ball(0.29, -0.235, 0, 0.140, 0.100, 0.135, 0).melt(0.06)]
        // Long ears from the sides of the crown, wider and wavier toward the end
        a.face += [ball(-0.03, 0.120, 0.270, 0.095, 0.080, 0.075, 2).both, rod(-0.03, 0.080, 0.315, -0.05, -0.100, 0.365, 0.080, 0.095, 2).melt(0.06).both, ball(-0.03, -0.215, 0.375, 0.110, 0.115, 0.080, 2).melt(0.06).both, ball(-0.10, -0.165, 0.360, 0.080, 0.110, 0.070, 2).melt(0.05).both]
        a.on = [ball(0.535, -0.035, 0, 0.052, 0.058, 0.082, 3)]; a.jaw = [ball(0.205, -0.165, 0, 0.036, 0.068, 0.044, 4)]
        a.tail = (0.055, 0.075, 0.075, 0.98, 2.7, 0, 0, 9)
        return a
    }

    /// A shaggy cream doodle: wide head with the hair standing up on it, pink nose, hazel eyes behind her fringe, thick woolly legs. Her fur and patches are in AnimalShader.
    private var meepso: Animal {
        var a = doodle; a.extra = [0x3A2030]; a.eyeColor = 0xA99B5C; a.eye = [0.55, 0.035, 0.158, 0.160]
        a.tall = 0.29; a.long = 0.96; a.body = [0.52, 0.285, 0.262]; a.leg = 1.32; a.head = 0.95; a.skull = [0.92, 0.98, 1.04]; a.neck = [0.11, 0.07]; a.tip = [0.530, -0.095]; a.mouth = [-0.205, 0.33, 0.056, 1]
        a.face = [ball(-0.02, 0.110, 0, 0.310, 0.240, 0.315, 0).melt(0.05), ball(0.17, 0.140, 0.11, 0.130, 0.095, 0.130, 0).melt(0.06).both, rod(0.22, -0.085, 0, 0.330, -0.100, 0, 0.185, 0.175, 0).melt(0.06), ball(0.29, -0.165, 0.090, 0.170, 0.150, 0.135, 0).melt(0.05).both]
        // Scruffy hair on top, soft locks lying every which way, and brows that hang over her eyes
        a.face += [ball(0.13, 0.265, 0.085, 0.095, 0.075, 0.095, 0).melt(0.055).both, ball(-0.08, 0.290, 0.105, 0.120, 0.090, 0.110, 0).melt(0.055).both, ball(0.03, 0.320, 0, 0.110, 0.080, 0.090, 0).melt(0.055)]
        a.face += [rod(0.10, 0.325, 0.03, 0.18, 0.400, 0.08, 0.060, 0.018, 0).melt(0.06), rod(-0.02, 0.350, -0.03, -0.05, 0.440, -0.08, 0.060, 0.018, 0).melt(0.06)]
        a.face.append(rod(0.220, 0.185, 0.100, 0.270, 0.150, 0.190, 0.055, 0.034, 0).melt(0.05).both)
        // Long hair down over her ears
        a.face += [ball(-0.03, 0.110, 0.295, 0.100, 0.090, 0.080, 0).both, rod(-0.03, 0.070, 0.335, -0.05, -0.120, 0.385, 0.088, 0.105, 2).melt(0.06).both, ball(-0.06, -0.215, 0.385, 0.145, 0.130, 0.082, 2).melt(0.06).both]
        a.on = [ball(0.492, -0.050, 0, 0.054, 0.060, 0.086, 3)]; a.jaw = [ball(0.165, -0.175, 0, 0.036, 0.068, 0.044, 4)]
        a.tail = (0.055, 0.060, 0.070, 0.98, 2.3, 0, 0, 9)
        return a
    }

    init(_ id: String, _ name: String, four: Bool, _ word: String, _ foot: Footprints, _ coats: [(String, [Int])], _ make: (inout Animal) -> Void) {
        self.id = id; self.name = name; self.four = four; self.word = word; self.foot = foot; self.coats = coats
        if four { body = [0.50, 0.310, 0.305]; sink = 0.20; melt = 0.09 }
        make(&self)
    }
    func colors(_ coat: Int) -> [SIMD4<Float>] { let c = coats[coats.indices.contains(coat) ? coat : 0].1; return (c + extra).map { Cluster.color($0, shine: 2) } }
    static func find(_ id: String) -> Animal? { byID[id] }
    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    // Common parts, for a head of the usual size
    static func muzzle(_ c: Int = 1, _ x: Float = 0.27, _ y: Float = -0.105, wide: Float = 0.135) -> Solid { ball(x, y, 0, 0.125, 0.090, wide, c) }
    static func nose(_ x: Float = 0.392, _ y: Float = -0.052, _ w: Float = 0.042, _ c: Int = 3) -> Solid { ball(x, y, 0, 0.030, 0.027, w, c) }
    static func pointed(_ high: Float, _ out: Float = 0.21, _ w: Float = 0.095, back c: Int = 0, inside: Int = 4) -> [Solid] {
        [rod(-0.03, 0.20, 0.165, -0.05, 0.20 + high, out, w, 0.022, c).both, rod(0.025, 0.215, 0.170, -0.010, 0.17 + high, out, w * 0.62, 0.012, inside).both]
    }
    static func round(_ r: Float, _ y: Float = 0.255, _ z: Float = 0.235, back c: Int = 0, inside: Int = 4) -> [Solid] {
        [ball(-0.03, y, z, 0.060, r, r, c).both, ball(0.015, y - 0.005, z, 0.036, r * 0.66, r * 0.66, inside).both]
    }
    static func belly(_ four: Bool, _ c: Int = 1) -> [Solid] { 
        if four { return [ball(0.02, -0.33, 0, 0.46, 0.17, 0.17, c), ball(0.40, -0.13, 0, 0.17, 0.17, 0.15, c)] }
        return [ball(0.33, -0.09, 0, 0.20, 0.27, 0.215, c)]
    }

    /// A bent part, drawn as a run of short pieces so that it has no corners. The points steer it: it starts at the first and ends at the last.
    static func curve(_ p: [SIMD3<Float>], _ r: Float, _ r2: Float, _ c: Int, pieces: Int = 6) -> [Solid] {
        func at(_ t: Float) -> SIMD3<Float> { var q = p; while q.count > 1 { q = zip(q, q.dropFirst()).map { $0 + ($1 - $0) * t } }; return q[0] }
        return line((0...pieces).map { at(Float($0) / Float(pieces)) }, r, r2, c)
    }
    static func line(_ p: [SIMD3<Float>], _ r: Float, _ r2: Float, _ c: Int) -> [Solid] {
        let n = Float(p.count - 1), step = (r2 - r) / n
        var l: [Solid] = []
        for k in 0..<p.count - 1 { let a = p[k], b = p[k + 1], w: Float = r + step * Float(k); l.append(rod(a.x, a.y, a.z, b.x, b.y, b.z, w, w + step, c)) }
        return l
    }
    private static let curl: [Solid] = {
        var l: [SIMD3<Float>] = []
        for k in 0...9 { let a: Float = Float(k) * 0.95, x: Float = -0.39 - 0.013 * Float(k); l.append([x, 0.10 + 0.050 * sin(a), 0.050 * cos(a) - 0.03]) }
        return line(l, 0.026, 0.016, 2)
    }()

    private static let gills: [Solid] = {
        var l: [Solid] = []; let at: [SIMD2<Float>] = [[0.24, 0.30], [0.08, 0.40], [-0.09, 0.36]]
        for g in at { l += curve([[-0.10, g.x * 0.6, 0.27], [-0.10, g.x * 0.6 + 0.02, g.y + 0.10], [-0.21, g.x + 0.10, g.y + 0.17]], 0.062, 0.026, 2, pieces: 5).map(\.both) }
        return l
    }()
    private static let wool: [Solid] = {
        let at: [SIMD3<Float>] = [[-0.36, 0.16, 0.12], [-0.16, 0.27, 0.13], [0.06, 0.27, 0.13], [0.24, 0.18, 0.16], [-0.27, 0.02, 0.28], [-0.05, 0.06, 0.32], [0.16, 0.02, 0.30], [-0.42, -0.04, 0.10]]
        var l: [Solid] = [ball(0.0, 0.02, 0, 0.47, 0.335, 0.340, 2)]; for a in at { l.append(ball(a.x, a.y, a.z, 0.135, 2).both) }
        return l
    }()
    /// The dog that `meepso` starts from. Its one coat is hers.
    private static let dog = Animal("meepso", "Meepso", four: true, "woof!", .paw, [("Meepso", [0xF7F0E2, 0xFFFFFF, 0xE6BE8E, 0xB87B71, 0xEE8F96])]) {
            $0.portraits = [0]
            $0.stance = .toes; $0.tall = 0.07; $0.face = [muzzle(1, 0.285, -0.100, wide: 0.150), ball(-0.02, 0.235, 0.215, 0.085, 0.075, 0.110, 2).both, ball(-0.015, 0.060, 0.330, 0.105, 0.195, 0.048, 2).tip(0, lean: -14).both]; $0.on = [nose(0.408, -0.045, 0.050)]; $0.mouth.x = -0.105; $0.mask = [ball(0.30, 0.16, 0, 0.12, 0.20, 0.055, 1), ball(0.24, 0.07, 0.23, 0.15, 0.17, 0.13, 2)]
            $0.marks = belly(true) + [ball(-0.12, 0.28, 0.10, 0.20, 0.17, 0.20, 2)]; $0.tail = (0.075, 0.045, 0.02, 0.72, 2.3, 1, 0, 5.6); $0.sock = (1, 0.05)
    }
    static let all: [Animal] = [dog]
}
