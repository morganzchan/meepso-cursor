import AppKit
import IOSurface
import Metal
import simd

/// Every joint of the goose. Actions set a target pose; the goose eases towards it, so nothing ever snaps.
struct Pose {
    var bodyX: Float = -0.02, bodyY: Float = 0.47, bodyPitch: Float = 0, squash: Float = 1
    var headX: Float = 0.20, headY: Float = 1.21, headPitch: Float = 0, headYaw: Float = 0
    var jaw: Float = 0, eye: Float = 1, eyeCurve: Float = 1        // curve: +1 asleep, -1 happy
    var wingOut: Float = 0, wingUp: Float = 0                      // out: 0 folded, 1 spread; up: angle when spread
    var footX: Float = 0, footY: Float = 0, footPitch: Float = 0   // both feet, relative to standing
    var lift: Float = 0                                            // height above the ground when flying
    var stride: Float = 0, flap: Float = 0, breath: Float = 1, wobble: Float = 0, keys: Float = 0      // keys: both hands out in front, busy with something
    var aim: Float = 0, swing: Float = 0, kick: Float = 0          // what it holds: raised to aim, swung (up is positive), recoil
    static let joints: [WritableKeyPath<Pose, Float>] = [\.bodyX, \.bodyY, \.bodyPitch, \.squash, \.headX, \.headY, \.headPitch, \.headYaw, \.jaw, \.eye, \.eyeCurve,
        \.wingOut, \.wingUp, \.footX, \.footY, \.footPitch, \.lift, \.stride, \.flap, \.breath, \.wobble, \.keys, \.aim, \.swing, \.kick]
    mutating func ease(to t: Pose, _ k: Float) { for j in Pose.joints { self[keyPath: j] += (t[keyPath: j] - self[keyPath: j]) * k } }
}

/// Which body is drawn. All use the same joints.
enum Species: String { case goose, eepysaurus, froggo, animal, bare }

final class GooseRig {
    let species: Species
    private let kin: Animal?
    /// Which of an animal's coats it has on.
    var coat = 0 { didSet { if coat != oldValue { dirty = true; animal = kin?.dressed(coat) } } }
    /// The animal as it looks in that coat: some have their own ears, eyes or tail.
    private(set) var animal: Animal?
    private var suit: Animal? { animal }
    private var tailed: Bool { eepy || suit?.tail != nil }
    /// For photographing one thing by itself: no body, just this.
    var alone: Cluster? { didSet { dirty = true } }
    var aloneSize: Float = 1
    func face(_ a: Float) { yaw = a }
    init(_ s: Species = .goose, _ a: Animal? = nil) { species = s; kin = a; animal = a?.dressed(0); if eepy { pose.bodyX -= 0.25; pose.bodyY += 0.08; pose.headX += 0.07 }; if s == .froggo { pose.bodyY = 0.235; pose.headX = 0.04; pose.headY = 0.645 } }
    /// Goes on four legs, with a tail that swings: Eepysaurus and half of the animals.
    private var eepy: Bool { species == .eepysaurus || animal?.four == true }
    private var chicks: Bool { species == .eepysaurus }
    private var swims: Bool { animal?.swims == true }
    /// Daisy: head and body are one round loaf. She shrinks a little to fit in a vehicle.
    var loaf: Bool { suit?.loaf == true }
    var loafed: Float { 1 - 0.22 * ride }
    private var big: Float { loaf ? suit!.head * loafed : animal?.head ?? 1 }                     // how big its head is, next to the goose's
    private var frog: Bool { species == .froggo }
    private var rabbit: Bool { animal?.hops == true }
    /// The square the goose is drawn in, in model units.
    static let canvas: Float = 3.0, bottom: Float = -0.88
    var tip: SIMD3<Float> { if loaf, let a = suit { return [a.tip.x * big, a.tip.y * big, 0] }; if let a = animal { return [a.tip.x * a.head, a.tip.y * a.head, 0] }; return frog ? [0.415, -0.060, 0] : eepy ? [0.435, -0.125, 0] : [0.475, -0.135, 0] }     // beak tip, from the middle of the head
    /// The screen is the ground, seen from this far above. Up the screen is away from you.
    static let tilt: Float = 0.68
    /// The checks can look from another height, such as level with it.
    static var seenFrom = tilt
    static let ground = Double(sin(tilt))               // how much shorter a step up the screen looks than one across

    private(set) var pose = Pose(), yaw: Float = 0
    private var turning: Float = 0
    private var clock: Float = 0, stepPhase: Float = 0, flapPhase: Float = 0, blinkAt: Float = 2.5
    private var head = SIMD3<Float>(0.2, 1.21, 0), headR = matrix_identity_float3x3, body = SIMD3<Float>(), bodyR = matrix_identity_float3x3
    var worn: Set<String> = [] { didSet { dirty = true; on = [Int](repeating: 0, count: 7); made = [:]; for g in worn.compactMap(Gear.find) { on[g.place.rawValue] = g.model?.like ?? g.kind; if g.model != nil { made[g.place.rawValue] = g } } } }
    var skins: [String: Int] = [:] { didSet { dirty = true } }
    private var dirty = true
    /// What is worn in each place, by its number in Gear. 0 is nothing.
    private func kind(_ p: Gear.Place) -> Int { on[p.rawValue] }
    private var on = [Int](repeating: 0, count: 7)
    /// The things it has on that are made from lists of shapes, by place.
    private var made: [Int: Gear] = [:]
    private var hatted: Bool { made[Gear.Place.hat.rawValue] != nil || kind(.hat) > 0 }
    /// Has a string or a brush in its hand. Whatever it usually holds is put away meanwhile.
    var carrying = false { didSet { if carrying != oldValue { dirty = true } } }
    /// What it held has been thrown.
    var emptyHanded = false { didSet { if emptyHanded != oldValue { dirty = true } } }
    /// 0 in its right hand, 1 in its left: a string or brush goes to whichever hand you can see.
    private var passed: Float = 0
    private var busyHand: Int { passed > 0.5 ? 1 : 0 }
    /// How far its head is down at what it holds, licking it.
    var nibble: Float = 0
    /// Where its hand is, on screen.
    var palm: SIMD2<Float> { project(hand().0) }

    // MARK: view

    private func axes(_ yaw: Float) -> (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>) {
        let c = cos(yaw), s = sin(yaw), ct = cos(GooseRig.seenFrom), st = sin(GooseRig.seenFrom)
        let a = (SIMD3<Float>(c, 0, -s), SIMD3<Float>(-s * st, ct, -c * st), SIMD3<Float>(s * ct, st, c * ct)); if lie == 0 { return a }
        let back = simd_transpose(over); return (back * a.0, back * a.1, back * a.2)      // leaning back is the same as seeing it from the other side
    }
    /// How far that moves it on the screen: it turns about the middle of its body, not its feet.
    private var slid: SIMD2<Float> { if lie == 0 { return .zero }; let a = axes(yaw), h = over * hinge - hinge; return [-dot(a.0, simd_transpose(over) * h), -dot(a.1, simd_transpose(over) * h)] }
    /// Model point to screen units, x right and y up from the feet.
    func project(_ p: SIMD3<Float>) -> SIMD2<Float> { let a = axes(yaw); return SIMD2<Float>(dot(a.0, p), dot(a.1, p)) + slid }
    var beak: SIMD2<Float> { project(fighter && grip > 0 ? fetching == nil ? hit : mix(head + headR * tip, hit, t: grip) : frog && grip > 0 ? tongue : head + headR * tip) }
    func socket(_ name: String) -> (SIMD2<Float>, Float) {
        switch name {
        case "eyes": return (project(head + headR * (frog ? [0.34, 0.42, 0.27] : [0.205, -0.035, 0.245] * big)), pose.headPitch)
        case "neck": return (project(frog ? body + [0.25, 0.05, 0] : mix(body, head, t: 0.55)), 0)
        case "back": return (project(body + bodyR * (frog ? [-0.36, 0, 0] : [eepy ? -0.05 : -0.2, loaf ? 0.45 * loafed : 0.33, 0])), pose.bodyPitch)
        default: return (project(head + headR * (frog ? [0.07, 0.80, 0] : [-0.03, 0.31, 0] * big)), pose.headPitch)
        }
    }

    // MARK: movement
    /// Timing shared with the scene, so splashes and crumbs match the moves.
    static func swim(_ t: Float) -> (splash: Float, dunk: Float) {
        let c = t.truncatingRemainder(dividingBy: 4)
        func bump(_ a: Float, _ b: Float) -> Float { simd_smoothstep(a, a + 0.25, c) * (1 - simd_smoothstep(b - 0.25, b, c)) }
        return (bump(0.5, 1.9), bump(2.5, 3.6))
    }
    static let chew = 0.6
    static func munch(_ t: Float) -> Float { let c = t.truncatingRemainder(dividingBy: Float(chew)) / Float(chew); return simd_smoothstep(0, 0.22, c) * (1 - simd_smoothstep(0.45, 0.8, c)) }
    private var water: Float = 0
    /// True while it should sit in its vehicle, if it has one. `ride` is how far that has got.
    var mayRide = true
    private(set) var ride: Float = 0
    private var carBounce: Float = 0, spinning: Float = 0
    var soar: Float = 0                              // aircraft climb higher when showing off
    var fetching: Float?                                  // bending down to pick something up, 0 to 1: gently, not with the snap of a peck
    var pounce: Float?                               // jumping on the dot: below 0 it is sinking, then 0 to 1 through the air
    private var pounced: Float = 0
    var hop: Float = 0                               // height of a jump, on top of any pose
    var vehicle: Int { kind(.vehicle) }
    private var holding: Int { carrying ? 16 : kind(.hand) }
    private var standing: Bool { vehicle == 14 }     // on the skateboard it stands
    private var height: Float { pose.lift + hop }
    /// One hand up while the other is down, when they are busy.
    private func tap(_ n: Int) -> Float { 0.075 * max(0, sin(clock * 11 + (n == 0 ? 0 : .pi))) }
    /// Where the held thing is and which way it points: x along it, y its top.
    private func hand() -> (SIMD3<Float>, simd_float3x3) {
        var at = SIMD3<Float>(), dir = SIMD3<Float>(1, 0, 0), r = bodyR, o = body + (eepy ? bodyR * [0.25 * (1 - ride), -0.08 * (1 - ride), 0.02] : frog ? bodyR * [0.15, 0.02, 0.10] : .zero); let a = pose.aim
        switch holding {
        case 2: at = [0.455, -0.150, -0.07]; dir = [0.22, 0, 1]; r = headR; o = head
        case 9: at = [0.27, 0.19 + 0.05 * a, 0.35]; dir = [1, 0.10 - 0.06 * a, -0.04]
        case 12: at = [0.36, 0.02, 0.36]; dir = [0.82, 0.62, 0.05]
        case 13: at = [0.40, -0.06, 0.13]; dir = [0.08, 0.42, -0.90]
        case 16: at = [0.42, 0.20, 0.36]; dir = [0.45, 0.88, 0.10]
        case 14: at = [0.36, 0.06, 0.34]; dir = [-0.34, 1, -0.22]
        case 1, 5, 6, 7, 8, 11, 15: at = [0.33 + 0.10 * a, 0.03 + 0.08 * a, 0.36]; dir = [0.42, 0.86, 0.22]
        case 3, 10: at = [0.42 + 0.06 * a, -0.06 + 0.10 * a, 0.36 - 0.02 * a]; dir = [1, 0.06, -0.05]
        default: at = [0.30 + 0.04 * a, -0.02 + 0.17 * a, 0.36 - 0.02 * a]; dir = [1, 0.22 - 0.22 * a, -0.10]
        }
        if frog {        // clear of that head
            if holding == 2 { at = [0.44, -0.065, -0.07] } else if holding == 9 { at = [0.05, -0.06 + 0.03 * a, 0.36] } else if holding == 14 { at = [0.26, 0.46, 0.50]; dir = [-0.12, 1, -0.30] }
        }
        if loaf, holding != 2 { at += [-0.06 * (1 - ride), -0.09, at.z > 0.2 ? 0.15 * loafed : 0] }
        if berry { at.x += 0.14 * plump; at.z += 0.12 * plump }      // round the side of him
        if holding == 16 { at.z *= 1 - 2 * passed; dir.z *= 1 - 2 * passed }
        if holding != 2 { dir = rotation(z: pose.swing + pose.kick * (holding == 4 || holding == 9 ? 0.13 : 0.28), x: 0, y: 0) * dir; at.x -= pose.kick * 0.09 }
        let x = normalize(dir), z = normalize(cross(x, holding == 14 ? [1, 0, 0] : [0, 1, 0]))
        return (o + r * at, r * simd_float3x3(x, cross(z, x), z))
    }
    /// A point on what it holds: forward, up and to its right of the feet, in model units.
    func held(_ at: SIMD3<Float>) -> SIMD3<Float> { let (p, r) = hand(); return p + r * at }
    var muzzle: SIMD3<Float> { held(holding == 4 ? [0.74, 0.045, 0] : [0.62, 0.19, 0]) }
    var port: SIMD3<Float> { held(holding == 4 ? [0.10, 0.07, 0.05] : [0.23, 0.205, 0.05]) }
    var aimUp: Float?                                // how far to raise the gun, in radians
    /// The far end of what it holds, on screen.
    var tipOfHand: SIMD2<Float> { let (p, r) = hand(); return project(p + r.columns.0 * (made[Gear.Place.hand.rawValue]?.model?.long ?? [0, 0.85, 0.47, 0.62, 0.74, 0.95, 0.88, 0.70, 0.66, 0.72, 0.56, 0.58, 1.22, 0.65, 1.2, 0.48, 0][holding]) + r.columns.1 * [3: 0.19, 9: 0.105, 10: 0.065, 4: 0.04, 5: 0.12][holding, default: 0]) }
    /// Banana Cat keeps his head up: he stamps on the dot, or punches it. `hit` is the sole or fist that lands.
    enum Strike { case stamp, punch }
    var strike = Strike.stamp, fist = 0
    var fighter: Bool { animal?.fights == true }
    private var berry: Bool { animal?.berry == true }
    /// Strawberry Cat is too wide for most seats, so he shrinks a little to ride.
    private var plump: Float { berry ? 1 - 0.24 * ride : 1 }
    /// How close he stands to the dot to hit it: the nearest, and the best, in model units.
    var stance: (near: Double, best: Double) { berry ? (0.44, 0.56) : (0.30, 0.40) }
    private var doing = Action.idle, hit = SIMD3<Float>(), blow = SIMD3<Float>()
    var handsFull: Bool { holding > 0 && busyHand == 0 }
    private var fists: Bool { strike == .punch || ride > 0.5 }
    private func shoulder(_ side: Float) -> SIMD3<Float> { body + bodyR * (berry ? SIMD3<Float>(0.31, -0.05 * squashNow, side * 0.27) * plump : SIMD3<Float>(0.06, 0.05 * squashNow, side * 0.27)) }
    /// How firmly the beak is held to the dot, 0 to 1.
    private(set) var grip: Float = 0
    /// How high above the ground it takes hold of things.
    var mouthAt: Float = 0.07
    /// How far ahead of its feet its nose is.
    var noseAhead: Float { (head + headR * tip).x }
    /// Whether its neck swings down to its food. The others tip, dive or lean with their whole body.
    var necked: Bool { grazes && !stout && !swims && !loaf && !fighter }
    /// Their whole face goes to the food, so it stays further off, where it does not hide them.
    var fruity: Bool { fighter }
    private var nod: Float { animal?.id == "elephant" ? 0.12 : 1 }
    /// Standing now, how far ahead of its feet its nose comes when its head goes down to something `up` high, its neck as long as ever.
    func mealAhead(_ up: Float) -> Float {
        guard necked else { return noseAhead }
        let nose = rotation(z: 0.10 - 0.55 * nod, x: 0, y: 0) * tip, low: Float = (animal?.tall ?? 0) > 0.2 ? 0.084 : 0, drop = up - nose.y - (body.y - low), l = length(head - body)
        return body.x + (max(0.01, l * l - drop * drop)).squareRoot() + nose.x
    }
    var noseUp: Float { (head + headR * tip).y }
    private var stoop: Float = 0, meal = SIMD2<Float>(), mealAt: Float = 0.07      // how far its head is down to its food, and where that is
    private var grazes: Bool { !frog && !fists }

