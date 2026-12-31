import simd

/// One simple 3D shape. Everything data-made (animals' ears, new hats, vehicles, idle props) is a list of these, drawn by `bits` in GooseShader.
/// x is forward, y up, z to its right. Colors are numbers in the item's own list.
struct Solid {
    enum Kind: Int { case ball, box, tube, rod, ring, dome, star, heart, fin, berry, leaves, grand }
    var kind: Kind, at: SIMD3<Float>, size: SIMD3<Float>, round: Float = 0, turn = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), color: Int
    var second = 0, pattern = 0, freq: Float = 0, blend: Float = 0, rate: Float = 0, twin = false, hole = false

    /// Turned by degrees about z (tips up), then x (leans sideways), then y (swings round).
    func tip(_ z: Float = 0, lean x: Float = 0, swing y: Float = 0) -> Solid {
        var s = self; let d = Float.pi / 180
        s.turn = simd_quatf(angle: y * d, axis: [0, 1, 0]) * simd_quatf(angle: x * d, axis: [1, 0, 0]) * simd_quatf(angle: z * d, axis: [0, 0, 1]) * s.turn; return s
    }
    /// The same again on the other side.
    var both: Solid { var s = self; s.twin = true; return s }
    /// Takes its shape out of everything before it.
    var cut: Solid { var s = self; s.hole = true; return s }
    /// Melts into what came before.
    func melt(_ k: Float) -> Solid { var s = self; s.blend = k; return s }
    /// Turns about its own upright axis while a vehicle moves.
    func spin(_ r: Float) -> Solid { var s = self; s.rate = r; return s }
    enum Pattern: Int { case none, up, along, across, wedges, dots, below, behind, rim, checks, seeds, leaf }
    /// A second color: stripes up/along/across it, wedges round it, dots, or the part below, behind or outside a line.
    func paint(_ p: Pattern, _ c: Int, _ f: Float) -> Solid { var s = self; s.pattern = p.rawValue; s.second = c; s.freq = f; return s }

    var packed: [SIMD4<Float>] {
        let q = turn.inverse.vector
        return [SIMD4(at, Float(kind.rawValue + (twin ? 16 : 0) + (hole ? 32 : 0))), SIMD4(size, round), q, [Float(color + 32 * second + 1024 * pattern), freq, blend, rate]]
    }
    /// No part of it is further than this from its middle.
    var reach: Float {
        switch kind {
        case .ball, .dome: return size.max()
        case .box: return length(size)
        case .tube: return length(SIMD2<Float>(size.x, size.y))
        case .rod: return size.y + max(size.x, size.z)
        case .ring: return size.x + size.y
        case .star, .heart: return size.x * 1.15 + size.y
        case .berry, .leaves: return size.x * 0.80
        case .grand: return 0.98
        case .fin: return length(SIMD2<Float>(size.x + abs(round) * size.y, size.y))
        }
    }
}

