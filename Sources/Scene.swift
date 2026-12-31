import AppKit

/// resize: which way the edge can be pulled, anticlockwise from the right, and whether it goes both ways.
enum DotShape: Equatable { case dot, text, link, resize(angle: Double, both: Bool) }
enum Footprints: String, CaseIterable { case off, goose, paw, heart, star, flower, leaf, dinosaur, shoe, hoof, snowflake, note, flame, bolt, puddle, smiley, frog
    case bunny, bear, bird, elephant, barefoot, boot, heel, tire, ski, cherry, strawberry, lemon, watermelon, mushroom, clover, tulip, sunflower, butterfly, ladybug, moon, sun, planet, gem, crown, ghost, skull, pumpkin, candy, donut, cookie, fish, shell, bone, pixelHeart
    var title: String { ["off": "Off", "goose": "Goose feet", "paw": "Paws", "heart": "Hearts", "star": "Stars", "flower": "Flowers", "leaf": "Leaves", "dinosaur": "Dinosaur", "shoe": "Shoes", "hoof": "Hooves",
        "snowflake": "Snowflakes", "note": "Music", "flame": "Flames", "bolt": "Lightning", "puddle": "Puddles", "smiley": "Smileys", "frog": "Frog feet",
        "bunny": "Bunny tracks", "bear": "Bear paws", "bird": "Bird feet", "elephant": "Elephant feet", "barefoot": "Bare feet", "boot": "Boots", "heel": "High heels", "tire": "Tire tracks", "ski": "Ski tracks", "cherry": "Cherries", "strawberry": "Strawberries",
        "lemon": "Lemons", "watermelon": "Watermelon", "mushroom": "Mushrooms", "clover": "Lucky clovers", "tulip": "Tulips", "sunflower": "Sunflowers", "butterfly": "Butterflies", "ladybug": "Ladybugs", "moon": "Moons", "sun": "Suns", "planet": "Planets",
        "gem": "Diamonds", "crown": "Crowns", "ghost": "Ghosts", "skull": "Skulls", "pumpkin": "Pumpkins", "candy": "Candy", "donut": "Donuts", "cookie": "Cookies", "fish": "Fish", "shell": "Seashells", "bone": "Bones", "pixelHeart": "Pixel hearts"][rawValue]! }
    var stamp: Stamp? { [.goose: .gooseFoot, .flame: .fire, .frog: .frogFoot, .bunny: .bunnyFoot, .bear: .bearFoot, .bird: .birdFoot, .elephant: .elephantFoot, .barefoot: .bareFoot][self] ?? Stamp(rawValue: rawValue) }
    /// Feet and arrows point the way it is going; pictures stay upright.
    var upright: Bool { ![.goose, .paw, .heart, .star, .flower, .leaf, .dinosaur, .shoe, .hoof, .snowflake, .flame, .bolt, .puddle, .frog, .bunny, .bear, .bird, .elephant, .barefoot, .boot, .heel, .tire, .ski].contains(self) }
}
enum Contrail: String, CaseIterable { case off, cloud, rainbow, sparkle, fire, bubble, heart, star, confetti, petal, snow, bolt, note, feather, neon, coin
    case pastel, galaxy, aurora, candyStripe, lava, gold, ice, bumble, ocean, smoke, cottonCandy, butterfly, bee, ladybug, moon, planet, sun, gem, ghost, candy, donut, cookie, cupcake, iceCream, cherry, strawberry, lemon, clover, sunflower, fish, shell, balloon, envelope, paperPlane, gift
    var title: String { ["off": "Off", "cloud": "Clouds", "rainbow": "Rainbow", "sparkle": "Sparkles", "fire": "Fire", "bubble": "Bubbles", "heart": "Hearts", "star": "Stars", "confetti": "Confetti", "petal": "Petals", "snow": "Snow",
        "bolt": "Lightning", "note": "Music", "feather": "Feathers", "neon": "Neon", "coin": "Coins", "pastel": "Pastel rainbow", "galaxy": "Galaxy", "aurora": "Northern lights", "candyStripe": "Candy cane", "lava": "Lava", "gold": "Liquid gold", "ice": "Ice slide", "bumble": "Bumble stripes", "ocean": "Ocean wave",
        "smoke": "Smoke", "cottonCandy": "Cotton candy", "butterfly": "Butterflies", "bee": "Bees", "ladybug": "Ladybugs", "moon": "Moons", "planet": "Planets", "sun": "Suns", "gem": "Diamonds", "ghost": "Ghosts", "candy": "Candy", "donut": "Donuts", "cookie": "Cookies", "cupcake": "Cupcakes",
        "iceCream": "Ice cream", "cherry": "Cherries", "strawberry": "Strawberries", "lemon": "Lemons", "clover": "Lucky clovers", "sunflower": "Sunflowers", "fish": "Fish", "shell": "Seashells", "balloon": "Balloons", "envelope": "Love letters", "paperPlane": "Paper planes", "gift": "Presents"][rawValue]! }
    var stamp: Stamp? { [.fire: .flame, .snow: .snowflake][self] ?? Stamp(rawValue: rawValue) }
    /// How the pieces of a trail move: size, how far apart, how wide they scatter, how they drift down, how they grow and how long they last.
    var style: (size: Double, gap: Double, scatter: Double, fall: Double, grow: Double, life: Double) {
        switch self {
        case .rainbow, .neon, .pastel, .galaxy, .aurora, .candyStripe, .lava, .gold, .ice, .bumble, .ocean: return (22, 9, 0, 0, 0, 0.7)
        case .butterfly, .bee, .ladybug: return (15, 24, 17, -18, 0, 1.4)      // these fly off
        case .ghost, .balloon: return (17, 24, 12, -40, 0, 1.4)
        case .planet, .moon, .sun: return (14, 24, 15, 0, 0, 1.2)
        case .gem, .candy, .donut, .cookie, .cupcake, .iceCream, .cherry, .strawberry, .lemon, .clover, .sunflower, .fish, .shell, .gift: return (14, 21, 11, 30, 0, 1)
        case .envelope, .paperPlane: return (15, 23, 14, 14, 0, 1.2)
        case .cloud, .smoke, .cottonCandy: return (17, 15, 4, 0, 0.8, 0.9)
        case .fire: return (21, 8, 4, -10, -0.7, 0.6)
        case .bubble: return (13, 14, 13, -26, 0.4, 1.2)
        case .petal, .feather, .snow: return (13, 15, 13, 30, 0, 1.3)
        case .confetti: return (9, 8, 14, 46, 0, 1.1)
        case .coin: return (13, 18, 9, 34, 0, 0.9)
        case .bolt: return (17, 20, 10, 0, 0.3, 0.5)
        default: return (12, 14, 13, 18, 0, 0.9)
        }
    }
}