    /// `heading` is the way to face: 0 right, positive towards you, negative away. `target` is the dot on the ground, in model units
    /// from the feet (x right, y towards you). `progress` runs 0 to 1 through a one-off action.
    func step(_ dt: Float, action given: Action, time: Float, progress: Float, heading: Float, speed: Float, dot given2: SIMD2<Float>) {
        var target = given2
        clock += dt; defer { flow(dt, speed) }
        sat += ((doing == .sit && portrait >= 8 && ride < 0.5 ? 1 : 0) - sat) * (1 - exp(-dt * 7))
        let nothing = given == .idle || given == .look, put = speed < 0.1 && abs(remainder(heading - yaw, 2 * .pi)) < 0.5, free = vehicle == 0 && height < 0.02 && bar == nil
        calm = nothing && put ? calm + dt : 0
        let action = nothing && settles && calm > 0.2 && (waited ?? calm) >= GooseRig.sitsAfter && free ? .sit : given      // Meepso sits down when there's nothing going on
        wag += ((nothing && settles && put && free && action != .sit ? 1 : 0) - wag) * (1 - exp(-dt * 5)); wagPhase += dt * 12.5
        var p = Pose(), rate: Float = 13
        let held = grip; grip = 0; doing = action
        // Shortest way round, and how far there is left to turn
        let left = remainder(heading - yaw, 2 * .pi), toYou = sin(yaw), side: Float = cos(yaw) < 0 ? -1 : 1
        let look = 0.10 + 0.16 * max(0, toYou)         // chin up when facing you, so the face shows
        racing = racer && vehicle == 0 && (action == .fly || action == .run && speed > (racing ? 1.8 : 2.3)); pace += (speed - pace) * (1 - exp(-dt * 8))
        let hump = sin(min(progress, 1) * .pi)
        switch action {
        case .idle:
            p.headPitch = look; p.headX += 0.02 * sin(clock * 0.9)
        case .look:
            // A look towards you, then a little preen of the wing
            let a = sin(progress * 2 * .pi)
            p.headYaw = -a * side * (a > 0 ? 1.0 : 0.7); p.headY += 0.04 * hump; p.headPitch = a < 0 ? 0.12 : -0.05
            rate = 8
        case .walk:
            p.stride = 1; p.headX += 0.03; p.headPitch = look
        case .run:
            p.stride = 1.5; p.bodyPitch = -0.10; p.headX += 0.13; p.headY -= 0.07; p.headPitch = look; p.wingOut = 0.35; p.wingUp = -0.1; p.flap = 0.25; p.jaw = 0.12
        case .fly:
            p.bodyY = 0.56; p.bodyPitch = 0.06; p.headX = 0.50; p.headY = 1.16; p.headPitch = 0.08 + look; p.lift = 0.42; p.jaw = 0.16
            p.wingOut = 1; p.wingUp = 0.45; p.flap = 0.85; p.footX = -0.42; p.footY = 0.18; p.footPitch = -0.9; p.breath = 0
        case .peck:
            // Straight down onto the dot, no wind-up. Below zero it is still dashing in, neck out.
            let dash: Float = progress < 0 ? 1 : 0, want = fetching.map { simd_smoothstep(0, 0.42, $0) * (1 - simd_smoothstep(0.52, 0.98, $0)) } ?? (progress < 0 ? 0 : 1 - simd_smoothstep(0.3, 0.9, progress))
            grip = fetching != nil ? want : held + (want - held) * (1 - exp(-dt * 75))
            p.headX += 0.10 * dash; p.headPitch = -0.15 * dash - 1.05 * want; p.bodyPitch = -0.12 * dash - 0.40 * want; p.bodyX -= 0.10 * want
            p.stride = min(1, speed * 0.4); p.jaw = fetching.map { $0 < 0.45 ? 0.3 * want : 0.08 } ?? (progress < 0.12 ? 0.3 : 0); rate = 60
        case .bite:
            grip = max(held, min(1, time * 9)); p.headPitch = -0.80 + 0.07 * sin(time * 17); p.bodyPitch = -0.22; p.bodyX -= 0.08; p.wingOut = 0.75; p.wingUp = 0.5; p.flap = 0.5
            p.stride = 0.8; p.eyeCurve = -1; rate = 18
        case .honk:
            let k = min(1, hump * 1.7); p.jaw = 0.72 * k; p.headPitch = 0.26 * k; p.headY += 0.09 * k; p.headX += 0.05 * k; p.eye = 1 - k; p.eyeCurve = -1
            p.wingOut = 0.7 * k; p.wingUp = 0.35; p.flap = 0.35 * k; p.squash = 1 + 0.05 * k; rate = 24
        case .dizzy:
            p.wobble = 1; p.eye = 0.0; p.eyeCurve = -1; p.jaw = 0.1; p.wingOut = 0.25; p.stride = 0.3
        case .sleep:
            p.bodyY = 0.285; p.squash = 0.93; p.headX = 0.17; p.headY = 0.86; p.headPitch = -0.26; p.eye = 0; p.footY = 0.24; p.footX = -0.02; p.breath = 1.8; rate = 3.2
        case .wake:
            p.bodyY += 0.22 * hump; p.headY += 0.26 * hump; p.wingOut = hump; p.wingUp = 0.7; p.flap = 0.5 * hump; p.jaw = 0.4 * hump; p.footY = 0.16 * hump; rate = 20
        case .swim:
            let m = GooseRig.swim(time)
            p.bodyY = 0.27 + 0.02 * sin(time * 4); p.headX = 0.22 + 0.36 * m.dunk; p.headY = 1.0 - 0.52 * m.dunk; p.headPitch = look - 1.1 * m.dunk + 0.12 * m.splash; p.bodyPitch = 0.03 - 0.16 * m.dunk + 0.10 * m.splash
            p.footY = 0.10; p.wingOut = 0.95 * m.splash; p.wingUp = 0.45; p.flap = 0.8 * m.splash; p.eye = m.splash > 0.5 || m.dunk > 0.5 ? 0 : 1; p.eyeCurve = -1; p.jaw = 0.35 * m.splash; rate = 14
        case .eat:
            let m = GooseRig.munch(time); grip = m
            if grazes {      // head down once and kept there, with little nods as it chews
                stoop += (1 - stoop) * (1 - exp(-dt * 8)); meal = target; mealAt = mouthAt; grip = stoop * (0.90 + 0.10 * m)
                // (the elephant reaches with his trunk and hardly bends down)
                p.headPitch = look - (0.50 + 0.10 * m) * nod * stoop; p.bodyPitch = -0.10 * stoop; p.jaw = 0.26 * abs(sin(time * 10.5)) * stoop; rate = 14; break
            }
            p.headPitch = look - 1.05 * m; p.bodyPitch = -0.34 * m; p.bodyX -= 0.08 * m; p.jaw = m > 0.3 ? 0.3 : 0.16 * abs(sin(time * 24)); p.eye = m > 0.3 ? 1 : 0; p.eyeCurve = -1; rate = 30
        case .sit:
            p.bodyY = 0.30; p.squash = 0.95; p.headX = 0.19; p.headY = 1.02; p.headPitch = look; p.footY = 0.22; p.footX = 0.04; p.breath = 1.4; rate = 7
            if given == .look { p.headYaw = -sin(progress * 2 * .pi) * side * 0.5 }      // a look round without getting up
        case .play:
            let beat = sin(time * 2 * .pi)
            p.bodyY = 0.30; p.squash = 0.96; p.headX = 0.21; p.headY = 1.02 + 0.020 * abs(beat); p.headPitch = look - 0.10 + 0.05 * beat; p.headYaw = 0.10 * sin(time * 2.1); p.footY = 0.22; p.footX = 0.04; p.keys = 1; p.eyeCurve = -1
            p.eye = time.truncatingRemainder(dividingBy: 5) > 3.4 ? 0 : 1; rate = 10
        case .hop:
            p.wingOut = 0.8; p.wingUp = 0.45; p.flap = 0.45; p.footPitch = -0.35; p.eye = 0; p.eyeCurve = -1; p.jaw = 0.25; p.headPitch = look + 0.05; p.headY += 0.03; rate = 24
        case .slash:
            // Up, then down through whatever is in the way
            let up = simd_smoothstep(0, 0.09, time) * (1 - simd_smoothstep(0.10, 0.20, time)), down = simd_smoothstep(0.10, 0.20, time) * (1 - simd_smoothstep(0.34, 0.60, time))
            p.swing = 0.55 * up - 1.65 * down; p.aim = 1; p.bodyPitch = 0.10 * up - 0.24 * down; p.bodyX += 0.06 * down; p.headPitch = look - 0.1 * down; p.jaw = 0.4 * down; p.eyeCurve = -1; rate = 48
        case .shoot:
            p.aim = 1; p.swing = aimUp ?? 0.04; p.kick = exp(-time * 16); p.headPitch = look - 0.12 + 0.16 * p.kick; p.bodyPitch = 0.10 * p.kick; p.headX -= 0.05 * p.kick; rate = 40
        case .dance:
            let up = abs(sin(time * 2 * .pi)), sway = sin(time * 2 * .pi)
            p.bodyY += 0.10 * up; p.headY += 0.12 * up; p.squash = 0.95 + 0.09 * up; p.headYaw = 0.35 * sway; p.headPitch = look + 0.10 * cos(time * 4 * .pi); p.bodyPitch = 0.05 * sway
            p.footY = 0.045 * up; p.stride = 0.7; p.wingOut = 0.75; p.wingUp = 0.15 + 0.55 * sway; p.eye = 0; p.eyeCurve = -1; p.jaw = 0.2 * up; rate = 26
        }
        if action != .eat || !grazes {      // and up again gently
            stoop *= exp(-dt * 8); if stoop < 0.01 { stoop = 0 } else if grip == 0, [.idle, .walk, .look, .sit].contains(action) { grip = stoop; target = meal; mouthAt = mealAt }
        }
        let bounding = rabbit && (jump != nil && [.walk, .run, .fly, .idle].contains(action) || action == .fly)
        if bounding { p = Pose(); p.headPitch = look; p.stride = jump == nil ? 1.4 : 0; rate = 20 }
        if eepy { settle(&p, bounding ? .idle : action, progress, look, side, &rate) }
        if swims { float(&p, action) } else if let a = animal, a.four, ![.sleep, .swim, .sit, .play].contains(action) {
            p.bodyY += a.tall; p.headY += a.tall + a.neck.y; p.headX += a.neck.x
            if a.tall > 0.2 { let low: Float = stoop > 0 ? 0.35 : 1; p.bodyY -= 0.24 * low * grip; p.bodyPitch -= 0.16 * low * grip }      // long legs: he bows, chest down and bottom up
        } else if let a = animal, a.tall > 0.2 {
            p.headX += a.neck.x
            if action == .sleep { p.bodyX = -0.46; p.bodyY = 0.27; p.headX = 0.40; p.headY = 0.33; p.headPitch = 0; p.headYaw = -curled * 0.55; if portrait == 8 { p.headX = 0.42; p.headY = 0.255; p.headPitch = -0.06; p.headYaw = -curled * 0.75 } }
            if action == .sit, ride < 0.5 { p.bodyX = -0.24; p.bodyY = 0.60; p.bodyPitch = 0.92; p.headX = 0.52; p.headY = 1.20 }      // sits up straight, bottom on the ground
            if portrait == 9, action == .sit, ride < 0.5 { p.bodyX = -0.22; p.bodyY = 0.66; p.bodyPitch = 1.00; p.headX = p.bodyX + 0.830; p.headY = p.bodyY - 0.390; p.headPitch = -0.12      // back up straight, neck craned out and down
                if suit?.model != nil { p.bodyX = -0.20; p.bodyY = 0.49; p.headX = p.bodyX + 0.71; p.headY = p.bodyY - 0.05; p.headPitch = -0.24 } }
            if supine, action == .sleep { p.bodyY = 0.255; p.bodyX = -0.40; p.headX = 0.36; p.headY = 0.36; p.headYaw = 0 }
        }
        if let a = animal, !a.four, !a.flies, action == .fly {      // no wings to speak of, so it sprints: leaning in, arms back
            p = Pose(); p.stride = 1.6; p.bodyPitch = -0.20; p.headX += 0.20; p.headY -= 0.09; p.headPitch = look + 0.05; p.wingOut = 0.55; p.wingUp = -0.35; p.flap = 0.12; p.jaw = 0.14; rate = 16
        }
        if frog {
            crouch(&p, action, progress, time, look, &rate)
            if jump != nil, [.walk, .run, .fly, .idle].contains(action) { p.lift = 0; p.stride = 0; p.bodyY = 0.235; p.bodyPitch = 0; p.headX = 0.05; p.headY = 0.645; p.headPitch = look }
        }
        // Bench press: flat on its back, arms up, eyes screwed shut on the way up
        if let b = bar { barAt += (b - barAt) * (lie < 0.02 ? 1 : 1 - exp(-dt * 40)) }
        lie = simd_clamp(lie + dt * (bar == nil ? -2.4 : 2.2), 0, 1)
        if bar != nil {
            let push = simd_clamp(strain, 0, 1); p = Pose(); p.bodyX = 0; p.bodyY = frog ? 0.30 : 0.42; p.headX = frog ? 0.46 : 0.68; p.headY = p.bodyY - (frog ? 0.08 : 0.22); p.headPitch = (frog ? -2.1 : -2.15) + 0.12 * push; p.stride = 0; p.footX = 0; p.footY = 0
            if perky { p.headX = fighter ? 0.04 : 0.20; p.headY = p.bodyY + (berry ? 0.10 : fighter ? 0.46 : 0.64); p.headPitch = -0.50 + 0.12 * push }
            p.eye = push > 0.3 ? 0 : 1; p.eyeCurve = push > 0.3 ? 1 : -1; p.jaw = 0.20 * push; p.flap = 0; p.breath = 1.6; rate = 14
        }
        // Sitting in a vehicle: up on the seat, legs inside, wings on the wheel
        ride += ((vehicle > 0 && mayRide ? 1 : 0) - ride) * (1 - exp(-dt * 14))
        if ride > 0.5 {
            let v = vehicle, go = min(1, speed / 3), down = [.peck, .eat, .bite, .sleep].contains(action)
            let sails = v == 5 || v == 6, flies = (7...11).contains(v) || v == 15
            carBounce = sails ? 0.022 * sin(clock * 2.4) : flies ? 0 : sin(clock * 31) * 0.006 * (1 + 2 * go)
            // Aircraft hover, and touch down to peck or sleep
            p.lift = !flies || down ? 0 : v == 10 || v == 11 ? 0.08 + 0.02 * sin(clock * 1.7) : 0.24 + 0.03 * sin(clock * 2.2) + 0.26 * soar
            spinning += dt * (v == 9 ? 9 : v == 11 ? 19 : v == 15 ? 7 : v > 11 ? 16 * go : 3 + 14 * go)
            let seat: Float = v == 4 ? 0.67 : v == 10 ? 0.47 : v == 12 ? 0.68 : v == 14 ? 0.66 : v == 15 ? 0.52 : 0.56, headUp = seat + (v == 10 ? 0.62 : 0.71)
            p.stride = 0; p.footX = 0; p.footY = standing ? 0.155 : 0.2; p.bodyX = standing ? -0.06 : -0.15; p.bodyY = max(p.bodyY > 0.5 ? seat : p.bodyY, seat) + carBounce; p.headX -= 0.13
            if action == .run || action == .fly { p.headX = 0.12; p.headPitch = look; p.bodyPitch = 0.05; p.flap = 0; p.wingOut = 0.30 * go; p.wingUp = 0.1; p.jaw = 0.25 * go; p.eyeCurve = -1; p.footPitch = 0; p.breath = 1 }
            if action == .sleep { p.bodyY = seat - 0.06; p.headY = seat + 0.50; p.headX = 0.02 } else if !down { p.headY = headUp + (action == .honk ? 0.06 : 0) }
        }
        if frog, ride > 0.5 {
            p.bodyY = standing ? 0.40 : p.bodyY - (vehicle == 11 ? 0.32 : vehicle == 10 ? 0.24 : 0.07);      // low enough for the rotor and the balloon
             p.headY = p.bodyY + (action == .sleep ? 0.33 : 0.41); p.headX = p.bodyX + 0.08; if p.jaw < 0.3 { p.jaw = 0 }; p.eyeCurve = 1
        }
        if swims, ride > 0.5 { p.headY = p.bodyY + (action == .sleep ? 0.24 : 0.36); p.headX = p.bodyX + 0.30 }
        if let a = animal { p.headY -= a.sink * simd_clamp((p.headY - 0.40) / 0.80, 0, 1) }
        if loaf, bar == nil {      // all one piece: what the head would do, the whole of her does, a little
            let nose = simd_clamp(p.headPitch - look, -0.2, 0.4), resting = [.sleep, .sit, .play, .swim].contains(action)
            p.bodyX = 0.25 * (p.bodyX + behind + 0.02) + (ride > 0.5 ? -0.10 : 0)
            p.bodyY = ride > 0.5 ? p.bodyY + (standing ? 0.02 : 0.04) : action == .swim ? 0.24 : resting ? 0.435 : 0.500 + simd_clamp(p.bodyY - 0.58, -0.02, 0.25)
            p.bodyPitch = 0.5 * p.bodyPitch * (1 - grip) + 0.35 * nose * (1 - grip) + 0.35 * look * (resting ? 0 : 1) - 0.80 * grip
            p.headPitch = 0; p.headYaw = action == .sleep ? 0 : 0.5 * p.headYaw; p.stride = min(p.stride, 1.2); if action == .sleep { p.squash = 0.93 }
        }
        if fighter {
            switch action {      // leans into it, and looks down at what he hits
            case .peck where fists: p.bodyPitch = -0.36 * grip; p.bodyX = 0.12 * grip; p.bodyY -= (berry ? 0.10 : 0.16) * grip; p.headPitch = -0.14 * grip; p.jaw = 0.25 * grip; p.wingOut = 0.3
            case .peck: p.bodyPitch = 0.10 - 0.24 * grip; p.bodyX = 0.10 * grip; p.headPitch = -0.16 * grip; p.jaw = 0.2 * grip; p.wingOut = 0.6; p.wingUp = 0.2; p.stride = 0
            case .bite, .eat: p.bodyPitch = -0.38 * grip; p.bodyX = 0.10; p.bodyY -= (berry ? 0.10 : 0.16) * grip; p.headPitch = -0.10 * grip; p.wingOut = 0; p.flap = 0
            default: p.headPitch *= 0.6
            }
            if ride < 0.5, ![.sleep, .swim, .sit, .play].contains(action) { p.bodyY += 0.07 }
            // All one banana: the head goes where the body goes, give or take a little
            if bar == nil { p.headYaw *= 0.6; p.headX = p.bodyX + 0.035 + 0.15 * (p.headX - p.bodyX - 0.22); p.headY = p.bodyY + 0.46 + 0.10 * simd_clamp(p.headY - p.bodyY - 0.74, -0.4, 0.4) }
            if bar == nil, action != .swim { p.bodyY = max(p.bodyY, berry ? 0.42 : 0.37) }; p.stride = min(p.stride, 1.1); p.wingOut *= 0.6; p.flap *= 0.6
        }
        if nibble > 0 { p.headX += 0.07 * nibble; p.headY -= 0.10 * nibble; p.headPitch -= 0.30 * nibble; p.headYaw -= 0.55 * nibble; p.eye = 0; p.eyeCurve = -1; rate = 14 }
        if holding == 2, !frog, action != .honk { p.jaw = max(p.jaw * 0.3, 0.10) }
        water += ((action == .swim ? 1 : 0) - water) * (1 - exp(-dt * 9))
        // The head leads a turn and the body follows
        if [.idle, .walk, .run, .fly].contains(action) { p.headYaw = -simd_clamp(left * 0.6, -0.85, 0.85)}
        // Froggo looks where he is going: straight at the dot while he moves, and between one jump and the next.
        // Sitting still, he is so wide that he turns his head to show you both eyes
        if frog {
            if jump != nil || abs(left) > 0.35 || [.walk, .run, .fly, .bite].contains(action) { onward = 0.8 } else { onward -= dt }
            heed += ((onward > 0 ? 1 : 0) - heed) * (1 - exp(-dt * (onward > 0 ? 16 : 4)))
        }
        if frog, action != .look {
            let away = remainder(.pi / 2 - yaw, 2 * .pi), share: Float = ([.peck, .bite, .eat, .shoot].contains(action) ? 0.55 : 0.78) * (1 - heed)
            p.headYaw = simd_clamp(p.headYaw - simd_clamp(away * share, -1.35, 1.35) * (1 - simd_smoothstep(2.35, 3.0, abs(away))), -1.5, 1.5)
        }
        pounced += ((pounce.map { $0 >= 0 && $0 < 0.85 } == true ? 1 : 0) - pounced) * (1 - exp(-dt * 38))
        if let q = pounce, !frog, !rabbit {      // down, then up with its nose in the air, and over the top front feet first
            rate = 48; p.stride = 0; p.jaw = 0.25
            if q < 0 { p.bodyY -= 0.11 * (1 + q); p.headY -= 0.13 * (1 + q) } else { p.bodyPitch = 0.42 - 0.84 * q; p.headPitch = look - 0.30 * q; p.wingOut = 0.95; p.wingUp = 0.55 - 0.5 * q; p.flap = 0.35; p.footX = -0.16 + 0.24 * q; p.footPitch = -0.6 + 0.6 * q }
        }
        // Blinks
        if clock > blinkAt { p.eye = 0; if clock > blinkAt + 0.11 { blinkAt = clock + .random(in: 2...5.5) } }
        let eye = pose.eye, k = 1 - exp(-dt * rate)
        pose.ease(to: p, k)
        if action != .sleep { pose.eye = eye + (p.eye - eye) * (1 - exp(-dt * 32)) }

        // A damped spring, so the turn speeds up and slows down gently (exact solution, steady at any frame rate)
        let onSpot = speed < 0.5 && jump == nil && ride < 0.5 && height < 0.02 && ![.sleep, .swim, .hop, .dance, .fly, .peck, .bite].contains(action)
        let w: Float = onSpot ? 6.2 : 11, gone = -left, push = (turning + w * gone) * dt, fade = exp(-w * dt)
        yaw = heading + (gone + push) * fade; turning = (turning - w * push) * fade

        let seen = cos(yaw); passed += ((carrying && ride < 0.5 && (seen < -0.12 || seen < 0.12 && passed > 0.5) ? 1 : 0) - passed) * (1 - exp(-dt * 12))
        stepRound(dt, onSpot && !swims)
        let walks = p.stride > 0.05; stopWalking(dt, walks, speed)
        let brisk = simd_clamp(speed / 0.62, 1.4, 4.6), slow = simd_clamp(speed / 0.64, 0.7, 1.4), pacing: Float = brisk + (slow - brisk) * amble
        // Cycles run on their own clocks so the easing above doesn't flatten them
        if frog || rabbit { stepPhase += dt * 2 * .pi * hopsPerSecond(action, speed) } else if racing { stepPhase += dt * 2 * .pi * simd_clamp(2.1 + speed * 0.09, 2.3, 3.2) } else if walks || !eepy { stepPhase += dt * 2 * .pi * (action == .bite ? 5 : action == .dizzy ? 1.6 : pacing) }
        flapPhase += dt * 2 * .pi * (action == .fly ? 5.2 : 7)

        let flop = flops ? snooze * curled : 0      // over on his side
        if swims { paddle(dt, action, speed) }
        let s = rabbit || swims ? 0 : pose.stride, breath = sin(clock * (action == .sleep ? 1.9 : 2.7)) * 0.010 * pose.breath
        // The tongue: out for three seconds once it has been on the move for five without a break
        if [.walk, .run, .fly].contains(action) { still = 0; if panting <= 0 { onTheGo += dt } } else { still += dt; if still > 0.15 { onTheGo = 0 } }
        if onTheGo >= 5 { onTheGo = 0; panting = 3 }
        panting = max(0, panting - dt); pant += ((panting > 0 ? 1 : 0) - pant) * (1 - exp(-dt * 14))
        doze += ((action == .sleep ? 1 : 0) - doze) * (1 - exp(-dt * 3)); glee += (cheer(action) - glee) * (1 - exp(-dt * 9)); chickPhase += dt * (5 + 17 * glee)
        body = [pose.bodyX, pose.bodyY + abs(sin(stepPhase)) * 0.030 * s * (racer ? 1 - gallop : 1) - sin(flapPhase) * 0.05 * pose.flap + height, 0]
        amble += ((sauntering && action == .walk ? 1 : 0) - amble) * (1 - exp(-dt * 8))
        gallop += ((eepy && !swims && !rabbit && (action == .fly || racing) && ride < 0.5 ? 1 : 0) - gallop) * (1 - exp(-dt * 10))
        var rock = 0.13 * gallop * cos(stepPhase + 0.3)
        if racer {      // up off the ground while bunched, chest up as the back legs push and bottom up as the front ones do
            body.y += gallop * (0.095 * cos(2 * .pi * (beat - 0.90)) + 0.030 * cos(4 * .pi * (beat - 0.40)) - 0.01); rock = 0.17 * gallop * cos(2 * .pi * (beat - 0.24))
        } else { body.y += 0.085 * gallop * max(0, sin(stepPhase + 0.5)) }
        body.y += 0.022 * max(raised[0], raised[1])
        let sway = sin(stepPhase) * s * (1 - gallop) + 0.8 * (raised[0] - raised[1])      // leans over the foot that is down
        bodyR = rotation(z: pose.bodyPitch + rock + cos(2 * stepPhase) * 0.02 * s * (racer ? 1 - gallop : 1), x: sway * 0.07 - (supine ? 2.80 : 1.30) * flop, y: sway * (swims ? 0.13 : 0.05))
        // The head hangs off the body, so it moves when the body does
        let lean = rotation(z: pose.bodyPitch, x: sway * 0.05, y: 0)
        let rest = SIMD3<Float>(pose.headX - pose.bodyX, pose.headY - pose.bodyY, 0)
        head = body + lean * rest + [(racer ? 1 - gallop : 1) * cos(2 * stepPhase) * 0.018 * s + 0.055 * extended + cos(clock * 7) * 0.10 * pose.wobble, breath * 1.6, sin(clock * 7) * 0.12 * pose.wobble]
        if eepy { head.z += (flops ? -0.02 : 0.20) * curled * snooze }
        headR = rotation(z: pose.headPitch, x: flops ? (portrait == 8 ? -1.0 : -0.42) * flop : 0.10 * curled * snooze, y: pose.headYaw + sin(clock * 7) * 0.3 * pose.wobble)
        if supine, flop != 0 {      // her head lies on its side, crown away from her, nose toward you
            let f = normalize(SIMD3<Float>(0.30, 0.38, 0.88 * curled)), c0 = SIMD3<Float>(0.90, -0.30, 0), c = normalize(c0 - f * dot(c0, f))
            headR = simd_float3x3(simd_slerp(simd_quatf(headR), simd_quatf(simd_float3x3(f, c, cross(f, c))), abs(flop)))
        }
        squashNow = pose.squash + breath * 1.6
        if fighter {      // one stiff banana: looking up or round takes all of him
            bodyR = bodyR * rotation(z: bar == nil && lie == 0 ? (pose.headPitch > 0 ? 1.2 : 0.5) * pose.headPitch : 0, x: 0, y: pose.headYaw + sin(clock * 7) * 0.3 * pose.wobble); headR = bodyR; head = body + bodyR * [0, (berry ? 0.10 * plump : 0.46) * squashNow, 0]
        }

        if swims {      // no steps: the wave runs down it from the nose, and it leans into its turns
            let a = drift(0.6), b = drift(0.1), lean = rotation(z: pose.bodyPitch, x: -bank, y: -a)
            body.z -= 0.90 * ((rotation(z: 0, x: 0, y: -a) * rest).z + 0.40 * sin(b)); bodyR = lean;      // about its nose, which stays nearly still
            head = body + lean * rest + [0, breath * 1.6, sin(clock * 7) * 0.12 * pose.wobble]
            headR = rotation(z: pose.headPitch, x: -0.7 * bank, y: pose.headYaw - b + sin(clock * 7) * 0.3 * pose.wobble)
        }
        if swims, grip > 0 {      // it dives at the dot with its whole body, and only the last bit is neck
            let c = cos(yaw), k = sin(yaw), spot = SIMD3<Float>(target.x * c + target.y * k, mouthAt, -target.x * k + target.y * c), dive = (spot - (head + headR * tip)) * grip * 0.82
            body += dive; body.y = max(body.y, 0.30); head += dive
        }
        if rabbit {      // the same jumps as Froggo's, with a head that stays more level than the body
            spring(dt, action, speed); body.x += ahead; body.y += leap - sunk; bodyR = rotation(z: pose.bodyPitch + pitchUp, x: sway * 0.07, y: sway * 0.05)
            head += [ahead, leap - 0.6 * sunk, 0] + (rotation(z: 0.6 * pitchUp, x: 0, y: 0) * rest - rest); headR = rotation(z: pose.headPitch + 0.35 * pitchUp, x: 0, y: pose.headYaw + sin(clock * 7) * 0.3 * pose.wobble)
            squashNow += 0.08 * min(1, leap * 5) * min(1, abs(pitchUp) * 4) - 1.3 * sunk
        }
        if loaf {
            bodyR = rotation(z: pose.bodyPitch + rock + cos(2 * stepPhase) * 0.03 * s, x: sway * 0.10, y: pose.headYaw + sway * 0.06 + sin(clock * 7) * 0.3 * pose.wobble)
            headR = bodyR; head = body + bodyR * ([0.200, 0, 0] * loafed)
            if grip > 0 {      // tips right forward and boops it with her nose, bottom in the air
                let c = cos(yaw), k = sin(yaw), spot = SIMD3<Float>(target.x * c + target.y * k, mouthAt, -target.x * k + target.y * c), dive = (spot - (head + headR * tip)) * grip
                body += dive; head += dive
            }
        }
        bow = 0
        let bows = stout && ride < 0.5 && lie == 0
        if bows, grip > 0 {      // hardly any neck: the whole body bows behind the head, instead of the head going out alone
            reachOut()
            let v = head - body, far = length(v), upright = atan2(rest.y, rest.x), near = min(length(rest), 0.56)
            bow = simd_clamp(atan2(v.y, v.x) - upright - pose.bodyPitch, -1.25, 0.2) * 0.85 * grip
            body += v * (max(0, far - near) / far) * grip; bodyR = rotation(z: bow, x: 0, y: 0) * bodyR
        }
        if tailed, suit?.model == nil { stepTail(dt) }; if chicks { stepChick(dt, action) }
        if frog { stepFrog(dt, action, time, progress, speed, target); return }
        if fighter {
            guard grip > 0 else { return }
            let c = cos(yaw), k = sin(yaw); blow = SIMD3<Float>(target.x * c + target.y * k, mouthAt, -target.x * k + target.y * c)
            if action != .peck || fists {
                let from = shoulder(fist == 0 ? 1 : -1), way = blow - from, far = length(way); if far > 0.34 { blow = from + way * (0.34 / far) }      // arms stay as short as they are: he leans in instead
            } else { blow.x = min(blow.x, body.x + (berry ? 0.31 : 0.27)) }
            hit = blow; return
        }
        // Reach: put the beak tip on the dot, as far as the neck allows
        if grip > 0, !bows, !loaf { reachOut() }
        if grip > 0, suit?.model != nil, ride < 0.5, lie == 0 {      // his neck is only as long as it is, so his chest goes down after his head, turning about his back legs
            let hip = SIMD3<Float>(-0.31 * long3, 0.01, 0), root = SIMD3<Float>(0.29 * long3, 0.10, 0), top = head + headR * [-0.03, -0.15, 0], still = body, was = bodyR; var tilt: Float = 0
            func far() -> Float { length(top - body - bodyR * root) }
            while far() > 0.40, tilt > -0.36 { tilt -= 0.02; let r = rotation(z: tilt, x: 0, y: 0) * was; body = still + was * hip - r * hip; bodyR = r }
            let over = far() - 0.40; if over > 0 { let v = top - body - bodyR * root; body += SIMD3<Float>(v.x, 0.35 * v.y, 0) / max(length(v), 0.01) * min(over, 0.40) }
        }
        if suit?.model != nil { stepTail(dt) }      // after the bow, so it stays on
        func reachOut() {
            let c = cos(yaw), k = sin(yaw), spot = SIMD3<Float>(target.x * c + target.y * k, mouthAt, -target.x * k + target.y * c)
            var move = (spot - (head + headR * tip)) * grip
            let neck = head + move - body, reach = length(neck), most: Float = eepy ? 1.28 : 1.05; if reach > most { move += neck * (most / reach - 1) }
            if stoop > 0, necked {      // its head swings down in front of it and never back into its chest
                let n = head + move - body, l = length(rest), out = (max(0.01, l * l - n.y * n.y - n.z * n.z)).squareRoot(); if n.x < out { move.x += (out - n.x) * grip }
            }
            head += move
        }
    }
    private var long3: Float { (animal?.long ?? 1) * flex }
    /// Two legs and next to no neck, like the penguin and the owl. `bow`: how far its body tips forward to peck.
    private var stout: Bool { guard let a = animal else { return false }; return !a.four && !a.swims && !a.fights }
    private var bow: Float = 0
    /// For the checks: where the middle of its tail is in the picture, piece by piece.
    /// For the checks: the top of its head, where hair stands up on Meepso
    var crown: SIMD2<Float> { project(head + headR * [0, 0.30, 0]) }
    var seated: Bool { doing == .sit }
    /// How far to its side the tip of the tail is.
    var tailSide: Float { tail[8].z - tail[0].z }
    var tailSpots: [SIMD2<Float>] { tail.map { project([$0.x, $0.y, $0.z]) } }
    /// For the checks: how far its head is from its body.
    var neckLength: Float { length(head - body) }
    private var squashNow: Float = 1
    private var sat: Float = 0           // how far one of the doodles is down on its bottom
    private var calm: Float = 0          // seconds spent standing about
    private var wag: Float = 0, wagPhase: Float = 0      // Meepso wags her tail while she stands
    /// How long since you last moved, when something is keeping count; nothing while an idle activity is on.
    var waited: Float?
    static let sitsAfter: Float = 5
    /// Meepso wags while she stands, then sits down.
    var settles: Bool { portrait >= 8 }

