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
    /// The 3D model it is drawn from, if it is not drawn from shapes.
    var model: String? = nil
    var portrait: Int? { portraits.first }
    /// Itself, in that coat.
    func dressed(_ coat: Int) -> Animal { portraits.contains(coat) ? meepso : self }

    /// Meepso, a shaggy cream doodle on long legs, drawn from a real 3D model of her (Resources/Models) that bends at these joints.
    private var meepso: Animal {
        var a = self; a.model = "meepso"; a.mask = []; a.marks = []; a.face = []; a.on = []; a.sock = (0, 0); a.blush = 0; a.extra = [0x7A3E3C]; a.eyeColor = 0x8C7B4E; a.eye = [0.50, 0.01, 0.160, 0.172]
        a.tall = 0.25; a.long = 1.086; a.body = [0.55, 0.265, 0.262]; a.leg = 1.62; a.head = 0.72; a.skull = [0.90, 0.95, 0.92]; a.neck = [0.09, -0.03]; a.tip = [0.585, -0.170]; a.mouth = [-0.285, 0.27, 0.080, 2]
        a.jaw = [ball(0.105, -0.200, 0, 0.040, 0.075, 0.050, 4)]; a.tail = (0.055, 0.035, 0, 1.0, 1.45, 0, 0, 9); return a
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
    private static let dog = Animal("meepso", "Meepso", four: true, "woof!", .paw, [("Meepso", [0xF4EADB, 0xFFFCF6, 0xF0BC8E, 0xC97F78, 0xEE8F96])]) {
            $0.portraits = [0]
            $0.stance = .toes; $0.tall = 0.07; $0.face = [muzzle(1, 0.285, -0.100, wide: 0.150), ball(-0.02, 0.235, 0.215, 0.085, 0.075, 0.110, 2).both, ball(-0.015, 0.060, 0.330, 0.105, 0.195, 0.048, 2).tip(0, lean: -14).both]; $0.on = [nose(0.408, -0.045, 0.050)]; $0.mouth.x = -0.105; $0.mask = [ball(0.30, 0.16, 0, 0.12, 0.20, 0.055, 1), ball(0.24, 0.07, 0.23, 0.15, 0.17, 0.13, 2)]
            $0.marks = belly(true) + [ball(-0.12, 0.28, 0.10, 0.20, 0.17, 0.20, 2)]; $0.tail = (0.075, 0.045, 0.02, 0.72, 2.3, 1, 0, 5.6); $0.sock = (1, 0.05)
    }
    static let all: [Animal] = [dog]
}