enum Stamp: String, CaseIterable { case gooseFoot, paw, heart, cloud, rainbow, sparkle, zed, honk, star, dust, drop, ripple, note, crumb, love, track, flash, pop, juice, flame, eep, ribbit, frogFoot
    case flower, leaf, dinosaur, shoe, hoof, snowflake, fire, bolt, puddle, smiley, bubble, confetti, confettiBlue, confettiPink, confettiGreen, petal, feather, neon, coin, popcorn
    case bunnyFoot, bearFoot, birdFoot, elephantFoot, bareFoot, boot, heel, tire, ski, cherry, strawberry, lemon, watermelon, mushroom, clover, tulip, sunflower, butterfly, ladybug, bee, fish, ghost, skull, moon, sun, planet, gem, crown, pumpkin, candy, donut, cookie, cupcake, iceCream
    case shell, bone, pixelHeart, balloon, envelope, paperPlane, gift, pastel, galaxy, aurora, candyStripe, lava, gold, ice, bumble, ocean, smoke, cottonCandy
    static let party: [Stamp] = [.confetti, .confettiBlue, .confettiPink, .confettiGreen]
}

struct Particle {
    var stamp: Stamp, word: String? = nil, pos: CGPoint, vel = CGVector.zero, gravity = 0.0, angle = 0.0
    var flat = false                              // lies on the ground, so it is seen at a slant
    var under = false, spin = 0.0                 // behind the character; turning as it goes
    var size: CGSize, grow = 0.0, alpha = 1.0, age = 0.0, life: Double
    var fade: Double { let t = age / life; return alpha * (stamp == .flash || stamp == .pop ? 1 : min(1, age / 0.08)) * (t < 0.5 ? 1 : (1 - t) * 2) }
}

struct SceneInput {
    var pointer: CGPoint, screen: CGRect
    var leftDown = false, leftClicked = false, rightClicked = false, scrolled = false
    var shape = DotShape.dot
}

/// All behaviour, with no windows or layers, so it can be stepped and drawn offline.
/// Coordinates are AppKit global points: origin bottom-left, y up.
final class Scene {
    // Settings
    var pack: CharacterPack { didSet { action = .idle; time = 0; rig = GooseRig(pack.species, pack.animal); rig.coat = coat; dress() } }
    /// Which of its colors an animal has.
    var coat = 0 { didSet { rig.coat = coat } }
    var accessories: [Accessory] = [] { didSet { dress() } }
    private(set) var rig: GooseRig
    private var surface: Any?
    private let canvas = GooseCanvas()
    var sizeScale = 1.0, dotSize = 12.0, sleepAfter = 60.0
    var look = DotLook.circle, tint = 0xFFFFFF
    var footprints = Footprints.goose, contrail = Contrail.cloud, showCharacter = true

    var pastimes: [Pastime] = []                  // what it may get up to while the pointer is still

    // State
    var action = Action.idle, time = 0.0
    var root = CGPoint.zero          // the character's feet
    var velocity = CGVector.zero     // along the ground, so not shortened up and down the screen
    var heading = 0.0                // ground direction to the dot: 0 right, positive away from you (up the screen)
    var facing = 1.0                 // +1 right, -1 left
    private(set) var particles: [Particle] = []
    private(set) var dot = CGPoint.zero, dotW = 12.0, dotH = 12.0, dotRadius = 6.0, squash = 0.0, bar = 0.0, swell = 1.0   // bar: how far a shape or icon has turned into the text bar
    private(set) var arrow = 0.0, arrowAngle = 0.0, arrowBoth = true      // how far the dot has turned into a resize arrow, and which way it points
    private var idleTime = 0.0, nextLook = 4.0, lastPointer = CGPoint.zero, placed = false, moving = false
    private var pressPoint: CGPoint?, stepDistance = 0.0, leftFoot = false, trailDistance = 0.0, zTimer = 0.0
    private var puffAt = 0.0
    private var reversals: [Double] = [], lastDX = 0.0, clock = 0.0, pointerTravel = 0.0, dusted = false