    // MARK: coming to a stop
    /// What a foot does when it stops walking. One on the ground stays where it is, and one in the air comes down just ahead: no more steps after that, and nothing slides back to where it stood before.
    private struct Stop {
        var from = SIMD4<Float>(), to = SIMD4<Float>(), k: Float = 1, hold: Float = 0      // ahead, up, aside, and how far the toes hang; `hold` is how much of it counts
        var now: SIMD4<Float> { let e = simd_smoothstep(0, 1, k); var v = from + (to - from) * e; v.y = from.y * (1 - e) + (from.y > 0.01 || abs(to.x - from.x) > 0.03 ? 0.030 * sin(.pi * k) : 0); return v }
        func at(_ walking: SIMD4<Float>) -> SIMD4<Float> { hold <= 0 ? walking : walking + (now - walking) * hold }
    }
    private var stops = [Stop](repeating: Stop(), count: 4), striding = false
    /// Where the walk has each foot, from where it stands: worked out by drawing it.
    private func stepping() -> [SIMD4<Float>] {
        let u = uniforms(pixels: 100), slots = [24, 28, 73, 77], was = stops; for n in 0..<4 { stops[n] = Stop(from: .zero, to: .zero, k: 1, hold: 1) }; let v = uniforms(pixels: 100); stops = was
        return slots.map { s in let a = u[s], b = v[s], d = u[s + 3] - v[s + 3]; return [d.x, max(0, d.y), d.z, atan2(a.y, a.x) - atan2(b.y, b.x)] }
    }
    private func stopWalking(_ dt: Float, _ walks: Bool, _ speed: Float) {
        guard eepy, !swims, !rabbit else { return }
        if striding, !walks {
            for (n, w) in stepping().enumerated() {
                var s = Stop(from: w, to: [w.x, 0, 0, 0], k: 0, hold: 1); if w.y > 0.012 { s.to.x = 0.03 } else { s.from.y = 0; s.from.w = w.w }
                if abs(s.to.x) > 0.13 { s.to.x = simd_clamp(s.to.x, -0.05, 0.05) }      // too far apart to stand like that
                stops[n] = s
            }
        }
        striding = walks
        for n in 0..<4 {
            if walks { stops[n].hold *= exp(-dt * 13); if stops[n].hold < 0.01 { stops[n].hold = 0 } } else {
                let slid = pounce == nil ? speed * dt : 0; if stops[n].hold > 0.5, stops[n].k >= 1 || stops[n].from.y < 0.01 { stops[n].from.x -= slid; stops[n].to.x -= slid }      // the last bit of the way, with its feet down
                stops[n].k = min(1, stops[n].k + dt / 0.16)
                // A step round on the spot, or anything that isn't standing, puts the feet back under it
                let set = n == 0 || n == 3 ? 0 : 1; if swing[set] >= 0 || [.sleep, .sit].contains(doing) || ride > 0.1 || lie > 0 || pounce != nil { let f = exp(-dt * 14); stops[n].from *= f; stops[n].to *= f }
            }
        }
    }

    // MARK: turning on the spot
    /// Feet stay where they are on the ground while the body turns, then lift and swing round, one set after the other.
    /// Two legs: right, left. Four legs: opposite corners together. `planted` is the way each set points.
    private var planted: [Float] = [0, 0], swing: [Float] = [-1, -1], swungFrom: [Float] = [0, 0], raised: [Float] = [0, 0], late: Float = 0
    /// For the checks: steps taken so far, how high each set is, and where a foot is on the ground.
    private(set) var turnSteps = 0
    var feetUp: [Float] { raised }
    func track(_ set: Int) -> SIMD2<Float> { let u = uniforms(pixels: 100), f = u[set == 0 ? 27 : 31], c = cos(yaw), k = sin(yaw); return [f.x * c - f.z * k, f.x * k + f.z * c] }
    private var rounding = false      // it has begun to turn on the spot, so it finishes that squarely. The little that is left over from a walk isn't worth a step
    private func stepRound(_ dt: Float, _ on: Bool) {
        func behind(_ n: Int) -> Float { remainder(yaw - planted[n], 2 * .pi) }
        guard on else {      // walking has steps of its own
            for n in 0..<2 { planted[n] += behind(n) * (1 - exp(-dt * 25)); raised[n] *= exp(-dt * 25); swing[n] = -1 }; rounding = false
            return
        }
        late = abs(turning) < 0.6 ? late + dt : 0
        for n in 0..<2 {
            if swing[n] >= 0 {
                swing[n] += dt * (8 + 0.75 * min(abs(turning), 7))      // quicker feet for a quicker turn
                let k = min(swing[n], 1), e = simd_smoothstep(0, 1, k), to = yaw + simd_clamp(turning * 0.07, -0.40, 0.40)      // lands a little ahead of the turn
                planted[n] = swungFrom[n] + remainder(to - swungFrom[n], 2 * .pi) * e; raised[n] = sin(.pi * k)
                if k >= 1 { swing[n] = -1; raised[n] = 0 }
            } else if swing[1 - n] < 0 {
                let d = abs(behind(n)); if d >= abs(behind(1 - n)), d > 0.20 || d > (eepy && !rounding ? 0.17 : 0.03) && late > 0.05 { rounding = true; swing[n] = 0; swungFrom[n] = planted[n]; turnSteps += 1 }
            }
            let d = behind(n), most: Float = 0.95; if abs(d) > most { planted[n] += d - simd_clamp(d, -most, most) }     // legs only twist so far
        }
    }
    private func plant(_ set: Int, _ foot: inout SIMD3<Float>, _ r: inout simd_float3x3, high: Float) {
        let turn = rotation(z: 0, x: 0, y: remainder(yaw - planted[set], 2 * .pi)); foot = turn * foot; foot.y += high * raised[set]; r = turn * r
    }
    /// The sharpest corner in the tail, in degrees, for the checks.
    var tailKink: Float {
        var most: Float = 0
        for n in 1..<8 { let a = tail[n] - tail[n - 1], b = tail[n + 1] - tail[n], p = SIMD3<Float>(a.x, a.y, a.z), q = SIMD3<Float>(b.x, b.y, b.z); if length(p) > 0, length(q) > 0 { most = max(most, acos(simd_clamp(dot(normalize(p), normalize(q)), -1, 1)) * 57.3) } }
        return most
    }
    private var gallop: Float = 0                    // flat out
    /// Long-legged animals on toes or hoofs run at a real gallop as soon as they're quick, not just flat out.
    private var racer: Bool { animal.map { $0.four && !$0.low && !$0.hops && !$0.swims && ($0.stance == .toes || $0.stance == .hoof) } ?? false }
    /// In no hurry: longer, slower steps, as far as it really goes. Set by the scene.
    var sauntering = false
    private var amble: Float = 0
    private var racing = false, pace: Float = 0
    /// Where in the gallop it is, 0 to 1. Back feet land first, then the front ones, then all four are gathered up under it in the air.
    private var beat: Float { let b = stepPhase / (2 * .pi); return b - b.rounded(.down) }
    /// +1 stretched out as the back legs push off, -1 bunched up in the air. Its back bends and straightens with it.
    private var extended: Float { racer ? gallop * cos(2 * .pi * (beat - 0.33)) : 0 }
    private var flex: Float { 1 + 0.10 * extended }
    /// A foot in the gallop, from under its hip: how far ahead, how high, and how far the toes hang back. The second of each pair lands a little later.
    private func footfall(front: Bool, second: Bool) -> (x: Float, y: Float, bend: Float) {
        let down: Float = 0.27, from: Float = (front ? 0.42 : 0.02) + (second ? 0.09 : 0), long = (animal?.tall ?? 0) > 0.2 ? Float(1.25) : 1
        var t = beat - from; t -= t.rounded(.down); let reach = simd_clamp(pace * down / 5.6, 0.22, 0.34) * long, mid: Float = front ? 0.05 : 0.07
        if t < down { return (mid + reach * (1 - 2 * t / down), 0, -0.55 * simd_smoothstep(0.6, 1, t / down)) }
        let k = (t - down) / (1 - down), up = sin(.pi * pow(k, 0.80))      // folds up quickly behind it, then reaches out
        return (mid - reach * cos(.pi * simd_smoothstep(0, 1, k)) - 0.05 * sin(2 * .pi * k), (front ? 0.23 : 0.20) * long * up, -1.25 * up * (1 - k) - 0.55 * (1 - simd_smoothstep(0, 0.25, k)) + 0.25 * simd_smoothstep(0.65, 1, k) * (1 - k) * 3)
    }
    /// How far its pose holds it off the ground, not counting jumps: only the goose flies by itself.
    var aloft: Float { pose.lift }

    private func rotation(z: Float, x: Float, y: Float) -> simd_float3x3 {
        simd_float3x3(simd_quatf(angle: z, axis: [0, 0, 1]) * simd_quatf(angle: y, axis: [0, 1, 0]) * simd_quatf(angle: x, axis: [1, 0, 0]))
    }

