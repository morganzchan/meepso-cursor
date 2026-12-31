import AppKit
import Combine

/// Everything the user can change. The menu and the window both edit this; it saves itself.
final class Settings: ObservableObject {
    private let store: UserDefaults
    var changed: () -> Void = {}

    @Published var accessories: [String] { didSet { save("accessories", accessories) } }
    /// The chosen skin of each accessory; missing means the original.
    @Published var skins: [String: Int] { didSet { save("skins", skins) } }
    @Published var size: Double { didSet { save("size", size) } }
    @Published var dot: Double { didSet { save("dot", dot) } }
    @Published var look: DotLook { didSet { save("look", look.rawValue) } }
    /// The dot's color, as 0xRRGGBB.
    @Published var tint: Int { didSet { save("tint", tint) } }
    /// Where it goes to be out of the way, and how many seconds after you last used the mouse.
    @Published var perch: Perch { didSet { save("perch", perch.rawValue) } }
    @Published var perchAfter: Double { didSet { save("perchAfter", perchAfter) } }
    /// How wide the strip is that it roams in at the edges, as a share of the screen's shorter side. At half it is the whole screen.
    @Published var edge: Double { didSet { save("edge", edge) } }
    /// How much further from the dot it stays, in points.
    @Published var distance: Double { didSet { save("distance", distance) } }
    @Published var nap: Double { didSet { save("nap", nap) } }
    @Published var footprints: Footprints { didSet { save("footprints", footprints.rawValue) } }
    @Published var contrail: Contrail { didSet { save("contrail", contrail.rawValue) } }
    @Published var pastimes: [String] { didSet { save("pastimes", pastimes) } }
    @Published var react: Bool { didSet { save("react", react) } }
    @Published var sound: Bool { didSet { save("sound", sound) } }
    @Published var show: Bool { didSet { save("show", show) } }
    @Published var paused = false { didSet { if paused != oldValue { changed() } } }   // not saved

    static let sizes: [(String, Double)] = [("Small", 0.7), ("Medium", 1), ("Large", 1.5), ("Huge", 2.2)]
    static let dots: [(String, Double)] = [("Small", 9), ("Medium", 12), ("Large", 17)]
    static let edges: [(String, Double)] = [("Narrow", 0.08), ("Medium", 0.15), ("Wide", 0.25), ("Extra Wide", 0.35)]
    static let distances: [(String, Double)] = [("Close", 0), ("A Little Away", 80), ("Away", 160), ("Far Away", 300)]
    /// The stops on the slider for how soon it gets out of the way, in seconds.
    static let waits: [Double] = [1, 2, 3, 5, 10, 15, 30, 60, 120, 300]
    static func waitStop(_ s: Double) -> Int { waits.indices.min { abs(waits[$0] - s) < abs(waits[$1] - s) }! }
    /// The stops on the nap slider, in seconds.
    static let naps: [Double] = [5, 10, 15, 30, 60, 120, 180, 300, 600, 900, 1800]
    static func nap(_ s: Double) -> String { s < 60 ? "\(Int(s)) sec" : "\(Int(s / 60)) min" }
    /// Which stop is nearest, for times saved before there was a slider.
    static func napStop(_ s: Double) -> Int { s >= naps.last! ? naps.count - 1 : naps.indices.min { abs(naps[$0] - s) < abs(naps[$1] - s) }! }

    init(_ d: UserDefaults = .standard) {
        store = d
        d.register(defaults: ["accessories": [String](), "size": 1.0, "dot": 12.0, "look": "circle", "tint": 0xFFFFFF, "nap": 60.0, "perch": "off", "perchAfter": 5.0, "distance": 0.0, "edge": 0.15, "footprints": "paw", "contrail": "cloud", "pastimes": Pastime.everyday.map(\.rawValue), "react": true, "show": true, "sound": true])
        accessories = d.stringArray(forKey: "accessories") ?? []
        skins = d.dictionary(forKey: "skins") as? [String: Int] ?? [:]
        size = d.double(forKey: "size"); dot = d.double(forKey: "dot"); look = DotLook(rawValue: d.string(forKey: "look") ?? "") ?? .circle; tint = d.integer(forKey: "tint") & 0xFFFFFF; nap = Settings.naps[Settings.napStop(d.double(forKey: "nap"))]
        perch = Perch(rawValue: d.string(forKey: "perch") ?? "") ?? .off; perchAfter = Settings.waits[Settings.waitStop(d.double(forKey: "perchAfter"))]; edge = max(0.05, min(0.5, d.double(forKey: "edge"))); distance = max(0, min(400, d.double(forKey: "distance")))
        footprints = Footprints(rawValue: d.string(forKey: "footprints") ?? "") ?? .paw
        contrail = Contrail(rawValue: d.string(forKey: "contrail") ?? "") ?? .cloud
        pastimes = d.stringArray(forKey: "pastimes") ?? []
        react = d.bool(forKey: "react"); show = d.bool(forKey: "show"); sound = d.bool(forKey: "sound")
        // Lists saved before there was fetch get it too, once
        if !d.bool(forKey: "knowsFetch") { d.set(true, forKey: "knowsFetch"); if !pastimes.isEmpty, !pastimes.contains("fetch") { pastimes.append("fetch"); d.set(pastimes, forKey: "pastimes") } }
    }
    private func save(_ key: String, _ v: Any) { store.set(v, forKey: key); changed() }

    func toggle(_ p: Pastime) { if pastimes.contains(p.rawValue) { pastimes.removeAll { $0 == p.rawValue } } else { pastimes.append(p.rawValue) } }
    func toggle(_ accessory: String) {
        if accessories.contains(accessory) { accessories.removeAll { $0 == accessory } } else {
            // One thing in each place: a new hat replaces the old one
            let place = Gear.find(accessory)?.place, one = Gear.all.filter { $0.place == place }.map(\.id)
            accessories = accessories.filter { !one.contains($0) } + [accessory]
        }
    }

    /// Meepso, or nothing if this Mac can't draw her.
    func loadPack() -> CharacterPack? { Library.character("meepso") }
    private var worn: [String: Accessory] = [:]
    func dress(_ s: Scene) {
        s.sizeScale = size; s.dotSize = dot; s.look = look; s.tint = tint; s.sleepAfter = nap; s.perch = perch; s.perchAfter = perchAfter; s.distance = distance; s.edge = edge; s.footprints = footprints; s.contrail = contrail; s.showCharacter = show; s.pastimes = pastimes.compactMap(Pastime.init)
        func key(_ id: String) -> String { "\(id)#\(skins[id] ?? 0)" }
        for id in accessories where worn[key(id)] == nil { worn[key(id)] = Library.accessory(id, skin: skins[id] ?? 0) }
        let next = accessories.compactMap { worn[key($0)] }
        if next.map({ key($0.id) }) != s.accessories.map({ "\($0.id)#\($0.skin)" }) { s.accessories = next }
    }
    func forgetArt() { worn = [:] }
}