    var hop = 0.0                    // height of a jump, in body units
    var play: Play?, props: [Prop] = [], focus: CGPoint?   // focus: what to peck or eat instead of the dot
    var leaving: [Prop] = [], leavingAge = 0.0
    private var nextPlay = 0.0, restUntil = 0.0, lastPlay: Pastime?, upNext: [Pastime] = []
    /// Seconds of stillness before it finds something to do.
    /// Meepso wags, then sits down first, so she takes longer to get up to something.
    static func boredAfter(_ settles: Bool) -> Double { settles ? 10 : 5 }
    var fading: Double { max(0, 1 - leavingAge / 0.25) }

    init(pack: CharacterPack) { self.pack = pack; rig = GooseRig(pack.species, pack.animal) }

    /// What it holds is put away for an activity that isn't about it, and is back in its hand the moment that is over.
    var stowed: String? { didSet { if stowed != oldValue { dress() } } }
    private func dress() { rig.worn = Set(accessories.filter { $0.image == nil && $0.id != stowed }.map(\.id)); rig.skins = Dictionary(accessories.map { ($0.id, $0.skin) }) { a, _ in a }; ownVehicle = accessories.lazy.compactMap { Gear.find($0.id) }.first { $0.place == .vehicle } }
    private var ownVehicle: Gear?
    var wake: Gear.Wake { ownVehicle?.wake ?? .tyres }
    var vehicle: Bool { ownVehicle != nil }
    /// In the vehicle right now. It hops out for anything that isn't driving.
    var riding: Bool { vehicle && (play == nil || play!.kind == .drive) }
    /// Everything it may do at the moment: what you chose, plus showing off what it is wearing.
    private var ideas: [Pastime] { pastimes.isEmpty ? [] : pastimes + Pastime.allCases.filter { k in k.gear.contains { g in accessories.contains { $0.id == g } } } }
    func poof() {
        let u = tall / 104
        for n in 0..<7 { let a = Double(n) / 7 * 2 * .pi; add(Particle(stamp: .cloud, pos: CGPoint(x: root.x + cos(a) * 26 * u, y: root.y + 12 * u + sin(a) * 14 * u), vel: CGVector(dx: cos(a) * 50, dy: sin(a) * 30), size: CGSize(width: 26 * u, height: 26 * u), grow: 0.6, alpha: 0.9, life: 0.45)) }
    }
    /// Your own accessories, which are pictures.
    var pictures: [Accessory] { accessories.filter { $0.image != nil } }

    /// Draws the character for this moment.
    func paint(scale: Double, offline: Bool = false) {
        guard showCharacter, let s = GoosePainter.shared?.draw(rig, pixels: min(1000, Int(height * scale / 2) * 2), on: canvas) else { return }
        surface = offline ? GoosePainter.image(s) : s
    }
    /// The same for a window: nothing waits for the picture, so the dot stays smooth however large the character is.
    func paintLive(scale: Double) {
        guard showCharacter else { return }; canvas.wanted()
        GoosePainter.shared?.draw(rig, pixels: canvas.pixels(min(1000, Int(height * scale / 2) * 2)), on: canvas) { [weak self] s in self?.surface = s }
    }
    var detail: Double { canvas.detail }
    private var unit: Double { height / Double(GooseRig.canvas) }
    /// From the feet to the beak right now.
    func beakNow() -> CGVector { let b = rig.beak; return CGVector(dx: Double(b.x) * unit, dy: Double(b.y) * unit) }

    /// From the feet to the top of the head, above any hat.
    var headTop: CGVector {
        let (s, _) = rig.socket("head"), hat = accessories.lazy.compactMap { Gear.find($0.id) }.first { $0.place == .hat }?.rise ?? 0
        return CGVector(dx: Double(s.x) * unit, dy: Double(s.y) * unit + hat * body)
    }

    var isAsleep: Bool { action == .sleep && leaving.isEmpty || !showCharacter }
    var height: Double { pack.height * sizeScale }
    var tall: Double { pack.tall * sizeScale }

    // MARK: geometry

    // The screen is ground seen from above. Going up it is going away, so distances that way look shorter than they are.
    let flatten = GooseRig.ground
    var body: Double { tall / 1.53 }      // one model unit
    func onGround(_ from: CGPoint, _ to: CGPoint) -> CGVector { CGVector(dx: to.x - from.x, dy: (to.y - from.y) / flatten) }

    /// How far behind the dot to stop. Further when heading up the screen, so the character's own height doesn't cover the dot.
    private func gap(close: Bool = false) -> Double {
        let near = (riding ? 1.06 : close && rig.fighter ? rig.stance.best : 0.72) * body + dotSize * look.scale / 2
        let away = max(0, sin(heading))
        return close ? near : near + 0.10 * body + 1.15 * body * away * away
    }
    /// The edge of the dot nearest the character, where the beak should land.
    private var aim: CGPoint { focus ?? CGPoint(x: dot.x - cos(heading) * dotSize * 0.35, y: dot.y - sin(heading) * dotSize * 0.35 * flatten) }