func ball(_ x: Float, _ y: Float, _ z: Float, _ rx: Float, _ ry: Float, _ rz: Float, _ c: Int) -> Solid { Solid(kind: .ball, at: [x, y, z], size: [rx, ry, rz], color: c) }
func ball(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ c: Int) -> Solid { ball(x, y, z, r, r, r, c) }
/// Half sizes, and how rounded its edges are.
func box(_ x: Float, _ y: Float, _ z: Float, _ hx: Float, _ hy: Float, _ hz: Float, _ r: Float, _ c: Int) -> Solid { Solid(kind: .box, at: [x, y, z], size: [hx, hy, hz], round: r, color: c) }
/// Upright, radius and half height.
func tube(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ h: Float, _ c: Int) -> Solid { Solid(kind: .tube, at: [x, y, z], size: [r, h, 0], round: 0.012, color: c) }
/// From one point to another, with a radius at each end.
func rod(_ x: Float, _ y: Float, _ z: Float, _ x2: Float, _ y2: Float, _ z2: Float, _ r: Float, _ r2: Float, _ c: Int) -> Solid {
    let a = SIMD3<Float>(x, y, z), b = SIMD3<Float>(x2, y2, z2), d = b - a, l = max(length(d), 1e-4)
    return Solid(kind: .rod, at: (a + b) / 2, size: [r, l / 2, r2], turn: d.y / l < -0.9999 ? simd_quatf(angle: .pi, axis: [0, 0, 1]) : simd_quatf(from: [0, 1, 0], to: d / l), color: c)
}
/// Lying flat: from its middle to the middle of the band, and how thick the band is.
func ring(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ t: Float, _ c: Int) -> Solid { Solid(kind: .ring, at: [x, y, z], size: [r, t, 0], color: c) }
/// The top half of a ball.
func dome(_ x: Float, _ y: Float, _ z: Float, _ rx: Float, _ ry: Float, _ rz: Float, _ c: Int) -> Solid { Solid(kind: .dome, at: [x, y, z], size: [rx, ry, rz], color: c) }
/// Standing up, seen from the side; swing it 90 to see it from the front.
func star(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ t: Float, _ c: Int) -> Solid { Solid(kind: .star, at: [x, y, z], size: [r, t, 0], color: c) }
func heart(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ t: Float, _ c: Int) -> Solid { Solid(kind: .heart, at: [x, y, z], size: [r, t, 0], color: c) }
/// A flat triangle standing on its base: half width, height, half thickness, and how far its point leans forward.
func fin(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ t: Float, _ lean: Float, _ c: Int) -> Solid { Solid(kind: .fin, at: [x, y, z], size: [w, h, t], round: lean, color: c) }
/// A strawberry about as wide as `r` is long, and the leaves that fit on it. Its seeds are colors `seed` and, round them, the one after.
func berry(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ c: Int, seed: Int) -> Solid { Solid(kind: .berry, at: [x, y, z], size: [r, r, r], color: c).paint(.seeds, seed, 0) }
func leaves(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ c: Int, shade: Int) -> Solid { Solid(kind: .leaves, at: [x, y, z], size: [r, r, r], color: c).paint(.leaf, shade, 0) }
/// The outline of a grand piano lying flat, keys at the back: how much smaller all round, half thickness, and which side (1 or -1) curves in.
func grand(_ x: Float, _ y: Float, _ z: Float, _ inset: Float, _ h: Float, _ side: Float, _ r: Float, _ c: Int) -> Solid { Solid(kind: .grand, at: [x, y, z], size: [inset, h, side], round: r, color: c) }
/// A wheel seen from the side: where, radius, half width, tyre and hub colors.
func wheel(_ x: Float, _ y: Float, _ z: Float, _ r: Float, _ w: Float, _ c: Int, _ hub: Int) -> Solid { tube(x, y, z, r, w, hub).tip(0, lean: 90).paint(.rim, c, r * 0.58).both }

/// Shapes that move together: where they hang, how big, and what they are for.
struct Cluster {
    enum Role: Float { case thing = 0, skin = 1, ink = 2 }      // something separate, part of the body, or only color on the body
    var solids: [Solid], colors: [SIMD4<Float>], role: Role
    /// A color from 0xRRGGBB. `shine`: 0 polished, 1 glows, 2 soft like fur.
    static func color(_ h: Int, shine: Float = 0) -> SIMD4<Float> { [Float(h >> 16 & 255) / 255, Float(h >> 8 & 255) / 255, Float(h & 255) / 255, shine] }
    /// A ball that holds all of it.
    var bound: SIMD4<Float> {
        let real = solids.filter { !$0.hole }; guard !real.isEmpty else { return .zero }
        var lo = SIMD3<Float>(repeating: 99), hi = SIMD3<Float>(repeating: -99)
        for s in real { for at in s.twin ? [s.at, s.at * SIMD3<Float>(1, 1, -1)] : [s.at] { lo = min(lo, at - s.reach); hi = max(hi, at + s.reach) } }
        let mid = (lo + hi) / 2, far = real.flatMap { s in (s.twin ? [s.at, s.at * SIMD3<Float>(1, 1, -1)] : [s.at]).map { length($0 - mid) + s.reach } }.max()!
        return SIMD4(mid, far + 0.03)
    }
}
