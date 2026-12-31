/// Everything the goose can wear, hold or drive. The shapes are in GooseShader; `kind` is the number used there.
struct Gear {
    enum Shelf: String, CaseIterable { case wearables = "Wearables", props = "Props", vehicles = "Vehicles" }
    /// Where it goes. Only one thing fits in each place at a time.
    enum Place: Int { case hat, eyes, neck, back, hand, vehicle, feet }
    let id: String, name: String, place: Place, kind: Int, shelf: Shelf
    /// Set for things made from a list of shapes instead of having code of their own in the shader.
    var model: Model?
    struct Model {
        /// Held or driven like the original with this number.
        var like: Int, solids: [Solid], looks: [(String, [Int])], long: Float = 0.5, rise = 0.2, act: Pastime?, wake = Wake.tyres
        /// Its colors in one of its skins. A leading 1 (0x1RRGGBB) glows, a leading 2 is soft like cloth.
        func colors(_ n: Int) -> [SIMD4<Float>] { looks[looks.indices.contains(n) ? n : 0].1.map { Cluster.color($0 & 0xFFFFFF, shine: Float($0 >> 24)) } }
    }

    private static func set(_ place: Place, _ shelf: Shelf, _ items: [(String, String)]) -> [Gear] {
        items.enumerated().map { Gear(id: $1.0, name: $1.1, place: place, kind: $0 + 1, shelf: shelf) }
    }
    static let all: [Gear] =
        set(.hat, .wearables, [("top-hat", "Top hat"), ("party-hat", "Party hat"), ("crown", "Crown"), ("baseball-cap", "Baseball cap"), ("cowboy-hat", "Cowboy hat"), ("wizard-hat", "Wizard hat"), ("beanie", "Beanie"), ("headphones", "Headphones")])
        + set(.eyes, .wearables, [("sunglasses", "Sunglasses")])
        + set(.neck, .wearables, [("scarf", "Scarf"), ("bow-tie", "Bow tie")])
        + set(.back, .wearables, [("backpack", "Backpack"), ("cape", "Cape"), ("angel-wings", "Angel wings")])
        + set(.feet, .wearables, [("rain-boots", "Rain boots")])
        + set(.hand, .props, [("sword", "Sword"), ("knife", "Knife"), ("handgun", "Handgun"), ("assault-rifle", "Assault rifle"), ("katana", "Katana"), ("laser-sword", "Laser sword"), ("battle-axe", "Battle axe"), ("baseball-bat", "Baseball bat"),
            ("rocket-launcher", "Rocket launcher"), ("water-blaster", "Water blaster"), ("magic-wand", "Magic wand"), ("fishing-rod", "Fishing rod"), ("guitar", "Guitar"), ("umbrella", "Umbrella"), ("bubble-wand", "Bubble wand")])
        + set(.vehicle, .vehicles, [("convertible", "Convertible"), ("jeep", "Jeep"), ("lamborghini", "Lamborghini"), ("motorcycle", "Motorcycle"), ("boat", "Boat"), ("submarine", "Submarine"), ("jet", "Jet"), ("spaceship", "Spaceship"),
            ("ufo", "UFO"), ("hot-air-balloon", "Hot air balloon"), ("helicopter", "Helicopter"), ("tank", "Tank"), ("steam-train", "Steam train"), ("skateboard", "Skateboard"), ("magic-carpet", "Magic carpet")])
        + moreWear + moreHeld + moreRides

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    static func find(_ id: String) -> Gear? { byID[id] }
    // By shelf, through one function: two near-identical filters here came out swapped in optimized builds
    private static func ids(_ s: Shelf) -> [String] { all.filter { $0.shelf == s }.map(\.id) }
    static let hands = ids(.props)
    static let vehicles = ids(.vehicles)

    /// How far a hat rises above the head, in model units.
    var rise: Double { model?.rise ?? [0.30, 0.42, 0.20, 0.08, 0.26, 0.50, 0.18, 0.08][min(7, kind - 1)] }

    /// What a vehicle leaves behind it.
    enum Wake { case tyres, tyre, water, fire, air, steam }
    var wake: Wake {
        if let m = model { return m.wake }
        switch id {
        case "motorcycle", "skateboard": return .tyre
        case "boat", "submarine": return .water
        case "jet", "spaceship": return .fire
        case "ufo", "hot-air-balloon", "helicopter", "magic-carpet": return .air
        case "steam-train": return .steam
        default: return .tyres
        }
    }
}