    func go(_ a: Action) { if a != action { action = a; time = 0; dusted = false } }
    func restart(_ a: Action) { action = a; time = 0; dusted = false; lungeTime = 0; lunging = false }
    private var lungeTime = 0.0, lunging = false

    var busy: Bool {
        switch action {
        case .peck, .honk, .wake, .look: return time < action.duration
        case .dizzy: return time < 1.6
        default: return false
        }
    }

    // MARK: step

    /// What made a noise in the last step. Whoever runs the scene decides whether to play it.
    private(set) var noises: [Noise] = []
    func sound(_ s: Sound, _ volume: Double = 1) { noises.append(Noise(sound: s, volume: volume)) }

    func step(_ dt: Double, _ i: SceneInput) {
        clock += dt; time += dt; noises = []
        if !placed { placed = true; lastPointer = i.pointer; root = CGPoint(x: i.pointer.x - 160, y: i.pointer.y - 20) }
        let dx = i.pointer.x - lastPointer.x, dy = i.pointer.y - lastPointer.y
        let moved = hypot(dx, dy)
        lastPointer = i.pointer; dot = i.pointer
        stepDot(dt, i)
        stepParticles(dt)
        stepLeaving(dt)
        guard showCharacter else { endPlay(); return }

        let active = moved > 0.3 || i.leftDown || i.leftClicked || i.rightClicked || i.scrolled
        idleTime = active ? 0 : idleTime + dt
        pointerTravel = active ? pointerTravel + moved : 0

        // Shaking the pointer: many quick left/right reversals
        if abs(dx) > 6 { if dx * lastDX < 0 { reversals.append(clock) }; lastDX = dx }
        reversals.removeAll { clock - $0 > 0.9 }

        // The moment you do something, playtime is over
        if play != nil, pointerTravel > 3 || i.leftClicked || i.rightClicked || i.scrolled || i.leftDown { endPlay() }
        if idleTime == 0 { nextPlay = Scene.boredAfter(rig.settles); restUntil = 0 }
        var mayPlay: Bool { play == nil && !pastimes.isEmpty && idleTime >= nextPlay && idleTime < sleepAfter }   // one thing after another until it is time for a nap

        // Input reactions
        if i.leftClicked { pressPoint = i.pointer; if action != .bite { rig.strike = Bool.random() ? .stamp : .punch; rig.fist = rig.fist == 0 && !rig.handsFull ? 1 : 0; if rig.handsFull { rig.fist = 1 }; restart(.peck) } }
        if i.rightClicked { restart(.honk); emitHonk() }
        if i.leftDown, let p = pressPoint, hypot(p.x - i.pointer.x, p.y - i.pointer.y) > 8 { go(.bite) }
        if !i.leftDown { pressPoint = nil; if action == .bite { go(.idle) } }
        if reversals.count >= 6, action != .dizzy, action != .bite { reversals = []; restart(.dizzy); emitStars() }

        if action == .sleep {
            if idleTime == 0, pointerTravel > 3 || i.scrolled { restart(.wake) }
        }

        leaping = false; landed = false
        if play != nil {
            stepPlay(dt, i)
            // A breather, then the next thing, or a nap if it is due
            if play == nil { restUntil = idleTime + 1; nextLook = idleTime + 5; nextPlay = idleTime + .random(in: 2...4) }
        } else { follow(dt, i) }
        if !leaping { leap = nil }
        if action == .look, !moving, pointerTravel > 3 { go(.idle) }
        if action == .look, moving { go(.walk) }   // following you matters more than looking around

        if play == nil, !busy, action != .bite, action != .sleep || moving {
            let speed = hypot(velocity.dx, velocity.dy)
            if moving, let l = leap { go(l.gait) } else if moving {
                // Overlapping thresholds stop it flickering between gaits
                switch action {
                case .fly: if speed < 560 { go(.run) }
                case .run: if speed > 760 { go(.fly) } else if speed < 190 { go(.walk) }
                case .walk: if speed > 260 { go(.run) }
                default: go(speed > 760 ? .fly : speed > 260 ? .run : .walk)
                }
            } else if mayPlay {
                // Shuffled like a pack of cards: everything gets a turn before anything comes round again, and never the same twice running
                let all = ideas; upNext.removeAll { !all.contains($0) }
                if upNext.isEmpty { upNext = all.shuffled(); if upNext.count > 1, upNext.last == lastPlay { upNext.swapAt(0, upNext.count - 1) } }
                let next = upNext.removeLast(); lastPlay = next; begin(next, i.screen)
            } else if idleTime > sleepAfter, idleTime > restUntil {
                go(.sleep)
            } else if idleTime > nextLook, pastimes.isEmpty || idleTime + Action.look.duration <= nextPlay {      // no look round that would hold up the next thing to do
                nextLook = idleTime + 3.5; restart(.look)
            } else { go(.idle) }
            if idleTime == 0 { nextLook = 2.5 }
        }
        effects(dt)
        if play == nil { hop = max(0, hop - dt * 3.5) }   // never left hanging in the air
        do {
            rig.hop = Float(hop); rig.mayRide = riding; rig.soar = play?.kind == .drive ? 1 : 0
            if let p = play, p.kind == .weights, p.stage == 3, p.s < Press.up { let b = Press(p.s); rig.bar = [Float(b.along), Float(b.high)]; rig.strain = Float(b.strain) } else { rig.bar = nil; rig.strain = 0 }
            rig.waited = play == nil ? Float(idleTime) : 0
            rig.watching = play == nil ? nil : interest.map { [Float(($0.x - root.x) / unit), Float(($0.y - root.y) / unit)] }
            let t = onGround(root, aim)
            rig.jump = leap.map { l in .init(stage: l.stage, k: Float(l.t / l.takes[l.stage]), height: Float(l.height), slid: Float(l.slid), power: Float(l.power)) }
            rig.step(Float(dt), action: action, time: Float(time), progress: lunging ? -1 : Float(time / action.duration), heading: Float(-heading),
                     speed: Float(hypot(velocity.dx, velocity.dy) / unit), dot: [Float(t.dx / unit), Float(-t.dy / unit)])
        }
    }