    // MARK: Froggo

    /// A jump the scene is moving him through: sinking, pushing off, in the air, landing. `k` runs 0 to 1 through each stage.
    /// `slid` is how far he has moved since his feet were planted, so that they can stay behind.
    struct Jump { var stage: Int, k: Float, height: Float, slid: Float, power: Float }
    var jump: Jump?
    private struct Leg { var slid: Float = 0, heel: Float = 0, trail: Float = 0, tuck: Float = 0, reach: Float = 0, touch: Float = 0 }
    private var onward: Float = 0, heed: Float = 0      // seconds left of looking ahead, and how much he does
    /// A bar to press while lying on a bench: how far along the bench towards its feet, and how high. `strain` is how hard that is just now.
    var bar: SIMD2<Float>?, strain: Float = 0
    private var barAt = SIMD2<Float>(-0.8, 1.2)
    /// 0 is upright and 1 is flat on its back. It sits down facing its feet and leans back until its head is where its tail was.
    private(set) var lie: Float = 0
    private var laid: Float { simd_smoothstep(0, 1, lie) }
    private var perky: Bool { animal.map { !$0.four && !$0.swims } ?? false }      // stands upright, so it only leans back a quarter turn
    private var over: simd_float3x3 { rotation(z: (perky ? 0.5 : 1) * .pi * laid, x: 0, y: 0) }
    private var hinge: SIMD3<Float> { [0, body.y, 0] }
    /// Where a hand goes on the bar, seen from a character that is standing up.
    private func grip(_ side: Float) -> SIMD3<Float> { simd_transpose(over) * (SIMD3<Float>(barAt.x, barAt.y, side * (frog ? 0.48 : 0.44)) - hinge) + hinge }
    /// For the checks: how far each hand or front paw is from its place on the bar, and which way the face and the belly point.
    var onBar: (gap: Float, face: Float, belly: Float) {
        let u = uniforms(pixels: 100); var gap: Float = 0
        for (n, side) in [Float(1), -1].enumerated() {
            let wing = !frog && (!eepy || swims), slot = wing ? 19 + n * 4 : frog ? [76, 80][n] : [27, 31][n]; var at = SIMD3<Float>(u[slot].x, u[slot].y, u[slot].z)
            if wing { let x = u[16 + n * 4]; at += SIMD3<Float>(x.x, x.y, x.z) * 0.40 * x.w }
            gap = max(gap, length(at - grip(side)))
        }
        return (gap, (over * headR.columns.0).y, perky ? (over * bodyR.columns.0).y : -(over * bodyR.columns.1).y)
    }
    /// Which way his head points, as `heading`.
    var facing: Float { yaw - pose.headYaw }
    /// How high the lowest front and back foot are, for the checks.
    var soles: (front: Float, back: Float) { let u = uniforms(pixels: 100); let a = min(u[76].y, u[80].y), b = min(u[27].y, u[31].y); return eepy ? (b, a) : (a, b) }
    /// How far the front feet are ahead of his shoulders.
    var armsOut: Float { let u = uniforms(pixels: 100); return min(u[76].x - u[81].x, u[80].x - u[82].x) }
    private var legs = Leg(), pitchUp: Float = 0, sunk: Float = 0, ahead: Float = 0
    private func hopsPerSecond(_ a: Action, _ speed: Float) -> Float { a == .bite ? 2.6 : simd_clamp(1.35 + speed * 0.12, 1.5, 2.3) }
    private func mix1(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
    /// How high the present hop is, and how far out the tongue is.
    var hopping: Float { leap }
    var tongueOut: Float { simd_length(tongue - head) }
    private var tongue = SIMD3<Float>(), leap: Float = 0, stretch: Float = 0, puff: Float = 0, gaze = GooseRig.apart
    /// Where his eyes rest: one each way.
    private static let apart = SIMD4<Float>(0.140, -0.030, 0.140, -0.030)
    /// Something worth looking at, across and up the screen from his feet in model units. Set by the scene.
    var watching: SIMD2<Float>?
    private var lingers: Float = 0, lastSeen = SIMD3<Float>(), glance: Float = 0, glanceIn = Float.random(in: 2...5), glanceAt = SIMD3<Float>()
    /// How far the pupils are from resting, for the checks, and whether both point the same way.
    var pupils: SIMD4<Float> { gaze }
    static var pupilsApart: SIMD4<Float> { apart }
    /// The goose's poses at a frog's size, with the neck and wings taken out.
    private func crouch(_ p: inout Pose, _ action: Action, _ progress: Float, _ time: Float, _ look: Float, _ rate: inout Float) {
        let hump = sin(min(max(progress, 0), 1) * .pi)
        p.bodyX = -0.04 + (p.bodyX + 0.02) * 0.6; p.headX = 0.04 + (p.headX - 0.20) * 0.5; p.bodyY = 0.235 + (p.bodyY - 0.47) * 0.6; p.headY = 0.645 + (p.headY - 1.21) * 0.6
        p.bodyPitch *= 0.6; p.wingOut = 0; p.flap = 0; p.footPitch = 0
        switch action {
        case .peck: p.bodyX = -0.04; p.headX = 0.07; p.headY = 0.63; p.headPitch = 0.05; p.bodyPitch = 0; p.jaw = 0.42; p.eyeCurve = 1      // the tongue does the work
        case .bite: p.bodyX = -0.04; p.headX = 0.08; p.headPitch = 0.05 * sin(time * 17); p.bodyPitch = 0; p.jaw = 0.42; p.stride = 0.5; p.eyeCurve = 1
        case .eat: let m = GooseRig.munch(time); p.headX = 0.05; p.headY = 0.64; p.headPitch = look * 0.6; p.bodyPitch = 0; p.bodyX = -0.04; p.jaw = 0.42 * m
        case .honk: p.headPitch = 0.12 * min(1, hump * 1.7); p.jaw = 0.75 * min(1, hump * 1.7)
        case .dizzy: p.eye = 1; p.eyeCurve = 1; p.jaw = 0
        case .sleep: p.bodyY = 0.17; p.squash = 0.82; p.headX = 0.06; p.headY = 0.435; p.headPitch = 0; p.footX = 0; p.footY = 0
        case .sit, .play: p.bodyY = 0.20; p.headX = 0.04; p.headY = 0.55; p.footX = 0; p.footY = 0
        case .swim: let m = GooseRig.swim(time); p.bodyY = 0.05; p.headX = 0.06; p.headY = 0.36 - 0.34 * m.dunk; p.headPitch = look * 0.5; p.bodyPitch = 0; p.footY = 0; p.eye = 1; p.eyeCurve = 1     // down to the eyes
        case .fly: p.lift = 0; p.stride = 1.5; p.bodyY = 0.235; p.headX = 0.05; p.headY = 0.645; p.footX = 0; p.footY = 0; p.headPitch = look; p.bodyPitch = 0; p.jaw = 0
        case .run: p.headPitch = look; p.bodyPitch = 0; p.jaw = 0
        case .hop: p.jaw = 0.25
        default: break
        }
    }
    /// Where a jumper's body and legs are in the jump.
    private func spring(_ dt: Float, _ action: Action, _ speed: Float) {
        // Where he is in a jump: the scene's own, or one after another on the spot while something else moves him along
        let go = min(pose.stride, 1.5); var j = jump, drift: Float = 0
        if j == nil, go > 0.05, pose.lift < 0.05 {
            let x = (stepPhase / (2 * .pi)).truncatingRemainder(dividingBy: 1), ends: [Float] = [0, 0.16, 0.30, 0.78, 1], n = x < 0.16 ? 0 : x < 0.30 ? 1 : x < 0.78 ? 2 : 3, k = (x - ends[n]) / (ends[n + 1] - ends[n])
            let far = [.walk, .run, .fly].contains(action) ? min(speed / hopsPerSecond(action, speed), 1.4) : 0, pushed: Float = 0.07 / 0.55
            let along = n == 0 ? 0 : n == 1 ? pushed * k * k : n == 2 ? pushed + (1 - pushed) * k : 1
            drift = far * (along - x - 0.12); j = Jump(stage: n, k: k, height: (0.12 + 0.14 * max(0, go - 0.7)) * min(go * 1.4, 1), slid: far * min(along, pushed), power: min(go * 0.8, 1))
        }
        var tilt: Float = 0, dip: Float = 0, rise: Float = 0, surge: Float = 0, leg = Leg()
        if let j {
            let k = j.k, q = j.power
            func on(_ a: Float, _ b: Float) -> Float { simd_smoothstep(a, b, k) }
            leg.slid = j.slid
            switch j.stage {
            case 0:          // sinks onto folded legs
                dip = 0.085 * on(0, 1); tilt = 0.05 * q * on(0, 1)
            case 1:          // the back legs straighten and throw him up and forward, feet planted, while his front legs shoot out ahead
                dip = 0.085 * (1 - on(0, 0.6)); rise = 0.10 * q * on(0, 1); tilt = q * (0.05 + 0.35 * on(0, 0.9)); leg.heel = on(0, 1); leg.reach = on(0, 0.75)
            case 2:          // an arc at full stretch, tipping over at the top so that his hands lead the way down
                rise = 0.10 * q * (1 - k) + 0.09 * q * k + 4 * j.height * k * (1 - k); tilt = q * (0.40 - 0.76 * on(0.10, 0.95))
                leg.heel = 1; leg.trail = on(0, 0.18); leg.tuck = 0.45 * on(0.60, 1); leg.reach = 1; leg.touch = on(0.70, 1)
            default:         // down on his hands; the back feet swing in behind them, he sinks and settles, and his hands step back under him
                rise = 0.09 * q * (1 - on(0, 0.50)); tilt = -0.36 * q * (1 - on(0.10, 0.65)); dip = 0.100 * q * on(0.25, 0.60) * (1 - on(0.60, 1)); surge = 0.09 * q * sin(.pi * k)
                leg.slid = 0; leg.trail = 1 - on(0.15, 0.50); leg.heel = 1 - on(0.10, 0.45); leg.tuck = 0.45 + 0.55 * on(0, 0.45); leg.reach = 1 - on(0.55, 0.95); leg.touch = 1
            }
        }
        // Softens the seams, and lets him down gently when a jump is cut short
        let soft = 1 - exp(-dt * (j == nil ? 16 : 55)); pitchUp += (tilt - pitchUp) * soft; sunk += (dip - sunk) * soft; leap += (rise - leap) * soft; ahead += (surge + drift - ahead) * soft
        if j != nil { legs = leg } else { let f = exp(-dt * 22); legs.slid *= f; legs.trail *= f; legs.touch *= f; legs.reach *= f; legs.heel *= f }
        if j == nil, leap < 0.0005 { leap = 0 }
    }
    private func stepFrog(_ dt: Float, _ action: Action, _ time: Float, _ progress: Float, _ speed: Float, _ target: SIMD2<Float>) {
        spring(dt, action, speed)
        stretch = max(simd_clamp(pose.lift / 0.42, 0, 1) * (1 - ride), simd_clamp(hop * 2.2, 0, 0.7))
        body.x = pose.bodyX + ahead; body.y = pose.bodyY + height + leap - sunk; body.y += 0.03 * max(raised[0], raised[1]); bodyR = rotation(z: pose.bodyPitch + pitchUp, x: 0.10 * (raised[0] - raised[1]), y: 0); squashNow += 0.10 * min(1, leap * 5) * min(1, abs(pitchUp) * 4) - 1.7 * sunk
        // The head goes with the body, but keeps itself more level
        let neck = rotation(z: pitchUp * 0.6, x: 0, y: 0) * SIMD3<Float>(pose.headX - pose.bodyX, pose.headY - pose.bodyY - 0.45 * sunk, 0)
        head = body + neck + [cos(clock * 7) * 0.05 * pose.wobble, sin(clock * (action == .sleep ? 1.9 : 2.7)) * 0.008 * pose.breath, sin(clock * 7) * 0.07 * pose.wobble]
        headR = rotation(z: pose.headPitch + 0.55 * pitchUp, x: sin(clock * 7) * 0.14 * pose.wobble, y: pose.headYaw)
        let croak: Float = action == .honk ? min(1, sin(min(progress, 1) * .pi) * 1.5) : action == .sleep ? 0.45 * max(0, sin(clock * 1.9)) : action == .swim ? 0.7 * GooseRig.swim(time).splash : 0
        puff += (croak - puff) * (1 - exp(-dt * 16))
        // His eyes point apart, even while he follows you, until something needs looking at. Then both turn to that very spot
        let c = cos(yaw), k = sin(yaw), view = axes(yaw)
        func here(_ v: SIMD2<Float>, _ y: Float) -> SIMD3<Float> { [v.x * c + v.y * k, y, -v.x * k + v.y * c] }
        var spot: SIMD3<Float>?
        switch action {
        case .peck, .bite, .eat, .wake: spot = here(target, mouthAt); lingers = action == .wake ? 0.2 : 0.45
        case .shoot, .slash: spot = watching == nil ? body + [2.5, 0.2, 0.2] : nil; lingers = 0.3
        case .sleep, .dizzy, .honk: lingers = 0; glance = 0
        default: break
        }
        if spot == nil, let w = watching, action != .sleep, action != .dizzy { spot = view.0 * w.x + view.1 * w.y + view.2 * 0.8; lingers = 0.3 }
        if let s = spot { lastSeen = s; glance = 0 } else if lingers > 0 { lingers -= dt; spot = lastSeen }
        // Standing about, something catches his eye now and then: you, the dot, or a spot on the ground or in the air
        if spot == nil, [.idle, .sit, .look].contains(action) {
            glanceIn -= dt
            if glanceIn <= 0 {
                glance = .random(in: 0.7...1.6); glanceIn = glance + .random(in: 2.5...7); let a = Float.random(in: 0...(2 * .pi))
                switch Int.random(in: 0..<4) { case 0: glanceAt = head + view.2 * 4; case 1: glanceAt = here(target, mouthAt); case 2: glanceAt = view.0 * cos(a) * 1.8 + view.1 * 1.9 + view.2; default: glanceAt = here([cos(a) * 1.4, 0.5 + abs(sin(a))], 0) }
            }
            if glance > 0 { glance -= dt; spot = glanceAt }
        } else { glance = 0 }
        var want = GooseRig.apart
        if action == .dizzy { want = [cos(clock * 9) * 0.13, sin(clock * 9) * 0.19, cos(clock * 9 + 2) * 0.13, -sin(clock * 9 + 2) * 0.19] } else if let s = spot {
            for n in 0..<2 {
                // The point of the eyeball that faces the spot, as seen from in front of him, and never over the edge
                let side: Float = n == 0 ? 1 : -1, size = SIMD3<Float>(0.25, 0.375, 0.27), v = simd_transpose(headR) * (s - head) - SIMD3<Float>(0.10, 0.44, 0.255 * side), way = v / size
                let across = max(way.x, 0.01), flat = sqrt(across * across + way.z * way.z)
                want[n * 2] = 0.68 * way.z / flat * size.z * side
                want[n * 2 + 1] = simd_clamp(0.70 * way.y / sqrt(flat * flat + way.y * way.y) * size.y, -0.105, 0.24)     // any lower and his cheeks would hide them
            }
        }
        gaze += (want - gaze) * (1 - exp(-dt * (spot == nil ? 9 : 38)))
        // The tongue goes to the dot, so the head can stay where it is
        let mouth = head + headR * (tip3 - [0.05, 0, 0])
        if grip > 0 {
            var way = here(target, mouthAt) - mouth
            let long = length(way), most: Float = 2.2; if long > most { way *= most / long }
            tongue = mouth + way * grip
        } else { tongue = mouth }
    }
    private var tip3: SIMD3<Float> { tip }
    private func amphibian(_ u: inout [SIMD4<Float>]) {
        let holds = holding == 1 || holding > 2, e = simd_smoothstep(0, 1, stretch), up = height + pose.footY
        u[13] = SIMD4(body, 0.2); u[14] = SIMD4(body + bodyR * [0.01, 0.015, 0], 0.2); u[15] = SIMD4(body + bodyR * [0.01, 0.415, 0], 0.2)
        for n in 0..<2 {
            let side: Float = n == 0 ? 1 : -1
            // Back legs: folded at his sides, planted while he pushes off, trailing, then tucked up to land on. `e` is any other kind of flying
            let hip = body + bodyR * [-0.10, -0.07, side * 0.20], sits = SIMD3<Float>(0.02 + pose.footX, 0.050 + up, side * 0.37)
            let trailing = body + bodyR * [-0.62, -0.16, side * 0.22], tucked = body + bodyR * [0.05, -0.17, side * 0.35]
            var foot = mix(mix(sits - [legs.slid, 0, 0], trailing, t: legs.trail), mix(sits, tucked, t: legs.trail), t: legs.tuck)
            foot = mix(foot, body + bodyR * [-0.56, -0.17, side * 0.23], t: e)
            let leg = foot - hip, far = length(leg), longest: Float = 0.60; if far > longest { foot = hip + leg * (longest / far) }
            foot.y = max(foot.y, 0.050)
            let straight = simd_smoothstep(0.24, 0.56, min(far, longest)), knee = mix(hip + [0.13, 0.03, side * 0.13], (hip + foot) / 2 + [0, 0.02, side * 0.05], t: straight)
            let sole = max(e, legs.heel * mix1(0.32, 1, legs.trail))
            var tread = rotation(z: -2.5 * sole, x: 0, y: -side * 0.75 * (1 - sole)); if lie == 0 { plant(n, &foot, &tread, high: 0.09) }
            if lie > 0 { foot = mix(foot, body + bodyR * [-0.36, -0.20, side * 0.34], t: laid); tread = rotation(z: -1.1 * laid, x: 0, y: 0) * tread }
            put4(&u, 24 + n * 4, tread, foot); u[32 + n] = SIMD4(hip, 0); u[83 + n] = SIMD4(knee, 0)
            // Front legs: together in the middle, stretched out ahead of his chin, or already down out there
            let shoulder = body + bodyR * [0.13, -0.03, side * 0.12], grounded = SIMD3<Float>(0.27 + pose.footX - legs.slid, 0.040 + up, side * 0.105)
            let out = mix(body + bodyR * [0.62, -0.10, side * 0.20], SIMD3<Float>(0.52, 0.040 + up, side * 0.20), t: legs.touch)
            var hand = mix(grounded, out, t: legs.reach); hand.y += 0.10 * legs.reach * (1 - legs.reach) * 2
            hand = mix(hand, body + bodyR * [0.33, -0.15, side * 0.16], t: e); hand.y = max(hand.y, 0.040)
            var r = rotation(z: -0.5 * e + 0.30 * legs.reach * (1 - legs.touch), x: 0, y: -side * 0.2)
            if n == busyHand, holds { hand = self.hand().0 + [0, 0, n == 0 ? -0.05 : 0.05]; r = matrix_identity_float3x3 }
            if pose.keys > 0.02 { hand = mix(hand, body + bodyR * [0.42, 0.02 + tap(n), side * 0.19], t: pose.keys); r = matrix_identity_float3x3 }
            if lie > 0 { hand = mix(hand, grip(side), t: laid); r = matrix_identity_float3x3 }
            if !(n == busyHand && holds), pose.keys <= 0.02, lie == 0 { plant(1 - n, &hand, &r, high: 0.08) }
            put4(&u, 73 + n * 4, r, hand); u[81 + n] = SIMD4(shoulder, 0)
        }
        let mouth = head + headR * (tip - [0.05, 0, 0])
        u[69] = SIMD4(mouth, 0); u[70] = SIMD4(tongue, grip > 0.02 ? grip : 0); u[71] = gaze; u[72] = [puff, simd_clamp(dot(simd_normalize(SIMD2<Float>(headR.columns.0.x, headR.columns.0.z)), SIMD2<Float>(sin(yaw), cos(yaw))) * 1.25, -1, 1), holds ? 1 : 0, 0]
    }

    // MARK: Eepysaurus

    /// Four legs, a long body and a chick to look after: the goose's poses, adjusted.
    private var behind: Float { chicks ? 0.25 : 0.17 }
    private func settle(_ p: inout Pose, _ action: Action, _ progress: Float, _ look: Float, _ side: Float, _ rate: inout Float) {
        p.bodyX -= behind; p.bodyY += 0.08; p.headX += 0.07; p.bodyPitch *= 0.6
        switch action {
        case .look where chicks:      // round to see how the chick is getting on
            let k = simd_smoothstep(0, 0.22, progress) * (1 - simd_smoothstep(0.80, 1, progress))
            p.headYaw = -side * 2.8 * k; p.headPitch = look * (1 - k) - 0.02 * k; p.headX -= 0.05 * k; rate = 9
        case .sleep:     // down on its belly, neck stretched out to one side, chin on its front paws
            if doze < 0.1 { curled = side }
            p.bodyX = -0.32 - 0.28 * doze; p.bodyY = 0.31; p.squash = 0.97; p.headX = 0.27; p.headY = 0.37; p.headPitch = 0.10; p.headYaw = -curled * 1.05; p.footX = 0; p.footY = 0
        case .sit, .play: p.bodyY = 0.36; p.headY = 1.02; p.footX = 0; p.footY = 0
        case .swim: p.headY += 0.08; p.footY = 0
        case .run where racing, .fly:       // no wings, so flat out it gallops: low and stretched, front legs together, then the back ones
            p = Pose(); p.bodyX -= behind; p.bodyY += 0.04; p.bodyPitch = -0.05; p.headX += 0.27; p.headY -= 0.15; p.headPitch = look; p.stride = 1.5; p.jaw = 0.12; rate = 16
        case .hop: p.footPitch = 0
        case .wake: p.headY -= 0.10 * sin(min(progress, 1) * .pi); rate = 9      // never in a hurry to get up
        default: break
        }
    }
    /// Swimming through the air: level, head in line with the body, up and down a little all the time. It dips to reach the ground and sinks low to sleep.
    /// How a swimmer gets along: a wave from side to side that starts small at the nose, grows on its way back, and pushes with the tail.
    private var wave: Float = 0, push: Float = 0.4, bank: Float = 0
    private func paddle(_ dt: Float, _ action: Action, _ speed: Float) {
        let going = [.walk, .run, .fly, .bite].contains(action), want: Float = action == .sleep ? 0.25 : going ? 1 : 0.45
        push += (want * (1 - ride) - push) * (1 - exp(-dt * 4))
        wave += dt * 2 * .pi * (action == .sleep ? 0.28 : going ? simd_clamp(0.85 + 0.17 * speed, 1.0, 2.1) : 0.55)
        bank += (simd_clamp(turning * 0.085, -0.42, 0.42) * (1 - ride) - bank) * (1 - exp(-dt * 8))
    }
    /// Which way its spine points at `back`: 0 at the nose, 1 where the tail begins, 5 at its tip. Compared with where it is going, to its right.
    private func drift(_ back: Float) -> Float { push * (0.11 + 0.60 * (1 - exp(-0.60 * back))) * sin(wave - 0.52 * back) }

    /// For the checks: how far to its right its nose and the tip of its tail are, and how high its body is.
    var spine: (nose: Float, tip: Float, height: Float) { ((head + headR * tip).z, tail[8].z, body.y) }

    private func float(_ p: inout Pose, _ action: Action) {
        let ahead = simd_clamp(p.headX - p.bodyX - 0.46, -0.2, 0.2), above = simd_clamp(p.headY - p.bodyY - 0.66, -0.3, 0.2), bob = sin(clock * 1.7)
        if action == .sleep { p.bodyX = -0.19; p.headYaw = 0; p.headPitch = -0.10 }
        p.bodyY = 0.40; p.footX = 0; p.footY = 0
        p.headX = p.bodyX + animal!.poise.x + 0.5 * ahead; p.headY = p.bodyY + animal!.poise.y + 0.4 * above
        switch action {
        case .swim: p.lift = 0; p.bodyY = 0.24; p.headY -= 0.16
        case .peck, .bite, .eat: p.lift = 0.10; p.bodyPitch = 1.2 * p.bodyPitch; p.headPitch *= 0.75
        case .sleep: p.lift = 0.06 + 0.025 * sin(clock * 0.9)
        case .sit, .play: p.lift = 0.18 + 0.02 * bob
        case .fly: p.lift = 0.40; p.bodyPitch = 0.04 * bob
        default: p.lift = 0.30 + 0.035 * bob; p.headPitch += 0.06; p.bodyPitch += 0.04 * cos(clock * 1.7)
        }
    }
    private var tail = [SIMD4<Float>](repeating: .zero, count: 9)      // joints, w = radius
    private var bend = [Float](repeating: 0, count: 8), bendSpeed = [Float](repeating: 0, count: 8)   // which way each piece points, compared with the body
    private var dip = [Float](repeating: 0.5, count: 8), dipSpeed = [Float](repeating: 0, count: 8)   // how far down each piece points
    private var facedBefore: Float?
    /// Where the tip of the tail points, compared with the body: 0 is straight back.
    var tailBend: Float { bend[7] }
    var tailTip: SIMD2<Float> { project([tail[8].x, tail[8].y, tail[8].z]) }
    /// A heavy chain: each piece follows the one before it a little late, so a turn or a step runs down to the tip.
    private func stepTail(_ dt: Float) {
        let turned = remainder(yaw - (facedBefore ?? yaw), 2 * .pi); facedBefore = yaw
        let s = min(pose.stride, 1.5) * (1 - ride), air = simd_clamp(pose.lift / 0.42, 0, 1) * (1 - ride), lift = max(air, simd_clamp((pose.stride - 1) * 1.1, 0, 0.55)), curl: Float = -curled
        let hang: [Float] = [0.24, 0.50, 0.74, 0.90, 0.88, 0.66, 0.34, -0.02]      // down off the hips, then level along the ground, tip just up
        let mine = suit?.tail, plumes = plumed
        let steps = max(1, Int((dt * 120).rounded(.up))), h = dt / Float(steps)
        for _ in 0..<steps {
            for n in 0..<8 {
                let f = Float(n), w = 30 - 1.5 * f, grow = 0.4 + 0.6 * f / 7     // the tip is lighter and swings further
                bend[n] -= turned / Float(steps)                                 // left behind when the body turns
                let before = n == 0 ? 0 : bend[n - 1]
                let swish = (0.085 * sin(clock * 1.25 - f * 0.50) * (1 - s * 0.6) + 0.22 * s * sin(stepPhase - f * 0.62)) * grow * (1 - doze) + (flops ? (n < 3 ? 0.72 : 0.05) : 0.60 * (0.15 + 0.85 * f / 7)) * curl * doze
                let sweep = sat > 0.01 ? swish + (n == 0 ? 0 : 0.22) * curl * sat : swims ? drift(1 + f * 0.55) - before : swish
                bendSpeed[n] += (w * w * (before + sweep * (1 - 0.6 * ride) - bend[n]) - 1.15 * w * bendSpeed[n]) * h
                bend[n] += bendSpeed[n] * h
                let most: Float = n == 0 ? 0.40 + (flops ? 0.4 * doze : 0) : 0.32 + (flops ? 0.35 : 0.2 * f / 7) * doze, off = bend[n] - before; if abs(off) > most { bend[n] = before + simd_clamp(off, -most, most); bendSpeed[n] *= 0.6 }
                var want = simd_mix((mine.map { 0.35 - $0.rise * (f + 0.6) / 5.5 } ?? hang[n]) * (1 - (mine == nil ? 0.65 : 0.96) * doze), 0.10 + 0.06 * f * sin(clock * 5 - f * 0.6) * air, lift) + (pose.bodyPitch + bow) * 0.7 + 0.07 * s * sin(2 * stepPhase - f * 0.7)
                if !plumes.isEmpty { want += (plumes[n].dip - (0.35 - mine!.rise * (f + 0.6) / 5.5)) * (1 - doze) * (1 - lift) }
                if swims { want = 0.03 + pose.bodyPitch * 0.7 + 0.03 * sin(clock * 1.7 - f * 0.5) }
                want = simd_mix(want, max(0, 1.25 - 0.35 * f), sat)      // laid out on the ground behind her
                want = simd_mix(want, -0.75 + 0.10 * f, ride); want = simd_mix(want, -0.12 - 0.05 * f, laid)      // on its back the tail droops off the end of the bench
                dipSpeed[n] += (w * w * (want - dip[n]) - 1.3 * w * dipSpeed[n]) * h; dip[n] += dipSpeed[n] * h
            }
        }
        if let a = suit {
            guard let t = a.tail else { return }; let fluffy = plumed, short: Float = portrait == 8 ? (1 - 0.42 * simd_clamp((pose.stride - 1) * 2, 0, 1)) * (a.model != nil ? 1 - 0.24 * sat - 0.30 * min(1, 5 * snooze * (1 - snooze) + 2 * sat * (1 - sat)) : 1) : 1      // streaming straight out behind, Chili's would leave the picture, and so would the model's when he sits
            var at = body + bodyR * mix(a.model != nil ? SIMD3<Float>(-0.42, 0.144, 0) : a.four || a.swims ? SIMD3<Float>(-a.body.x * a.long + 0.05, 0.06, 0) : [-0.20, -0.16, 0], [-0.20, a.four ? 0.02 : -0.10, 0], t: ride)
            for n in 0..<9 {
                let f = Float(n) / 8, tilt = wag * (0.10 + 0.56 * min(1, f * 2.2)) * sin(wagPhase - f * 1.5), r = t.root + (t.tip - t.root) * f + t.bush * sin(.pi * pow(f, 0.8)) + (fluffy.isEmpty ? 0 : fluffy[n].thick); tail[n] = SIMD4(at, r * (1 - 0.3 * ride)); if n == 8 { break }
                at += (SIMD3<Float>(-cos(bend[n]) * cos(dip[n]), -sin(dip[n]), -sin(bend[n]) * cos(dip[n])) * cos(tilt) + [0, 0, sin(tilt)]) * 0.095 * t.long * short * (1 - 0.35 * ride); if ride < 0.5 { at.y = max(at.y, r + 0.02) }
            }
            return
        }
        let size: [Float] = [0.235, 0.190, 0.150, 0.118, 0.092, 0.070, 0.052, 0.037, 0.024], piece: Float = 0.108 * (1 - 0.60 * ride), thin = 1 - 0.45 * ride
        var at = body + bodyR * mix(SIMD3<Float>(-0.33, 0.02, 0), [-0.17, 0.02, 0], t: ride)
        for n in 0..<9 {
            tail[n] = SIMD4(at, size[n] * thin); if n == 8 { break }
            at += SIMD3<Float>(-cos(bend[n]) * cos(dip[n]), -sin(dip[n]), -sin(bend[n]) * cos(dip[n])) * piece
            if ride < 0.5 { at.y = max(at.y, size[n + 1] + 0.012) }              // it lies on the ground, not in it
        }
    }
    /// The two doodles' tails: how each piece lies (down is positive) and how thick the hair on it is. Chili's goes up and falls over like a fountain, Meepso's sweeps back and up.
    private var plumed: [(dip: Float, thick: Float)] { suit?.model != nil ? (portrait == 9 ? GooseRig.modelPlume : GooseRig.modelTail) : portrait == 8 ? GooseRig.fountain : portrait == 9 ? GooseRig.feather : [] }
    private static let modelTail: [(dip: Float, thick: Float)] = [-1.14, -0.88, 0, 0.88, 1.19, 1.22, 1.24, 1.25, 1.25].map { ($0, 0.08) }
    private static let modelPlume: [(dip: Float, thick: Float)] = [-0.10, -0.45, -0.70, -0.88, -0.98, -1.05, -1.10, -1.12, -1.12].map { ($0, 0.08) }
    private static let fountain: [(dip: Float, thick: Float)] = [(-1.40, 0), (-1.40, 0.045), (-0.90, 0.105), (-0.10, 0.145), (0.65, 0.165), (1.15, 0.170), (1.38, 0.165), (1.45, 0.140), (1.45, 0.070)]
    private static let feather: [(dip: Float, thick: Float)] = [(-0.15, 0.010), (-0.35, 0.035), (-0.60, 0.070), (-0.85, 0.095), (-1.05, 0.100), (-1.20, 0.085), (-1.25, 0.055), (-1.25, 0.020), (-1.25, 0)]
    private var curled: Float = 1                    // the side it curls to, so that you see its face
    /// Long legs don't fold up under it: it sleeps on its side, legs out together, tail along behind them.
    private var flops: Bool { animal.map { $0.four && $0.tall > 0.2 } ?? false }
    /// Meepso sleeps on her back with her legs in the air, unless there is something on it.
    private var supine: Bool { portrait == 9 && kind(.back) == 0 }
    private var snooze: Float { swims ? 0 : doze * (1 - ride) }
    /// How out of breath it is. A dog's tongue hangs out while it is.
    private(set) var pant: Float = 0
    private var onTheGo: Float = 0, still: Float = 0, panting: Float = 0      // seconds moving without a break, seconds since it stopped, and seconds of panting left
    private var doze: Float = 0, glee: Float = 0, chickPhase: Float = 0
    /// What the chick gets up to on its own, picked at random.
    enum Antic: String, CaseIterable {
        case jump, flap, spin, flip, peck, stroll, wiggle, look, wave, sit, stretch
        var lasts: Float { switch self { case .jump: return 1.6; case .flap: return 1.3; case .spin: return 0.9; case .flip: return 0.8; case .peck: return 1.5; case .stroll: return 3.2; case .wiggle: return 1.6; case .look: return 2.2; case .wave: return 1.5; case .sit: return 2.6; case .stretch: return 1.4 } }
    }
    private(set) var antic: Antic?
    private var anticTime: Float = 0, anticWait = Float.random(in: 0.6...2), lastAntic: Antic?
    func perform(_ a: Antic) { antic = a; lastAntic = a; anticTime = 0 }
    private func stepChick(_ dt: Float, _ action: Action) {
        if let a = antic { anticTime += dt * (action == .sleep ? 3 : 1); if anticTime >= a.lasts { antic = nil; anticWait = .random(in: 0.5...3) }; return }
        if action == .sleep { return }
        anticWait -= dt; if anticWait > 0 { return }
        // It keeps its feet down on a fast ride, and has less room when something else is up there
        let hangingOn = action == .run || action == .fly, cramped = ride > 0.3 || kind(.back) > 0
        let choices = hangingOn ? [Antic.flap, .look, .wiggle, .sit, .wave] : Antic.allCases.filter { !cramped || ($0 != .stroll && $0 != .flip) }
        perform(choices.filter { $0 != lastAntic }.randomElement()!)
    }
    private struct Trick { var along: Float = 0, up: Float = 0, turn: Float = 0, pitch: Float = 0, roll: Float = 0, right: Float = 0, left: Float = 0, tall: Float = 1, shut = false }
    private var trick: Trick {
        var k = Trick(); guard let a = antic else { return k }
        let t = anticTime, f = min(t / a.lasts, 1), ease = f * f * (3 - 2 * f), on = simd_smoothstep(0, 0.18, t) * (1 - simd_smoothstep(a.lasts - 0.22, a.lasts, t))
        func both(_ w: Float) { k.right = w; k.left = w }
        switch a {
        case .jump: let x = (t / 0.4).truncatingRemainder(dividingBy: 1), arc = 4 * x * (1 - x); k.up = 0.26 * arc; k.tall = 1 + (0.24 * arc - 0.14) * on; both(0.75 * arc)
        case .flap: k.up = 0.11 * on + 0.015 * sin(t * 40) * on; both((0.35 + 0.75 * sin(t * 40)) * on)
        case .spin: k.turn = 2 * .pi * ease; k.up = 0.10 * sin(.pi * f); both(0.6 * on)
        case .flip: k.pitch = 2 * .pi * ease; k.up = 0.34 * sin(.pi * f); both(0.5 * on)
        case .peck: k.pitch = -on * (0.25 + 0.55 * max(0, sin(t * 13))); both(-0.3 * on)
        case .stroll: k.along = 0.15 * sin(2 * .pi * f); k.roll = 0.16 * sin(t * 14) * on; k.up = 0.02 * abs(sin(t * 14)) * on; k.turn = 0.35 * cos(2 * .pi * f) * on
        case .wiggle: k.roll = 0.30 * sin(t * 15) * on; k.tall = 1 - 0.05 * on; both(0.35 * on)
        case .look: k.turn = 0.95 * sin(2 * .pi * f) * on; k.tall = 1 + 0.06 * on
        case .wave: k.right = (0.95 + 0.35 * sin(t * 17)) * on; k.roll = 0.10 * on
        case .sit: k.tall = 1 - 0.15 * on; both(-0.55 * on); k.shut = on > 0.5
        case .stretch: k.tall = 1 + 0.17 * on; both(1.0 * on); k.shut = on > 0.6
        }
        return k
    }
    /// The middle of the chick, on the picture.
    var chickSpot: SIMD2<Float> { let u = uniforms(pixels: 100); return project(SIMD3(u[72].x, u[72].y, u[72].z) + 0.17 * SIMD3(u[70].x, u[70].y, u[70].z)) }
    /// How excited the chick is.
    private func cheer(_ a: Action) -> Float {
        switch a {
        case .sleep: return -0.3
        case .fly, .honk, .hop, .dance, .wake, .peck, .bite, .shoot, .slash: return 1
        case .run, .swim, .look, .eat: return 0.6
        default: return 0.12
        }
    }
    private func put4(_ u: inout [SIMD4<Float>], _ i: Int, _ r: simd_float3x3, _ p: SIMD3<Float>) { u[i] = SIMD4(r.columns.0, 0); u[i+1] = SIMD4(r.columns.1, 0); u[i+2] = SIMD4(r.columns.2, 0); u[i+3] = SIMD4(p, 0) }
    /// Daisy's four stubs. They step on the ground, and go up with her when she tips over.
    private func stubs(_ u: inout [SIMD4<Float>]) {
        let holds = holding == 1 || holding > 2, g = loafed, axis = normalize(SIMD3<Float>(0.74, 0.67, 0)), ring = body + bodyR * ([0.01, 0.0, 0] * g)
        u[13] = SIMD4(ring - bodyR * axis * 0.2, 1.98 * g); u[14] = SIMD4(ring, 0); u[15] = SIMD4(ring + bodyR * axis * 0.001, 0)
        for n in 0..<4 {
            let side: Float = n % 2 == 0 ? 1 : -1, front = n < 2, ph = stepPhase + (n == 0 || n == 3 ? 0 : .pi)
            var hip = body + bodyR * ([front ? 0.30 : -0.36, -0.24, side * 0.235] * g), r = bodyR
            let under = body + bodyR * ([front ? 0.31 : -0.37, -0.445, side * 0.255] * g), floor = 0.098 * g + height
            var foot = under; foot.y = max(floor, under.y > floor + 0.05 ? under.y - 0.05 : floor)
            let kept = stops[n].at([-cos(ph) * 0.085 * s2, max(0, sin(ph)) * 0.070 * s2, 0, 0]); foot += SIMD3(kept.x, kept.y, kept.z)
            if n == busyHand, holds { foot = hand().0 + [0, 0, n == 0 ? -0.06 : 0.06]; hip = body + bodyR * ([0.34, -0.10, side * 0.34] * g) }
            else if front, pose.keys > 0.02 { hip = mix(hip, body + bodyR * [0.40, -0.27, side * 0.21], t: pose.keys); foot = mix(foot, body + bodyR * [0.62, -0.27 + tap(n), side * 0.23], t: pose.keys) }
            else if lie > 0 { hip = mix(hip, body + bodyR * ([front ? 0.24 : -0.36, -0.30, side * 0.27]), t: laid); foot = mix(foot, front ? grip(side) : under, t: laid) }
            else { r = matrix_identity_float3x3; plant(n == 0 || n == 3 ? 0 : 1, &foot, &r, high: 0.07) }
            put4(&u, [24, 28, 73, 77][n], r, foot); u[[32, 33, 81, 82][n]] = SIMD4(hip, 0)
        }
        u[92] = [1, pose.headYaw, holds ? 1 : 0, kind(.feet) > 0 && ride < 0.5 ? 1 : 0]
    }
    private func dinosaur(_ u: inout [SIMD4<Float>]) {
        if loaf { stubs(&u); return }
        let long = (animal?.long ?? 1) * flex * (1 - (chicks ? 0.40 : 0.25) * ride), stand = simd_mix(-behind - 0.02, standing ? -0.06 : -0.15, ride), holds = holding == 1 || holding > 2
        let base = body + bodyR * mix(mix(SIMD3<Float>(0.29 * long, 0.10 * squashNow, 0), [0.42, 0.02, 0], t: portrait == 9 && suit?.model == nil ? sat : 0), [0.34, -0.03, 0], t: snooze), top = head + mix(headR * [-0.03, -0.15, 0], [-0.14, -0.12, -0.05 * curled], t: snooze)
        u[13] = SIMD4(base, 0.225 - 0.045 * snooze); u[14] = SIMD4((base + top) / 2 + bodyR * [0.02, 0, 0], 0.190 - 0.045 * snooze); u[15] = SIMD4(top, 0.200 - 0.045 * snooze)
        let feet = [24, 28, 73, 77], hips = [32, 33, 81, 82]
        for n in 0..<4 {
            let side: Float = n % 2 == 0 ? 1 : -1, front = n < 2, x: Float = (animal == nil ? (front ? 0.30 : -0.30) : front ? 0.35 : -0.34) * long, trot: Float = n == 0 || n == 3 ? 0 : .pi, bound: Float = (front ? 0 : .pi) + (side > 0 ? 0 : 0.55), four: Float = animal != nil && front ? 0.5 * .pi * (1 - simd_smoothstep(0.95, 1.30, pose.stride)) * (1 - gallop) : 0, ph = stepPhase + trot + four + remainder(bound - trot, 2 * .pi) * gallop, reach: Float = front ? -0.55 : 0.55
            let hip = body + bodyR * [x, -0.09 - (front ? 0.07 * snooze : 0), side * (0.165 + (front ? 0.05 * snooze : 0))]
            let rests = SIMD3<Float>(stand + x + pose.footX * reach, 0.05 + pose.footY + height, side * (animal == nil ? 0.170 : animal!.low ? 0.385 : 0.150))
            var foot = rests + SIMD3<Float>(-cos(ph) * (0.115 + 0.085 * gallop + 0.045 * amble) * s2, max(0, sin(ph)) * (0.085 + 0.05 * gallop) * s2, 0), bend = animal == nil ? max(0, sin(ph)) * 0.25 * s2 : max(0, sin(ph)) * (0.10 - 0.85 * (0.5 + 0.5 * cos(ph))) * s2
            if racer, gallop > 0.001 {
                let b = footfall(front: front, second: side < 0), at = SIMD3<Float>(hip.x + b.x, 0.05 + height + b.y, side * (front ? 0.105 : 0.175))      // the back feet swing past outside the front ones
                foot = mix(foot, at, t: gallop); bend = b.bend * gallop
            }
            let kept = stops[n].at(SIMD4(foot - rests, bend)); foot = rests + SIMD3(kept.x, kept.y, kept.z); var r = rotation(z: kept.w, x: 0, y: 0)
            let low = animal?.low == true; if low { foot.x += front ? 0.07 : -0.03; r = rotation(z: 0, x: 0, y: -side * (front ? 0.60 : 0.85)) * r }      // feet well out to the sides, toes pointing outwards
            foot += SIMD3<Float>(front ? 0.12 : -0.06, 0, side * (front ? 0.12 : 0.15) * (low ? 0.1 : 1)) * snooze      // paws out in front, back legs folded beside it
            if sat > 0.01 { let under = hip.x + (front ? 0.06 : 0.30); foot.x += (under - foot.x) * sat; foot.z += side * (front ? 0 : 0.09) * sat }      // front legs straight under her shoulders, back feet beside her
            if flops, snooze > 0 {      // on his side: the front legs reach out ahead, the back ones lie across, one of each on top of the other
                let above = side == -curled, lies = SIMD3<Float>(front ? (above ? 0.56 : 0.20) : (above ? -0.12 : -0.46), (above ? 0.17 : 0.075) + (above ? 0.10 : 0) * sin(.pi * snooze), curled * (front ? (above ? 0.64 : 0.82) : (above ? 0.54 : 0.70)))
                let hip = body + bodyR * [x, -0.05, side * 0.15], y = normalize(hip - lies), z = normalize(cross(SIMD3<Float>(1, 0, 0), y)), flat = simd_float3x3(cross(y, z), y, z) * rotation(z: -0.85, x: 0, y: 0)      // paws hang loose along the legs
                let up = body + bodyR * (front ? [0.36, -0.40, side * 0.20] : [-0.62, -0.60, side * (0.27 + 0.02 * sin(clock * 0.9 + side))]), limp = bodyR * rotation(z: front ? -1.5 : -0.35, x: 0, y: 0)
                let first = supine || above ? snooze : 1 - (1 - snooze) * (1 - snooze); foot = mix(foot, supine ? up : lies, t: first); let turned = simd_slerp(simd_quatf(r), simd_quatf(supine ? limp : flat), snooze); r = simd_float3x3(turned)
            }
            if pounced > 0.01, !rabbit {      // in the middle of a pounce: front legs out ahead, back legs trailing
                let long = max(0.2, hip.y - rests.y), out = hip + bodyR * ((front ? SIMD3<Float>(0.66, -0.58, side * 0.02) : [-0.70, -0.60, side * 0.02]) * long)
                foot = mix(foot, SIMD3(out.x, max(out.y, 0.05), out.z), t: pounced); r = simd_float3x3(simd_slerp(simd_quatf(r), simd_quatf(rotation(z: front ? 0.10 : -1.15, x: 0, y: 0)), pounced))
            }
            if rabbit {      // back legs push, trail and swing in under it; front legs reach out and land first
                let trailing = body + bodyR * [-0.58, -0.22, side * 0.15], tucked = body + bodyR * [0.06, -0.26, side * 0.20], ground = foot
                if front {
                    let out = mix(body + bodyR * [0.50, -0.20, side * 0.10], SIMD3<Float>(ground.x + 0.24, 0.05 + height, side * 0.12), t: legs.touch)
                    foot = mix(ground - [legs.slid, 0, 0], out, t: legs.reach); foot.y += 0.12 * legs.reach * (1 - legs.reach)
                } else {
                    foot = mix(mix(ground - [legs.slid, 0, 0], trailing, t: legs.trail), mix(ground, tucked, t: legs.trail), t: legs.tuck)
                    r = rotation(z: -1.9 * legs.heel * mix1(0.32, 1, legs.trail) * (1 - 0.7 * legs.tuck), x: 0, y: 0)
                }
                let leg = foot - hip, far = length(leg), longest: Float = front ? 0.66 : 0.54; if far > longest { foot = hip + leg * (longest / far) }; foot.y = max(foot.y, 0.05)
            }
            if n == busyHand, holds {   // this paw holds something
                foot = hand().0 + [0, 0, n == 0 ? -0.06 : 0.06]; let y = normalize(hip - foot), z = normalize(cross(SIMD3<Float>(1, 0.2, 0), y)); r = simd_float3x3(cross(y, z), y, z)
            }
            if front, pose.keys > 0.02 {
                let up = body + bodyR * [0.62 * long + 0.10, -0.02 + tap(n), side * 0.15]; foot = mix(foot, up, t: pose.keys); r = matrix_identity_float3x3
            }
            if lie > 0 {      // on its back: front paws on the bar, back legs bent and in the air
                let k = laid; foot = front ? mix(foot, grip(side), t: k) : mix(foot, body + bodyR * [-0.56 * long, -0.17 - 0.05 * strain, side * 0.25], t: k); r = front ? matrix_identity_float3x3 : rotation(z: -1.15 * k, x: 0, y: 0) * r
            }
            if !(n == busyHand && holds), lie == 0, !(front && pose.keys > 0.02), snooze < 0.01 { plant(n == 0 || n == 3 ? 0 : 1, &foot, &r, high: 0.10) }
            put4(&u, feet[n], r, foot); u[hips[n]] = SIMD4(hip, 0)
            if let a = animal { joints(&u, n, hips[n], a, foot, r, reaching: n == busyHand && holds || front && (pose.keys > 0.02 || lie > 0.3)) }
        }
        for (n, t) in tail.enumerated() { u[83 + n] = t }
        u[92] = [long, pose.headYaw, holds ? 1 : 0, snooze]; if !chicks { return }
        // The chick rides on top, and moves back when there is something else there
        let packed: Float = kind(.back) > 0 ? 1 : 0, k = trick, cx = simd_mix(-0.10 - 0.27 * packed, -0.215, ride) + k.along, half = 0.55 * long
        let bounce = abs(sin(chickPhase * 0.5)) * 0.07 * max(0, glee), up = 0.322 * (1 - pow(cx / half, 2)).squareRoot() * squashNow - 0.012 + (kind(.back) == 2 ? 0.06 : 0)
        let turn = 0.95 * sin(yaw - .pi / 2) * (1 - 0.3 * doze), lean = -0.25 * packed * (1 - ride) + 0.06 * sin(chickPhase * 0.25)
        let stands = bodyR * rotation(z: 0, x: .pi * laid, y: 0) * rotation(z: 0, x: 0, y: turn + k.turn + .pi * laid), held = stands * rotation(z: k.pitch, x: lean * 0.4 + k.roll, y: 0), wide = 1 / k.tall.squareRoot()
        // It rolls over about its middle, but leans and pecks from its feet
        let middle = antic == .flip ? stands * SIMD3<Float>(0, 0.17, 0) - held * SIMD3<Float>(0, 0.17, 0) : .zero
        put4(&u, 69, simd_float3x3(held.columns.0 / wide, held.columns.1 / k.tall, held.columns.2 / wide), body + bodyR * [cx, (up + bounce + k.up) * cos(.pi * laid), up * sin(.pi * laid)] + middle)
        let wing = 0.30 + (0.18 + 0.42 * max(0, glee)) * sin(chickPhase)
        u[69].w = simd_mix(simd_clamp(wing + k.right, -0.95, 1.35), -0.95, doze); u[71].w = simd_mix(simd_clamp(wing + k.left, -0.95, 1.35), -0.95, doze)
        u[70].w = doze > 0.5 || k.shut || clock.truncatingRemainder(dividingBy: 3.7) < 0.12 ? 0 : 1
        u[92] = [long, pose.headYaw, holds ? 1 : 0, snooze]
    }

    /// The two joints in the middle of a leg. Behind, the knee points forward and the heel back; in front, the elbow points back against the chest.
    private func joints(_ u: inout [SIMD4<Float>], _ n: Int, _ slot: Int, _ a: Animal, _ foot: SIMD3<Float>, _ r: simd_float3x3, reaching: Bool) {
        let front = n < 2, side: Float = n % 2 == 0 ? 1 : -1, hare = a.hops && !front
        let hip = body + bodyR * [(front ? 0.33 : -0.31) * a.long * flex * (1 - 0.25 * ride), (front ? -0.03 : 0.01) * squashNow - (front ? 0.05 * snooze : 0), side * (a.low ? 0.20 : front ? 0.150 : 0.145)]
        // From the foot up to the heel or wrist
        var low: SIMD3<Float>, thick: SIMD3<Float>, spare: Float
        switch a.stance {
        case .toes: low = front ? [-0.018, 0.085, 0] : [-0.070, 0.135, 0]; thick = front ? [0.118, 0.078, 0.058] : [0.150, 0.086, 0.054]; spare = front ? 1.022 : 1.11
        case .hoof: low = front ? [-0.006, 0.145, 0] : [-0.050, 0.175, 0]; thick = front ? [0.112, 0.068, 0.046] : [0.145, 0.076, 0.046]; spare = front ? 1.012 : 1.09
        case .pillar: low = [-0.005, 0.10, 0]; thick = front ? [0.140, 0.120, 0.108] : [0.155, 0.125, 0.108]; spare = front ? 1.008 : 1.02
        case .sprawl: low = [-0.030, 0.035, 0]; thick = [0.084, 0.058, 0.044]; spare = 1.18
        case .shell: low = [-0.030, 0.040, 0]; thick = [0.118, 0.100, 0.084]; spare = 1.12
        case .flat: low = front ? [-0.020, 0.075, 0] : [-0.050, 0.065, 0]; thick = front ? [0.130, 0.100, 0.086] : [0.160, 0.114, 0.086]; spare = front ? 1.025 : 1.09
        }
        if hare { low = [-0.085, 0.030, 0]; thick = [0.165, 0.105, 0.062]; spare = 1.30 }
        if a.model != nil { low = front ? [-0.020, 0.117, 0] : [-0.071, 0.215, 0] }
        let drop = 0.55 + a.tall + (front ? -0.03 : 0.01) - 0.05 - low.y, rest = a.low ? (drop * drop + 0.185 * 0.185).squareRoot() : drop, heel = reaching ? foot + normalize(hip - foot) * 0.08 : foot + r * low
        let line = heel - hip, d = max(simd_length(line), 0.01), whole = max(simd_mix(rest * spare, d * 1.10, snooze), d * 1.004), way = line / d
        let pole: SIMD3<Float> = lie > 0.3 ? (front ? [-0.2, 0.2, side] : [0.5, -1, 0.35 * side]) : reaching ? [-0.4, -1, 0.3 * side] : a.low ? [front ? -0.50 : 0.55, 0.35 * (1 - snooze), 0.80 * side] : front ? [-1, 0, 0.10 * side] : [1, 0.1, 0.22 * side]
        let aside = normalize(pole - way * dot(pole, way)), bent = min((whole * whole - d * d).squareRoot() / 2, hare ? 0.17 : 0.125)
        let knee = hip + way * (d * (front ? 0.52 : 0.50)) + bodyR * aside * bent, t = a.leg * (1 - 0.12 * snooze)
        u[slot] = SIMD4(hip, thick.x * t); u[192 + n * 2] = SIMD4(knee, thick.y * t); u[193 + n * 2] = SIMD4(heel, thick.z * t)
    }
    /// For the checks: how far each knee or elbow is bent, in degrees, and whether it points the right way.
    /// For the checks: her head from her shoulders (ahead, up), and how far her paws are above her body.
    var pose2: (ahead: Float, up: Float, paws: Float) { let u = uniforms(pixels: 100), neck = body + bodyR * [0.33, 0, 0]; return (head.x - neck.x, head.y - neck.y, min(u[27].y, u[31].y, u[76].y, u[80].y) - body.y) }
    /// For the checks: how far the furthest paw is from its hip.
    var legLength: Float { let u = uniforms(pixels: 100); return [(24, 32), (28, 33), (73, 81), (77, 82)].map { (f, h) in length(SIMD3(u[f + 3].x - u[h].x, u[f + 3].y - u[h].y, u[f + 3].z - u[h].z)) }.max()! }
    /// For the checks: how high each paw is off the ground, and how far ahead: front right and left, then back.
    var paws: [SIMD2<Float>] { let u = uniforms(pixels: 100); return [27, 31, 76, 80].map { [u[$0].x, u[$0].y - 0.05] } }
    /// For the checks: where each of four feet is on the ground (x right, y towards you) from the middle of it, and how high.
    var treads: [SIMD3<Float>] { let u = uniforms(pixels: 100), c = cos(yaw), k = sin(yaw); return [27, 31, 76, 80].map { [u[$0].x * c - u[$0].z * k, u[$0].x * k + u[$0].z * c, u[$0].y - 0.05] } }
    /// For the checks: how near the lower halves of any two legs come to each other, from middle to middle.
    var legRoom: Float {
        let u = uniforms(pixels: 100); func at(_ i: Int) -> SIMD3<Float> { [u[i].x, u[i].y, u[i].z] }
        let legs = (0..<4).map { n in [at(192 + n * 2), at(193 + n * 2), at([27, 31, 76, 80][n])] }; var least: Float = 9
        func spots(_ l: [SIMD3<Float>]) -> [SIMD3<Float>] { (0...8).map { let t = Float($0) / 4; return t < 1 ? simd_mix(l[0], l[1], SIMD3(repeating: t)) : simd_mix(l[1], l[2], SIMD3(repeating: t - 1)) } }
        for a in 0..<4 { for b in 0..<a { for p in spots(legs[a]) { for q in spots(legs[b]) { least = min(least, distance(p, q)) } } } }
        return least
    }
    var bends: [(angle: Float, right: Bool)] {
        let u = uniforms(pixels: 100), slot = [32, 33, 81, 82]
        func at(_ i: Int) -> SIMD3<Float> { [u[i].x, u[i].y, u[i].z] }
        return (0..<4).map { n in
            let a = at(slot[n]), k = at(192 + n * 2), h = at(193 + n * 2), bend = acos(simd_clamp(dot(normalize(k - a), normalize(h - k)), -1, 1)) * 57.3, off = k.x - (a.x + h.x) / 2
            return (bend, n < 2 ? off < 0 : off > 0)
        }
    }

    // MARK: shader input

    func uniforms(pixels: Int) -> [SIMD4<Float>] {
        var u = [SIMD4<Float>](repeating: .zero, count: 200)
        func v(_ p: SIMD3<Float>, _ w: Float = 0) -> SIMD4<Float> { SIMD4(p, w) }
        func put(_ i: Int, _ r: simd_float3x3, _ p: SIMD3<Float>, _ w: Float = 0) { u[i] = v(r.columns.0, w); u[i+1] = v(r.columns.1); u[i+2] = v(r.columns.2); u[i+3] = v(p) }
        let a = axes(yaw)
        let sky = simd_transpose(over) * SIMD3<Float>(0, 1, 0), off = slid
        u[0] = v(a.0, sky.x); u[1] = v(a.1, sky.y); u[2] = v(a.2, laid); u[3] = [GooseRig.canvas, GooseRig.bottom - off.y, Float(pixels), -off.x]
        put(4, bodyR, body); put(8, headR, head)
        u[12] = [pose.jaw, pose.eye, pose.eyeCurve, squashNow]
        let base = body + bodyR * [0.17, 0.17 * squashNow, 0], top = head + headR * ([-0.07, -0.17, 0] * big)
        let mid = (base + top) / 2 + [0.015, 0, 0], stretch = simd_clamp(1.0 - (length(top - base) - 0.42) * 0.28, 0.78, 1.1)
        u[13] = v(base, 0.225 * stretch); u[14] = v(mid, 0.182 * stretch); u[15] = v(top, 0.190 * stretch)

        if fighter {      // where a scarf goes round, how big, how far back a rucksack hangs, and how big a hat is
            let up = bodyR.columns.1, neck = body + bodyR * (berry ? SIMD3<Float>(0.0, -0.17, 0) * plump : SIMD3<Float>(-0.020, 0.12, 0))
            u[13] = v(neck - up * 0.3, berry ? 1.42 * plump : 1.12); u[14] = v(neck, berry ? 0.16 : 0.05); u[15] = v(neck, berry ? 1.12 * plump : 0.98)
        }
        let out = pose.wingOut, up = pose.wingUp + sin(flapPhase) * pose.flap
        for (n, side) in [Float(1), -1].enumerated() {
            // Folded along the side, or spread away from the body and beating
            let folded = normalize(SIMD3<Float>(-1, -0.20, 0.10 * side)), open = normalize(SIMD3<Float>(-0.42, sin(up * 1.35), side * cos(up * 1.35) * 0.95))
            let arms = animal != nil, root: SIMD3<Float> = swims ? [0.16, -0.22, 0] : .zero, hangs = swims ? normalize(SIMD3<Float>(-0.62, -0.24 + 0.05 * sin(clock * 1.3), 0.86 * side)) : arms ? normalize(animal!.flipper ? SIMD3<Float>(-0.30, -1, 0.42 * side) : SIMD3<Float>(0.35 + 0.30 * sin(stepPhase + (n == 0 ? .pi : 0)) * s2, -1, 0.34 * side)) : folded
            let along = normalize(mix(fighter ? normalize(SIMD3<Float>(0.12 + 0.35 * sin(stepPhase + (n == 0 ? .pi : 0)) * s2, berry ? 0.10 * side - 0.30 : -1, (berry ? 1 : 0.72) * side)) : hangs, open, t: out))
            let chord0 = normalize(mix(arms ? SIMD3<Float>(1, 0, 0) : SIMD3<Float>(0, 1, 0), SIMD3<Float>(1, 0.12, 0), t: out)), chord = normalize(chord0 - along * dot(chord0, along))
            var r = bodyR * simd_float3x3(along, chord, cross(along, chord)), length = 1 + (arms ? animal!.flies ? 0.75 : 0.15 : 0.75) * out, joint = body + bodyR * (root + SIMD3<Float>(0.055 - 0.06 * out, (arms ? 0.14 : 0.075 + 0.10 * out) * squashNow, side * (arms ? 0.270 : 0.285 - 0.05 * out)))
            if fighter { joint = body + bodyR * (berry ? SIMD3<Float>(0.06, 0.0, side * 0.40) * plump : SIMD3<Float>(0.02, 0.03 * squashNow, side * 0.265)); length = berry ? 0.46 : 0.88 }
            if n == busyHand, holding == 1 || holding > 2 {
                // This wing holds something: reach from the shoulder to the grip
                joint = body + bodyR * (root + (holding == 13 ? SIMD3<Float>(0.08, 0.10 * squashNow, 0.33) : SIMD3<Float>(0.03, 0.10 * squashNow, side * 0.27)))
                if berry { joint = body + bodyR * SIMD3<Float>(0.22, 0, 0.36 * side) * plump }
                let to = hand().0 + bodyR * [0, 0, holding == 13 ? 0.12 : 0] - joint, x = normalize(to), y = normalize(cross(cross(x, [0, 1, 0]), x)); length = max(berry ? 0.5 : 0.8, simd_length(to) / 0.40); r = simd_float3x3(x, y, cross(x, y))
            }
            if pose.keys > 0.02 || lie > 0, !frog {
                let k = lie > 0 ? laid : pose.keys
                let rest: SIMD3<Float> = body + bodyR * (berry ? SIMD3<Float>(0.24, 0.02, side * 0.36) : root + SIMD3<Float>(0.07, 0.10 * squashNow, side * 0.335))
                let goal: SIMD3<Float> = lie > 0 ? grip(side) : body + bodyR * SIMD3<Float>(swims ? 0.72 : 0.52, (swims ? -0.12 : 0.05) + tap(n), side * 0.29)
                joint = mix(joint, rest, t: k)
                let to: SIMD3<Float> = goal - joint
                let x: SIMD3<Float> = normalize(mix(r.columns.0, normalize(to), t: k))
                let y: SIMD3<Float> = normalize(cross(cross(x, SIMD3<Float>(0, 1, 0)), x))
                length += (simd_clamp(simd_length(to) / 0.40, berry ? 0.4 : 0.8, fighter && lie == 0 ? 1.15 : 9) - length) * k
                r = simd_float3x3(x, y, cross(x, y))
            }
            let striking = fighter && grip > 0
            if striking, doing != .peck || fists && n == fist {
                let from = shoulder(side), to = blow + SIMD3<Float>(0, 0, doing == .peck || n == fist ? 0 : 0.10 * side) - from, x = normalize(mix(r.columns.0, normalize(to), t: grip)), y = normalize(cross(cross(x, SIMD3<Float>(0, 1, 0)), x))
                joint = mix(joint, from, t: grip); length += (simd_clamp(simd_length(to) / 0.355, berry ? 0.4 : 0.8, 1) - length) * grip; r = simd_float3x3(x, y, cross(x, y))
            }
            put(16 + n * 4, r, joint, length)

            let ph = stepPhase + (n == 0 ? 0 : .pi), tuck = pose.footY > 0.05 && !(standing && ride > 0.5) ? Float(1) : 0
            var foot = SIMD3<Float>(0.01 - 0.03 * side * cos(yaw), 0.05, side * (berry ? 0.175 : 0.135))   // the near foot sits a little further back
            foot += [pose.footX - cos(ph) * 0.135 * s2, pose.footY + height + max(0, sin(ph)) * 0.11 * s2, 0]
            foot += (body - [Pose().bodyX, Pose().bodyY + height, 0]) * 0.35 * tuck
            var sole = rotation(z: pose.footPitch + max(0, sin(ph)) * 0.35 * s2, x: 0, y: 0); if tuck == 0, lie == 0 { plant(n, &foot, &sole, high: 0.10) }
            if lie > 0 { foot = mix(foot, body + bodyR * (perky ? SIMD3<Float>(0.10 + 0.05 * strain, -0.40, side * 0.16) : SIMD3<Float>(-0.52, -0.32 - 0.05 * strain, side * 0.17)), t: laid); if !perky { sole = rotation(z: -0.9 * laid, x: 0, y: 0) * sole } }
            if striking, doing == .peck, !fists, n == fist {      // up and down again on top of the dot
                foot = mix(foot, blow - [0.07, 0.02, 0], t: grip); foot.y += 0.8 * grip * (1 - grip); sole = rotation(z: 0.9 * grip * (1 - grip), x: 0, y: 0)
            }
            put(24 + n * 4, sole, foot)
            u[32 + n] = v(body + bodyR * [-0.05 * side * cos(yaw), (berry ? -0.28 : -0.22) + 0.17 * tuck, side * (berry ? 0.16 : 0.13)])
        }
        if eepy { dinosaur(&u) } else if tailed { for (n, t) in tail.enumerated() { u[83 + n] = t } }
        if frog { amphibian(&u) }
        func own(_ p: Gear.Place) -> Float { made[p.rawValue] == nil ? Float(kind(p)) : 0 }      // drawn by the shader itself; 0.25 is a hat that isn't
        u[34] = [made[Gear.Place.hat.rawValue] == nil ? own(.hat) : 0.25, own(.eyes), own(.neck), own(.back)]; u[35] = [swims ? 0 : own(.feet), (height + (frog || rabbit ? leap : 0)) / 0.42, water, clock]
        if holding > 0 { let (p, r) = hand(); put(36, r, p, carrying ? 0 : own(.hand)); u[37].w = 0.10 * pose.kick }   // the slide, blown back
        u[40] = [made[Gear.Place.vehicle.rawValue] == nil ? Float(vehicle) : standing ? 114 : 100, vehicle > 0 ? ride : 0, spinning, carBounce + (ride > 0.5 ? height : 0)]
        for id in worn { if let n = skins[id], let g = Gear.find(id), let set = Skin.all[id], set.indices.contains(n) { for (k, c) in set[n].uniforms.enumerated() { u[41 + g.place.rawValue * 4 + k] = c } } }
        assemble(&u)
        if kind(.back) == 2 { drape(&u) }
        return u
    }

    // MARK: the cape

    /// The line down the middle of the cape, from the ring at the neck to the hem. It is six strips, each with an angle from hanging straight down (0) to straight back (a quarter turn) and one sideways, and how fast those change. So it swings and ripples, but can't get into a tangle.
    private var cloth: [SIMD3<Float>] = [], tilts: [SIMD2<Float>] = [], swings: [SIMD2<Float>] = [], clothYaw: Float = 0, clothHigh = SIMD2<Float>(), heave: Float = 0, ripple: Float = 0, gust: Float = 0
    /// How far back and up the hem is from the neck, for the checks.
    var hem: SIMD3<Float> { cloth.last.map { $0 - cloth[0] } ?? .zero }
    var hemTrace: String { tilts.map { String(format: "%.2f", $0.x) }.joined(separator: " ") + String(format: " pitch %.2f heave %.1f", asin(simd_clamp(bodyR.columns.0.y, -1, 1)), heave) }
    var caped: Bool { kind(.back) == 2 }
    var hemHigh: Float { cloth.map(\.y).min() ?? 0 }
    var capeBend: Float {      // 0 is straight, 2 is folded back on itself
        var most: Float = 0; guard !cloth.isEmpty else { return 0 }
        for n in 1..<6 { let a = normalize(cloth[n] - cloth[n - 1]), b = normalize(cloth[n + 1] - cloth[n]); most = max(most, length(a - b)) }
        return most
    }
    /// What the cape hangs from and lies on: the ring, the way it faces and its size, the middle and size of the body, and how long and wide the cape is.
    private var hanger: (ring: SIMD3<Float>, up: SIMD3<Float>, round: Float, middle: SIMD3<Float>, body: SIMD3<Float>, long: Float, wide: Float) {
        let base = body + bodyR * [0.17, 0.17 * squashNow, 0], top = head + headR * ([-0.07, -0.17, 0] * big), mid = (base + top) / 2 + [0.015, 0, 0]
        var ring = mix(base, mid, t: 0.8), up = normalize(top - base), round: Float = 0.20, at = SIMD3<Float>(-0.02, 0, 0), size = SIMD3<Float>(0.50, 0.33, 0.31), long: Float = 0.80
        if species == .eepysaurus { at = .zero; size = [0.55, 0.325, 0.325]; long = 0.98
        } else if frog { ring = mix(base, top, t: 0.35); round = 0.27; at = .zero; size = [0.27, 0.25, 0.29]; long = 0.68
        } else if fighter {
            let n = body + bodyR * (berry ? SIMD3<Float>(0, -0.17, 0) * plump : SIMD3<Float>(-0.020, 0.12, 0)); ring = n; up = bodyR.columns.1; round = berry ? 0.39 * plump : 0.31
            at = berry ? .zero : [0, 0, 0]; size = berry ? SIMD3<Float>(0.40, 0.42, 0.42) * plump : [0.31, 0.40, 0.31]; long = berry ? 0.40 : 0.42
        } else if let a = suit {
            at = .zero; size = a.body + (portrait >= 8 ? [0, 0.030, 0.045] : .zero); if portrait >= 8 { round = 0.260 }
            if loaf { size = a.body * loafed; at = [-0.085 * loafed, 0, 0]; round = 0.42 * loafed; ring = body + bodyR * [0.16, 0, 0]; up = normalize(bodyR * SIMD3<Float>(1, 0.25, 0)); long = 0.72
            } else if a.four { size.x *= flex; long = 0.20 + 1.45 * a.body.x } else { at = [0.03, -0.05, 0]; round = portrait == 2 ? 0.316 : 0.20; size *= portrait == 2 ? 1.08 : 1; long = 0.66 }
        }
        size.y *= squashNow
        return (ring, up, round, body + bodyR * at, size + 0.050, long, size.z * 1.55)
    }
    /// Moves the cape on: it falls, the air it runs through lifts it, turning swings it out, a bounce throws it up, and it lies on the body instead of going through it.
    private func flow(_ dt: Float, _ speed: Float) {
        guard kind(.back) == 2 else { cloth = []; return }
        let k = hanger, back = bodyR * SIMD3<Float>(-1, 1, 0), pin = k.ring + normalize(back - k.up * dot(back, k.up)) * k.round, link = k.long / 6, fresh = cloth.isEmpty, inside = simd_transpose(bodyR)
        if fresh { cloth = Array(repeating: pin, count: 7); tilts = Array(repeating: .zero, count: 6); swings = tilts; clothYaw = yaw; clothHigh = [pin.y, 0]; heave = 0 }
        let spun = remainder(yaw - clothYaw, 2 * .pi) / max(dt, 1e-3); clothYaw = yaw
        let rising = (pin.y - clothHigh.x) / max(dt, 1e-3), jolt = simd_clamp((rising - clothHigh.y) / max(dt, 1e-3), -40, 40) * (frog ? 0.4 : 1); clothHigh = fresh ? [pin.y, 0] : [pin.y, rising]; heave += ((fresh ? 0 : jolt) - heave) * (1 - exp(-dt * 14))
        gust += (min(speed, 9) - gust) * (1 - exp(-dt * 6)); ripple += dt * (2.0 + 2.3 * gust)
        // Which way it is pulled, seen from the body. Lying on a side there is still a way down
        var pull = inside * SIMD3<Float>(-gust * 4.2 - 0.4, -max(3, 13 + 0.45 * heave), 0); pull.y = min(pull.y, -2); let wish = simd_clamp(atan2(-pull.x, -pull.y), 0, 1.7)
        var at = inside * (pin - k.middle), last: Float = wish
        func along(_ a: Float) -> SIMD3<Float> { [-sin(a) * link, -cos(a) * link, 0] }
        func deep(_ p: SIMD3<Float>) -> Float { length(SIMD2<Float>(p.x / k.body.x, p.y / k.body.y)) }
        /// How far a strip has to swing back from `a` until its end is out of the body, and off the ground, where a long cape trails.
        func lying(_ a: Float) -> Float {
            let need: Float = 0.998, base = k.middle.y, across = bodyR.columns.0.y, upward = bodyR.columns.1.y
            func free(_ b: Float) -> Bool { let p = at + along(b); return deep(p) >= need && base + across * p.x + upward * p.y > 0.05 }
            if free(a) { return a }
            var low = a, high = a; repeat { low = high; high += 0.12 } while !free(high) && high < 3.2
            if high >= 3.2 { return max(a, 1.6) }
            for _ in 0..<7 { let m = (low + high) / 2; if free(m) { high = m } else { low = m } }
            return high
        }
        let sunk = deep(at); let long = !frog && !fighter && !stout
        if long, sunk < 1 { at.x = min(max(at.x, (inside * (k.ring - k.middle)).x + 0.04 + 0.20 * sat), 0.96 * k.body.x); let up = k.body.y * sqrt(max(0, 1 - pow(at.x / k.body.x, 2))); at.y = max(at.y, up) }
        if !long, sunk < 1 || frog { let q = at / max(sunk, 0.3); at.x = q.x; at.y = q.y }      // where the ring is inside the body, it starts on top of it
        cloth[0] = k.middle + bodyR * at; var side: Float = 0
        for n in 0..<6 {
            let f = Float(n + 1) / 6, waves = f * (0.05 * sin(clock * 1.6 - f * 2.2) + min(gust, 7) * 0.062 * sin(ripple - f * 5)), stiff: Float = 95 - 45 * f, slow: Float = 11 - 3 * f
            let goal = SIMD2<Float>(wish + waves, -simd_clamp(spun * 0.13, -0.8, 0.8) * f + f * min(gust, 7) * 0.035 * sin(ripple * 0.63 - f * 4))
            if fresh { tilts[n] = goal } else {
                let pieces = max(1, Int((dt * 120).rounded(.up))), h = min(dt, 0.1) / Float(pieces)
                for _ in 0..<pieces { swings[n] += ((goal - tilts[n]) * stiff - swings[n] * slow) * h; tilts[n] += swings[n] * h }
            }
            let free = simd_clamp(tilts[n].x, -0.1, 2.1); var a = lying(free)      // lies on it
            if n > 0 { a = lying(simd_clamp(a, last - 0.45, last + 0.45)) }
            if a > free + 0.02 { tilts[n].x = a; swings[n].x = max(0, swings[n].x) }
            last = a; at += along(a); side += link * sin(simd_clamp(tilts[n].y, -0.9, 0.9)) * (a > free + 0.02 ? 0.35 : 1)
            cloth[n + 1] = k.middle + bodyR * (at + SIMD3<Float>(0, 0, side)); cloth[n + 1].y = max(cloth[n + 1].y, 0.045)
        }
    }
    private func drape(_ u: inout [SIMD4<Float>]) {
        if cloth.isEmpty { flow(1 / 60, 0) }
        let k = hanger, inside = simd_transpose(bodyR); var middle = SIMD3<Float>(), reach: Float = 0
        for n in 0..<7 {      // round over the back, flatter where it has blown away from it
            let away = max(0, length(inside * (cloth[n] - k.middle) / k.body) - 1); middle += cloth[n] / 7
            u[200 + n] = SIMD4(cloth[n], n == 0 ? k.round + 0.02 : k.body.z * (1 + 0.7 * min(1, away * 1.6)))
        }
        for c in cloth { reach = max(reach, length(c - middle)) }; reach = max(reach, length(k.ring - middle)) + k.wide
        u[207] = [k.long, k.round * 1.15, k.wide, 0.028 + 0.0012 * gust]; u[208] = SIMD4(k.middle, 0); u[209] = SIMD4(k.body - 0.030, ripple); u[210] = SIMD4(middle, reach); u[211] = SIMD4(k.ring, k.round); u[212] = SIMD4(k.up, 0)
    }

    // MARK: things made from lists

    private enum Frame { case head, eyes, neck, back, hand, vehicle, foot(Int), skull, jaw, trunk, fluke, alone }
    private var clusters: [(frame: Frame, first: Int, count: Int, colors: Int, role: Cluster.Role, bound: SIMD4<Float>)] = [], packed: [SIMD4<Float>] = [], coatAt = 0
    private static let snug: Set<String> = ["santa-hat", "top-hat", "party-hat", "baseball-cap", "cowboy-hat", "wizard-hat", "beanie", "chef-hat", "pirate-hat", "viking-helmet", "sombrero", "propeller-cap", "graduation-cap", "beret", "hard-hat", "jester-hat", "pumpkin-hat", "mushroom-cap", "fried-egg"]
    private static let shelf = 340        // where the shapes start in what the shader gets
    /// Lays every list out for the shader. Only needed when something is put on or taken off.
    private var earsAside = false
    /// 1 for Punkin, 2 for Rexie, 3 for Daisy, 8 for Chili, 9 for Meepso: the same as in Kind.
    private var portrait: Float { guard let a = animal, a.portraits.contains(coat) else { return 0 }; return 9 }
    /// What its drawing code has to be able to do. The numbers are used in AnimalShader.
    enum Kind: Int { case plain, punkin, rexie, daisy, banana, berry, bird, swimmer, chili, meepso }
    /// The 3D model it is drawn from, if it has one.
    var model: String? { suit?.model }
    var flexed: Float { flex }
    /// Where the model's right eye is as it stands, how big, and the color of its lids.
    var modelEye: [SIMD4<Float>] { model == "meepso" ? [[0.714, 1.106, 0.076, 0.036], [0.93, 0.80, 0.65, 0]] : [[0.735, 1.228, 0.073, 0.034], [0.80, 0.52, 0.27, 0]] }
    var kind: Kind {
        guard let a = animal else { return .plain }
        if a.fights { return a.berry ? .berry : .banana }; if portrait > 0 { return Kind(rawValue: Int(portrait))! }
        return a.swims ? .swimmer : a.four ? .plain : .bird
    }
    /// How it stands, and whether it has a tail: also settled when its drawing code is made.
    var build: (stance: Int, tailed: Int) { (suit?.stance.rawValue ?? 0, suit?.tail == nil ? 0 : 1) }
    private func gather() {
        dirty = false; clusters = []; packed = []
        func add(_ frames: [Frame], _ c: Cluster, colorsAt: Int? = nil) {
            guard !c.solids.isEmpty else { return }
            let first = GooseRig.shelf + packed.count; packed += c.solids.flatMap(\.packed)
            let colors = colorsAt ?? GooseRig.shelf + packed.count; if colorsAt == nil { packed += c.colors }
            for f in frames where clusters.count < 20 { clusters.append((f, first, c.solids.count, colors, c.role, c.bound)) }
        }
        if let c = alone { add([.alone], c) }
        if let a = suit {
            coatAt = GooseRig.shelf + packed.count; packed += a.colors(coat)
            // Ears and horns slide down the sides of the head, out from under a hat that would cover them
            let under = !worn.isDisjoint(with: GooseRig.snug) || a.fights && hatted, slide = simd_quatf(angle: 0.80, axis: [1, 0, 0]), pivot = SIMD3<Float>(0, 0.02, 0)
            earsAside = under
            func tuck(_ l: [Solid]) -> [Solid] { under ? l.filter { !(a.fights && $0.at.y > 0.24) && !(a.id == "lion" && $0.color == 2 && $0.at.y > 0.10) && !(a.id == "hedgehog" && $0.kind == .rod && $0.color == 2) }.map { s in guard s.twin, s.at.x < 0.16, s.at.y > 0.17, s.at.z < 0.30 || s.hole else { return s }; var t = s; t.at = pivot + slide.act(s.at - pivot); t.turn = slide * s.turn; return t } : l }
            for (f, l, r) in [(Frame.skull, tuck(portrait == 9 && hatted ? a.face.filter { !($0.at.y > 0.36) } : a.face), Cluster.Role.skin), (.skull, tuck(a.on.filter { !(portrait == 2 && hatted && $0.color == 7 && $0.at.y > 0.10) }), .thing), (.skull, a.mask, .ink), (.jaw, a.jaw, .thing), (.trunk, a.hump, .skin), (.fluke, a.fluke, a.swims ? .skin : .thing), (.trunk, portrait == 2 && kind(.back) > 0 ? [] : a.pack, .thing), (.trunk, a.marks, .ink)] { add([f], Cluster(solids: l, colors: [], role: r), colorsAt: coatAt) }
        }
        for g in made.values.sorted(by: { $0.place.rawValue < $1.place.rawValue }) {
            let c = Cluster(solids: g.model!.solids, colors: g.model!.colors(skins[g.id] ?? 0), role: .thing)
            switch g.place {
            case .hat: add([.head], c)
            case .eyes:
                guard portrait > 0 else { add([.eyes], c); break }
                // Punkin's eyes are closer together, and Rexie's a little, so what goes over them swings in toward his nose, and the arms reach further forward to meet it
                var near = c; near.solids = c.solids.flatMap { s -> [Solid] in
                    guard abs(s.at.z) > 0.15, s.at.x > 0 else { return [s] }
                    let q = simd_quatf(angle: (portrait == 1 ? 0.27 : portrait == 3 || portrait >= 8 ? 0.20 : 0.12) * (s.at.z > 0 ? 1 : -1), axis: [0, 1, 0]); var t = s; t.at = q.act(s.at); t.turn = q * s.turn
                    return s.kind == .rod && s.twin ? [s, t] : [t]
                }
                add([.eyes], near)
            case .neck: add([.neck], c)
            case .back: add([.back], c)
            case .hand: if !carrying, !emptyHanded { add([.hand], c) }
            case .vehicle: add([.vehicle], c)
            case .feet where swims: break      // nothing to put them on
            case .feet: add(eepy ? [.foot(24), .foot(28), .foot(73), .foot(77)] : [.foot(24), .foot(28)], c)
            }
        }
    }
    private func assemble(_ u: inout [SIMD4<Float>]) {
        if dirty { gather() }
        func at(_ i: Int) -> SIMD3<Float> { [u[i].x, u[i].y, u[i].z] }
        if let a = suit {
            let h = SIMD3<Float>(0.345, 0.318, 0.315) * a.skull * a.head; u[182] = SIMD4(h, a.head); u[183] = a.eye
            u[184] = [a.mouth.x * a.head, a.mouth.y * a.head, a.mouth.z * a.head, a.mouth.w + (fighter && hatted ? berry && !worn.isDisjoint(with: GooseRig.snug) ? 2 : 1 : 0)]; u[185] = SIMD4(a.body, a.melt); if loaf { u[182] = SIMD4(h * loafed, big); u[184] = SIMD4(a.mouth.x * big, a.mouth.y * big, a.mouth.z * big, a.mouth.w) }
            u[186] = [a.leg, Float(a.four ? a.sock.color : a.foot2), a.four ? a.sock.high + (a.sock.color > 0 ? 0.0001 : 0) : 0, Float(a.arm)]
            u[187] = [a.flipper ? 1 : 0, a.tail == nil ? 0 : 1, Float(a.tail?.color ?? 0), a.tail?.stripes ?? 0]; u[191] = [a.tail?.from ?? 9, a.swims ? 1 : 0, a.hops ? 1 : a.tall > 0.06 && a.stance != .pillar ? 2 : 0, Float(a.stance.rawValue)]
            if fighter { u[183] = berry ? [plump, 0.105 * plump, 0, 0] : [1, 0.112, 0, 0]; u[185] = berry ? [0, 0.17 * plump, 0.017 * plump, 0.172 * plump] : [0.04, 0.25, -0.026, 0.146] }
            let c = a.colors(coat); u[188] = c[0]; u[189] = SIMD4(c[4].x, c[4].y, c[4].z, a.blush); u[190] = Cluster.color(a.eyeColor, shine: a.wide ? 1 : 0)
            if !a.four { u[92].x = 0 }
        }
        u.append(contentsOf: repeatElement(.zero, count: GooseRig.shelf - u.count)); u.append(contentsOf: packed)
        let settled = !(vehicle > 0 && ride > 0.5 && !standing)
        for (n, c) in clusters.enumerated() {
            var r = matrix_identity_float3x3, o = SIMD3<Float>(), g: Float = 1, squash: Float = 1, wide: Float = 1, turn: Float = clock * 5, shown = true
            switch c.frame {
            case .head where fighter: r = headR; g = u[15].w; o = head + headR * [u[185].x, u[185].y, 0]
            case .eyes where fighter: r = headR; g = berry ? plump : 1; o = head + headR * (berry ? [0.185, -0.06, 0] * plump : [0.05, -0.01, 0])
            case .neck where fighter: r = bodyR; o = at(14); g = u[13].w * 0.275 / 0.195
            case .back where fighter: r = bodyR; o = body + bodyR * [-u[14].w, 0, 0]
            case .head: r = headR; g = frog ? 1.38 : big; o = head + (frog ? headR * [0.11, 0.375, 0] : loaf ? headR * [0, 0.030, 0] : suit?.model != nil ? headR * [-0.01, 0.022, 0] : portrait >= 8 ? headR * [0, 0.046, 0] : .zero)
            case .eyes: r = headR; g = frog ? 1.10 : loaf || portrait >= 8 ? 1.09 * big : big; o = head + (frog ? headR * [0.09, 0.44, 0] : portrait >= 8 ? headR * [-0.055, 0.020, 0] : .zero)
            case .skull: r = headR; g = big; o = head
            case .jaw: r = headR * rotation(z: -0.8 * pose.jaw, x: 0, y: 0); g = big; o = head + headR * ([0.27, -0.080, 0] * big); if portrait >= 8 {      // the tongue slides out when it pants
                let out = min(1, pant * 2) * (1 - snooze) * (1 - grip); g *= 0.45 + 0.55 * out; o += headR * [0, 0.012 * sin(clock * 17) * out, 0]; shown = out > 0.15
            }
            case .neck:
                let y = normalize(normalize(at(15) - at(13)) + (suit?.model != nil ? bodyR.columns.1 * 0.8 : .zero)), x = normalize(bodyR.columns.0 - y * dot(bodyR.columns.0, y)); r = simd_float3x3(x, y, cross(x, y)); o = mix(at(14), at(15), t: 0.12); g = loaf ? u[13].w * 0.255 / 0.195 : (frog ? 0.255 : animal != nil ? portrait == 2 ? 0.300 : 0.262 : 0.195) / 0.195; if suit?.model != nil { o = mix(at(13), at(15), t: portrait == 9 ? 0.12 : 0.30); g *= 0.92 }
            case .back: r = frog ? bodyR * simd_float3x3([0, 1, 0], [-1, 0, 0], [0, 0, 1]) : bodyR; o = body + bodyR * (frog ? [0.02, 0.17, 0] : [chicks ? 0.15 : eepy ? 0.06 : 0, loaf ? 0.13 * loafed : 0, 0]); if suit?.model != nil { o += bodyR * [0.10, -0.085, 0] }
            case .trunk: r = bodyR; o = body; squash = squashNow; if eepy { wide = u[92].x / animal!.long }
            case .fluke where !swims: let x = normalize(at(87) - at(91)), z = normalize(cross(x, [0, 1, 0])); r = simd_float3x3(x, cross(z, x), z); o = (at(88) + at(89)) / 2; g = 1 - 0.3 * ride
            case .fluke: let x = normalize(at(89) - at(91)), z = normalize(cross(x, [0, 1, 0])); r = simd_float3x3(x, cross(z, x), z); o = at(91); g = 1 - 0.3 * ride
            case .hand: (o, r) = hand()
            case .vehicle: g = max(ride, 0.01); shown = ride > 0.05; o = [0, u[40].w * g, 0]; turn = spinning
            case .foot(let i): r = simd_float3x3(at(i), at(i + 1), at(i + 2)); g = species == .eepysaurus ? 1.5 : species == .goose ? 1 : 1.25; o = at(i + 3) - r.columns.1 * (0.05 * g - 0.05); shown = settled
            case .alone: turn = 0; g = aloneSize
            }
            let i = 220 + n * 6
            u[i] = SIMD4(r.columns.0 / wide, g); u[i + 1] = SIMD4(r.columns.1 / squash, 0); u[i + 2] = SIMD4(r.columns.2, c.role.rawValue); u[i + 3] = SIMD4(o, 0)
            u[i + 4] = [Float(c.first), Float(c.count), turn, Float(c.colors)]; u[i + 5] = shown ? c.bound : .zero
        }
        u[94] = [Float(clusters.count), Float(coatAt), kind(.neck) > 0 ? 0 : 1, earsAside ? 1 : 0]
    }
    private var s2: Float { min(pose.stride, 1.35) }
}

/// A few surfaces used in turn, so one is never drawn into while it is on screen. Each scene has its own.
final class GooseCanvas {
    fileprivate var sheets: [MTLTexture] = []      // for a 3D model: its colors, how far away, and which is in front
    fileprivate var ring: [(IOSurface, MTLTexture)] = [], next = 0, size = 0, buffers: [MTLBuffer?] = [nil, nil, nil]
    /// Still drawing: nobody waits for it, the last picture just stays up a little longer.
    private(set) var busy = false
    /// How finely it is drawn, 1 for every pixel of the screen. Goes down only when pictures are really being missed: how long one takes says little, as the GPU slows down to save power when it has time.
    private(set) var detail = 1.0
    private var asked = 0, missed = 0, calm = 0, patience = 4
    func pixels(_ full: Int) -> Int { max(min(full, 320), Int(Double(full) * detail / 2) * 2) }
    fileprivate func began() { busy = true }
    fileprivate func ended() { busy = false }
    /// Called each time a picture is wanted.
    func wanted() {
        asked += 1; if busy { missed += 1 }
        guard asked == 24 else { return }
        if missed > 7 {
            if detail > 0.45 { detail = max(0.45, detail - (missed > 14 ? 0.2 : 0.1)); patience = min(60, patience * 2) }; calm = 0
        } else if missed == 0 {
            calm += 1      // tries a little finer again after a while, and waits longer each time that turns out to be too much
            if calm >= patience, detail < 1 { detail = min(1, detail + 0.1); calm = 0 }
        }
        asked = 0; missed = 0
    }
}

/// Draws the rig on the GPU into shared surfaces that Core Animation can show without copying.
final class GoosePainter {
    static let shared = GoosePainter()
    private let queue: MTLCommandQueue
    private var pipelines: [String: MTLRenderPipelineState] = [:]