    /// What there is to watch while it plays: the nearest thing that moves or gets eaten, on screen.
    private var interest: CGPoint? {
        func far(_ p: Prop) -> Double { hypot(p.pos.x - root.x, p.pos.y - root.y) }
        return props.filter { $0.alpha > 0.3 && $0.art.catchesTheEye }.min { far($0) < far($1) }?.pos
    }

    /// Chases the dot across the ground, always from directly behind, like something on a short lead.
    private func follow(_ dt: Double, _ i: SceneInput) {
        let to = onGround(root, dot), dist = hypot(to.dx, to.dy)
        if dist > 10 { heading = atan2(to.dy, to.dx) }
        if abs(to.dx) > 14 { facing = to.dx > 0 ? 1 : -1 }

        // Close in to peck or grab; otherwise stop just behind the dot, and stay on the screen
        let grabbing = action == .bite || action == .peck, rest = gap(close: grabbing)
        if action == .peck { lunge(dt, dist, rest); return }
        // Never back up: if the dot is already close enough, stand still. (A tug only shuffles back if the dot is right under its feet.)
        let stop = grabbing && dist < rest ? max(dist, 0.5 * body) : rest
        var target = CGPoint(x: dot.x - cos(heading) * stop, y: dot.y - sin(heading) * stop * flatten)
        if !grabbing {
            target.x = max(i.screen.minX + body * 0.4, min(target.x, i.screen.maxX - body * 0.4))
            target.y = max(i.screen.minY + 6, min(target.y, i.screen.maxY - body * 1.25))
        }
        let e = onGround(root, target), off = hypot(e.dx, e.dy), ahead = dist > rest && e.dx * to.dx + e.dy * to.dy > 0
        let canMove = action != .sleep && !(busy && (action == .wake || action == .dizzy || action == .honk && !ahead))
        if jumps, !grabbing {
            // Lets the dot get a little way off before he bothers, and shuffles up once it has stopped
            bound(dt, target, ready: canMove && ahead && (off > 0.40 * body || off > 9 && idleTime > 0.15)); moving = leap != nil; return
        }
        moving = canMove && !grabbing && ahead && off > (moving ? 2 : 9)
        if moving || grabbing && off > 0.5 {
            let ux = e.dx / off, uy = e.dy / off, want = grabbing ? min(off * 13, 2600) : min(max(off * 6.5, 55), 2600), k = 1 - exp(-dt * (grabbing ? 22 : 11))
            velocity.dx += (ux * want - velocity.dx) * k; velocity.dy += (uy * want - velocity.dy) * k
            // Brake in time to stop on the spot instead of sliding past it, and drop any leftover speed the wrong way
            let along = velocity.dx * ux + velocity.dy * uy, most = off * 9
            let fix = along > most ? most - along : along < 0 ? -along * (1 - exp(-dt * 30)) : 0
            velocity.dx += ux * fix; velocity.dy += uy * fix
        } else {
            let k = exp(-dt * 40); velocity.dx *= k; velocity.dy *= k
        }
        root.x += velocity.dx * dt; root.y += velocity.dy * dt * flatten
        if action == .bite {
            // The neck only stretches so far, then the goose is pulled along
            let t = onGround(root, dot), d = hypot(t.dx, t.dy), most = rest + 0.22 * body
            if d > most { root.x += t.dx * (1 - most / d); root.y += t.dy * (1 - most / d) * flatten }
        }
    }

    // MARK: jumping

    /// Froggo gets about in separate jumps: he sits still, sinks, pushes off, flies in an arc, lands and settles. He only moves while pushing and flying.
    struct Leap {
        var stage = 0, t = 0.0, takes: [Double], length: Double, power: Double, height: Double, gait: Action, slid = 0.0
        /// `far` is in body lengths, `hurry` 0 to 1.
        init(_ length: Double, unit: Double, hurry: Double) {
            let far = length / unit; self.length = length; power = min(1, 0.40 + 0.30 * far); height = min(0.42, 0.09 + 0.13 * far)
            func between(_ a: Double, _ b: Double) -> Double { a + (b - a) * hurry }
            takes = [between(0.10, 0.03), between(0.09, 0.06), (0.18 + 0.30 * height.squareRoot()) * between(1, 0.75), between(0.22, 0.08)]
            let pace = length / takes[2]; gait = pace > 1000 ? .fly : pace > 420 ? .run : .walk
        }
    }
    private(set) var leap: Leap?
    private var leaping = false, landed = false
    var hopper: Bool { pack.species == .froggo || pack.animal?.hops == true }
    var jumps: Bool { hopper && !riding }

    /// Carries on with a jump towards `to`, or starts one if `ready`. In the air he still steers a little, so he lands where the dot has got to.
    func bound(_ dt: Double, _ to: CGPoint, ready: Bool, most limit: Double = .infinity) {
        let e = onGround(root, to), off = hypot(e.dx, e.dy), most = min(limit, max(5 * unit, off * 0.55)), playing = play != nil   // big jumps one after another, not one long glide
        if leap == nil, ready { let far = min(off, most); leap = Leap(far, unit: unit, hurry: playing ? 0.25 : min(1, off / (5 * unit))) }
        guard var l = leap else { velocity = .zero; return }
        leaping = true; l.t += dt
        while l.stage < 4, l.t >= l.takes[l.stage] { l.t -= l.takes[l.stage]; l.stage += 1
            // Judges the jump as he leaves the ground, by where the dot is now
            if l.stage == 2 { let again = Leap(min(off, most), unit: unit, hurry: playing ? 0.25 : min(1, off / (5 * unit))); l.takes[2] = again.takes[2]; l.takes[3] = again.takes[3]; l.length = again.length; l.power = again.power; l.height = again.height; l.gait = again.gait }
            if l.stage == 3 { landed = true; if !playing { l.takes[3] = Leap(off, unit: unit, hurry: min(1, off / (3 * unit))).takes[3] } }   // no time to sit when the dot is getting away
        }
        if l.stage == 4 { leap = nil; velocity = .zero; if ready { bound(0, to, ready: true, most: limit) }; return }
        let pace = l.length / (l.takes[2] + l.takes[1] / 2), ux = off > 0 ? e.dx / off : 0, uy = off > 0 ? e.dy / off : 0
        switch l.stage {
        case 1: let v = min(pace * l.t / l.takes[1], off / max(dt, 0.001)); velocity = CGVector(dx: ux * v, dy: uy * v)
        case 2:
            let left = max(l.takes[2] - l.t, dt), back = velocity.dx * e.dx + velocity.dy * e.dy < 0     // the dot turned back: drop short, never fly backwards
            let want = back ? 0 : min(off / max(left, 0.001), pace * 1.7), k = 1 - exp(-dt * 20)
            velocity.dx += (ux * want - velocity.dx) * k; velocity.dy += (uy * want - velocity.dy) * k
            let along = velocity.dx * ux + velocity.dy * uy, over = along - off / max(dt, 0.001); if over > 0 { velocity.dx -= ux * over; velocity.dy -= uy * over }
        default: velocity = .zero
        }
        if l.stage == 2, !playing, l.t < 0.6 * l.takes[2] { let v = hypot(velocity.dx, velocity.dy); if v > 1000 { l.gait = .fly } else if v > 420, l.gait == .walk { l.gait = .run } }
        root.x += velocity.dx * dt; root.y += velocity.dy * dt * flatten
        if l.stage == 1 { l.slid += hypot(velocity.dx, velocity.dy) * dt / unit }
        leap = l
    }

    /// A click: dash straight in. The strike itself waits only until the beak can reach.
    private func lunge(_ dt: Double, _ dist: Double, _ rest: Double) {
        moving = false
        let near = (rig.fighter ? rig.stance.near : 0.5) * body, go = dist > rest ? dist - rest : dist < near ? dist - near : 0
        let step = max(-5200 * dt, min(go * (1 - exp(-dt * 45)), 5200 * dt))
        velocity = CGVector(dx: cos(heading) * step / max(dt, 0.001), dy: sin(heading) * step / max(dt, 0.001))
        root.x += cos(heading) * step; root.y += sin(heading) * step * flatten
        lunging = go - step > 0.5 * body && lungeTime < 0.5
        if lunging { lungeTime += dt; time = 0 }
    }

    private func stepDot(_ dt: Double, _ i: SceneInput) {
        let k = 1 - exp(-dt * 24), s = dotSize
        let (w, h) = i.shape == .text ? (s * 0.36, s * 1.7) : i.shape == .link ? (s * 1.4, s * 1.4) : (s, s)
        dotW += (w - dotW) * k; dotH += (h - dotH) * k; dotRadius = min(dotW, dotH) / 2
        bar += ((i.shape == .text ? 1 : 0) - bar) * k; if bar < 0.004 { bar = 0 }; swell += ((i.shape == .link ? 1.4 : 1) - swell) * k
        // On an edge that can be pulled the dot turns into an arrow
        if case .resize(let a, let b) = i.shape {
            let round = b ? Double.pi : 2 * .pi, turn = arrow < 0.1 || b != arrowBoth ? remainder(a - arrowAngle, 2 * .pi) : remainder(a - arrowAngle, round) * k
            arrowAngle += turn; arrowBoth = b; arrow += (1 - arrow) * k
        } else { arrow = arrow < 0.01 ? 0 : arrow * (1 - k) }
        if i.leftClicked || i.rightClicked { squash = 1 }
        squash = i.leftDown ? max(squash * exp(-dt * 10), 0.6) : squash * exp(-dt * 10)
    }