    private init?() {
        guard let d = MTLCreateSystemDefaultDevice(), let q = d.makeCommandQueue() else { return nil }
        queue = q; guard pipeline(.goose, .plain) != nil else { return nil }
    }
    /// Each character has its own, made the first time it is drawn, and another for when it wears a cape, so nobody else is slowed down by the cloth.
    private func pipeline(_ s: Species, _ kind: GooseRig.Kind, _ build: (stance: Int, tailed: Int) = (0, 0), caped: Bool = false, modeled: Bool = false) -> MTLRenderPipelineState? {
        let key = (s == .animal ? "animal \(kind) \(build)" : s.rawValue) + (caped ? " caped" : "") + (modeled ? " modeled" : ""); if let p = pipelines[key] { return p }
        do {
            let o = MTLCompileOptions(); if s == .goose { o.preprocessorMacros = ["CAPED": NSNumber(value: caped ? 1 : 0)] } else { o.preprocessorMacros = ["CAPED": NSNumber(value: caped ? 1 : 0), [.froggo: "FROG", .eepysaurus: "EEPY", .animal: "ANIMAL", .bare: "BARE"][s]!: NSNumber(value: 1), "KIND": NSNumber(value: kind.rawValue), "STANCE": NSNumber(value: build.stance), "TAILED": NSNumber(value: build.tailed)] }
            if modeled { o.preprocessorMacros!["MESH"] = NSNumber(value: 1) }
            let lib = try queue.device.makeLibrary(source: gooseShader, options: o), p = MTLRenderPipelineDescriptor()
            p.vertexFunction = lib.makeFunction(name: "vs"); p.fragmentFunction = lib.makeFunction(name: "fs"); p.colorAttachments[0].pixelFormat = .bgra8Unorm
            let made = try queue.device.makeRenderPipelineState(descriptor: p); pipelines[key] = made; return made
        } catch { NSLog("MeepsoCursor: can't draw %@: %@", s.rawValue, "\(error)"); return nil }
    }
    func draw(_ rig: GooseRig, pixels: Int, on c: GooseCanvas) -> IOSurface? {
        guard let (b, surface) = start(rig, pixels: pixels, on: c) else { return nil }
        b.commit(); b.waitUntilCompleted()
        lastGPU = b.gpuEndTime - b.gpuStartTime
        return b.status == .completed ? surface : nil
    }
    /// The same without waiting. `done` is called on the main thread with the picture.
    func draw(_ rig: GooseRig, pixels: Int, on c: GooseCanvas, done: @escaping (IOSurface) -> Void) {
        guard !c.busy, let (b, surface) = start(rig, pixels: pixels, on: c) else { return }
        c.began()
        b.addCompletedHandler { b in
            let good = b.status == .completed
            DispatchQueue.main.async { c.ended(); if good { done(surface) } }
        }
        b.commit()
    }
    private func start(_ rig: GooseRig, pixels: Int, on c: GooseCanvas) -> (MTLCommandBuffer, IOSurface)? {
        let model = rig.model.flatMap { Model.named($0, queue) }
        guard let pipeline = pipeline(rig.species, rig.kind, rig.build, caped: rig.caped, modeled: model != nil) else { return nil }
        if pixels != c.size {
            c.ring = []; c.size = pixels; c.next = 0; c.sheets = []
            for _ in 0..<3 {
                let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: pixels, height: pixels, mipmapped: false); t.usage = .renderTarget; t.storageMode = .shared
                guard let s = IOSurface(properties: [.width: pixels, .height: pixels, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA]),
                      let x = queue.device.makeTexture(descriptor: t, iosurface: s, plane: 0) else { c.size = 0; return nil }
                c.ring.append((s, x))
            }
        }
        let slot = c.next, (surface, texture) = c.ring[slot]; c.next = (slot + 1) % 3
        let pass = MTLRenderPassDescriptor(); pass.colorAttachments[0].texture = texture; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
        guard let b = queue.makeCommandBuffer() else { return nil }
        var u = rig.uniforms(pixels: pixels)
        if let m = model { guard sketch(m, rig, u, on: c, b) else { return nil } }
        guard let e = b.makeRenderCommandEncoder(descriptor: pass) else { return nil }
        if model != nil { e.setFragmentTexture(c.sheets[0], index: 0); e.setFragmentTexture(c.sheets[1], index: 1) }
        e.setRenderPipelineState(pipeline); e.setFragmentBuffer(fill(&c.buffers[slot], &u), offset: 0, index: 0); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); e.endEncoding()
        return (b, surface)
    }
    /// A model by itself: its colors and how far away each dot is, for the shader to put its things around.
    private var modelPipeline: MTLRenderPipelineState?, nearest: MTLDepthStencilState?
    private func sketch(_ m: Model, _ rig: GooseRig, _ u: [SIMD4<Float>], on c: GooseCanvas, _ b: MTLCommandBuffer) -> Bool {
        if modelPipeline == nil {
            do {
                let lib = try queue.device.makeLibrary(source: Model.shader, options: nil), p = MTLRenderPipelineDescriptor(); p.vertexFunction = lib.makeFunction(name: "modelV"); p.fragmentFunction = lib.makeFunction(name: "modelF")
                p.colorAttachments[0].pixelFormat = .rgba8Unorm; p.colorAttachments[1].pixelFormat = .r32Float; p.depthAttachmentPixelFormat = .depth32Float; modelPipeline = try queue.device.makeRenderPipelineState(descriptor: p)
                let d = MTLDepthStencilDescriptor(); d.depthCompareFunction = .less; d.isDepthWriteEnabled = true; nearest = queue.device.makeDepthStencilState(descriptor: d)
            } catch { NSLog("MeepCursor: can't draw the model: %@", "\(error)"); return false }
        }
        if c.sheets.isEmpty {
            for f in [MTLPixelFormat.rgba8Unorm, .r32Float, .depth32Float] {
                let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: f, width: c.size * 2, height: c.size * 2, mipmapped: false); t.usage = [.renderTarget, .shaderRead]; t.storageMode = .private
                guard let x = queue.device.makeTexture(descriptor: t) else { c.sheets = []; return false }; c.sheets.append(x)
            }
        }
        let pass = MTLRenderPassDescriptor(); for n in 0..<2 { pass.colorAttachments[n].texture = c.sheets[n]; pass.colorAttachments[n].loadAction = .clear; pass.colorAttachments[n].storeAction = .store }
        pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0); pass.colorAttachments[1].clearColor = MTLClearColorMake(9, 0, 0, 0); pass.depthAttachment.texture = c.sheets[2]; pass.depthAttachment.clearDepth = 1; pass.depthAttachment.loadAction = .clear; pass.depthAttachment.storeAction = .dontCare
        guard let pipe = modelPipeline, let e = b.makeRenderCommandEncoder(descriptor: pass) else { return false }
        var bones = m.bones(u, flex: rig.flexed), few = Array(u[0..<41]), eye = rig.modelEye
        e.setRenderPipelineState(pipe); e.setDepthStencilState(nearest); e.setVertexBuffer(m.corners, offset: 0, index: 0); e.setVertexBytes(&bones, length: bones.count * 64, index: 1); e.setVertexBytes(&few, length: few.count * 16, index: 2)
        e.setFragmentBytes(&few, length: few.count * 16, index: 0); e.setFragmentBytes(&eye, length: eye.count * 16, index: 1); e.setFragmentTexture(m.picture, index: 0)
        e.drawIndexedPrimitives(type: .triangle, indexCount: m.count, indexType: .uint32, indexBuffer: m.indices, indexBufferOffset: 0); e.endEncoding(); return true
    }
    private(set) var lastGPU = 0.0
    /// Each surface has its own memory, so a picture still being drawn is never disturbed.
    private func fill(_ buffer: inout MTLBuffer?, _ u: inout [SIMD4<Float>]) -> MTLBuffer? {
        let size = u.count * 16; if (buffer?.length ?? 0) < size { buffer = queue.device.makeBuffer(length: size * 2, options: .storageModeShared) }
        buffer?.contents().copyMemory(from: &u, byteCount: size); return buffer
    }
    /// For the offline check, which draws without Core Animation's compositor.
    static func image(_ s: IOSurface) -> CGImage? {
        s.lock(options: .readOnly, seed: nil); defer { s.unlock(options: .readOnly, seed: nil) }
        return CGContext(data: s.baseAddress, width: s.width, height: s.height, bitsPerComponent: 8, bytesPerRow: s.bytesPerRow, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                         bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)?.makeImage()
    }
}