    // MARK: effects

    func add(_ p: Particle) { particles.append(p); if particles.count > 140 { particles.removeFirst() } }

    private func stepParticles(_ dt: Double) {
        for n in particles.indices {
            particles[n].age += dt; particles[n].vel.dy -= particles[n].gravity * dt
            particles[n].pos.x += particles[n].vel.dx * dt; particles[n].pos.y += particles[n].vel.dy * dt; particles[n].angle += particles[n].spin * dt
        }
        particles.removeAll { $0.age >= $0.life }
    }

    private func effects(_ dt: Double) {
        let speed = Double(hypot(velocity.dx, velocity.dy)), course = Double(atan2(velocity.dy, velocity.dx)), u = tall / 104
        let cosH: Double = cos(course), sinH: Double = sin(course) * flatten, slope = Double(atan2(sinH, cosH))
        if riding, footprints != .off, speed > 30 {
            stepDistance += speed * dt
            let back = CGPoint(x: root.x - cosH * 40 * u, y: root.y - sinH * 40 * u)
            switch wake {
            case .tyres, .tyre, .steam:
                if wake == .steam, clock > puffAt {
                    puffAt = clock + 0.16; let s = .random(in: 13...20) * u
                    add(Particle(stamp: .cloud, pos: CGPoint(x: root.x + cosH * 34 * u, y: root.y + sinH * 34 * u + 46 * u), vel: CGVector(dx: -cosH * 30, dy: 34), size: CGSize(width: s, height: s), grow: 1.1, alpha: 0.85, life: 0.9))
                }
                if stepDistance > 9 * u {
                    stepDistance = 0
                    for s in wake == .tyre ? [0.0] : [-24.0, 24] { add(Particle(stamp: .track, pos: CGPoint(x: root.x - sin(course) * s * u - cosH * 22 * u, y: root.y + (cos(course) * s * u) * flatten - sinH * 22 * u), angle: course - .pi / 2, flat: true, size: CGSize(width: 8 * u, height: 10 * u), alpha: 0.45, life: 0.9)) }
                }
            case .water:
                if stepDistance > 20 * u {
                    stepDistance = 0
                    add(Particle(stamp: .ripple, pos: back, flat: true, size: CGSize(width: 34 * u, height: 34 * u), grow: 1.3, alpha: 0.75, life: 1.2))
                    for s in [-1.0, 1] { add(Particle(stamp: .drop, pos: CGPoint(x: back.x, y: back.y + 8 * u), vel: CGVector(dx: -sin(course) * s * 60 * u, dy: 70 * u + cos(course) * s * 25 * u), gravity: 300 * u, size: CGSize(width: 7 * u, height: 7 * u), life: 0.5)) }
                }
            case .fire:
                if stepDistance > 9 * u {
                    stepDistance = 0; let up = (action == .peck ? 18 : play == nil ? 34 : 48) * u, s = .random(in: 13...19) * u
                    add(Particle(stamp: .flame, pos: CGPoint(x: back.x - cosH * 14 * u, y: back.y - sinH * 14 * u + up), vel: CGVector(dx: -cosH * 50, dy: -sinH * 50), size: CGSize(width: s, height: s), grow: -0.7, life: 0.35))
                }
            case .air:
                if stepDistance > 22 * u {
                    stepDistance = 0
                    add(Particle(stamp: .sparkle, pos: CGPoint(x: root.x - cosH * 20 * u + .random(in: -14...14) * u, y: root.y - sinH * 20 * u + 14 * u), vel: CGVector(dx: 0, dy: -16), angle: .random(in: 0...1), size: CGSize(width: 10 * u, height: 10 * u), life: 0.8))
                }
            }
        } else if pack.animal?.swims == true, !riding {      // no feet, so no footprints: it leaves bubbles, or whatever was chosen, floating behind it
            stepDistance += speed * dt
            if footprints != .off, speed > 20, stepDistance > 24 * u {
                stepDistance = 0; let s = .random(in: 6...11) * u
                add(Particle(stamp: footprints == .puddle ? .bubble : footprints.stamp!, pos: CGPoint(x: root.x - cosH * 34 * u + .random(in: -6...6) * u, y: root.y - sinH * 34 * u + .random(in: 26...46) * u), vel: CGVector(dx: 0, dy: 26 * u), under: true, size: CGSize(width: s, height: s), grow: 0.3, alpha: 0.8, life: 0.9))
            }
        } else if landed || leap == nil && (action == .walk || action == .run || action == .fly && !pack.flies), !riding, footprints != .off {
            stepDistance += speed * dt
            let hops = hopper      // lands on both feet, further apart, and only marks the ground where he lands
            if landed || stepDistance > (hops ? 60 : 17) * u {
                stepDistance = 0; leftFoot.toggle(); let way = landed ? heading : course
                for s in hops ? [-13 * u, 13 * u] : [(leftFoot ? 1.0 : -1.0) * 4 * u] { add(Particle(stamp: footprints.stamp!, pos: CGPoint(x: root.x - sin(way) * s, y: root.y + cos(way) * s * flatten), angle: footprints.upright ? 0 : way - .pi / 2, flat: true, under: true,
                             size: CGSize(width: 11 * u, height: 11 * u), alpha: 0.75, life: 0.9)) }   // gone within a second
            }
        }
        if action == .fly, contrail != .off {
            trailDistance += speed * dt
            let k = contrail.style, spacing = k.gap * u
            var n = 0
            while trailDistance > spacing, n < 12 {
                trailDistance -= spacing; n += 1
                let back = trailDistance + 26 * u
                var p = CGPoint(x: root.x - cosH * back, y: root.y + tall * (pack.flies || riding ? 0.47 : 0.24) - sinH * back)
                if k.scatter == 0 { add(Particle(stamp: contrail.stamp!, pos: p, angle: slope, under: true, size: CGSize(width: 12 * u, height: k.size * u), alpha: 0.85, life: k.life)); continue }
                p.x += .random(in: -k.scatter...k.scatter) * 0.7 * u; p.y += .random(in: -k.scatter...k.scatter) * u
                let s = k.size * .random(in: 0.8...1.2) * u, turns = [.confetti, .petal, .feather, .snow, .candy, .cookie, .donut, .lemon, .clover, .shell].contains(contrail)
                let stamp = contrail == .confetti ? Stamp.party.randomElement()! : contrail.stamp!
                add(Particle(stamp: stamp, pos: p, vel: CGVector(dx: 0, dy: -k.fall), angle: turns ? .random(in: 0...6) : .random(in: -0.35...0.35), under: true, spin: turns ? .random(in: -4...4) : 0, size: CGSize(width: s, height: s), grow: k.grow, alpha: contrail == .cloud ? 0.7 : 0.95, life: k.life))
            }
        } else { trailDistance = 0 }
        if action == .sleep {
            zTimer -= dt
            if zTimer <= 0 {
                zTimer = 1.4
                let b = beakNow()
                add(Particle(stamp: .zed, pos: CGPoint(x: root.x + b.dx * 0.8, y: root.y + b.dy + 14 * u), vel: CGVector(dx: 7 * facing, dy: 17), angle: 0.15 * -facing,
                             size: CGSize(width: 13 * u, height: 13 * u), grow: 0.6, life: 2.4))
            }
        } else { zTimer = 0.6 }
        if action == .peck, !dusted, !lunging, time > 0.04 {
            dusted = true
            for n in 0..<5 {
                let a: Double = Double(n) / 5 * 2 * Double.pi + 0.4
                add(Particle(stamp: .dust, pos: aim, vel: CGVector(dx: cos(a) * 70, dy: sin(a) * 70), size: CGSize(width: 5 * u, height: 5 * u), life: 0.3))
            }
        }
    }
    func emitHonk() {
        let u = tall / 104, b = beakNow()
        add(Particle(stamp: pack.species == .goose ? .honk : pack.species == .froggo ? .ribbit : .eep, word: pack.animal?.word, pos: CGPoint(x: root.x + b.dx + 8 * facing * u, y: root.y + b.dy + 30 * u), vel: CGVector(dx: 6 * facing, dy: 14), angle: 0.12 * facing,
                     size: CGSize(width: 54 * u, height: 20 * u), grow: 0.15, life: 0.9))
    }
    private func emitStars() {
        let u = tall / 104, b = beakNow()
        for n in 0..<5 {
            let a: Double = Double(n) / 5 * 2 * Double.pi
            add(Particle(stamp: .star, pos: CGPoint(x: root.x + b.dx * 0.6 + cos(a) * 20 * u, y: root.y + b.dy + 22 * u + sin(a) * 7 * u), vel: CGVector(dx: -sin(a) * 22, dy: cos(a) * 9),
                         angle: a, size: CGSize(width: 11 * u, height: 11 * u), life: 1.5))
        }
    }

    // MARK: drawing data

    struct Sprite { var contents: Any?; var origin: CGPoint; var size: CGSize; var anchor: CGPoint; var sockets: [String: Socket] }

    /// The character for this frame.
    func sprite() -> Sprite {
        var p = root
        if action == .peck || action == .bite || action == .eat {
            // Put the beak right on the dot
            let k = Double(rig.grip), b = beakNow()
            p.x += (aim.x - b.dx - p.x) * k; p.y += (aim.y - b.dy - p.y) * k
        }
        var worn: [String: Socket] = [:]
        for a in pictures {
            let (s, pitch) = rig.socket(a.socket), c = Double(GooseRig.canvas)
            worn[a.socket] = Socket(x: 0.5 + Double(s.x) / c, y: 1 - (Double(s.y) - Double(GooseRig.bottom)) / c, angle: -Double(pitch) * 180 / .pi * facing)
        }
        return Sprite(contents: surface, origin: p, size: CGSize(width: height, height: height), anchor: CGPoint(x: 0.5, y: 1 + Double(GooseRig.bottom / GooseRig.canvas)), sockets: worn)
    }
}
