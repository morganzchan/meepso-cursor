import AppKit
import ImageIO

/// What the character is doing.
enum Action: String, CaseIterable {
    case idle, look, walk, run, fly, peck, bite, honk, dizzy, sleep, wake, swim, eat, dance, slash, shoot, sit, hop, play

    /// How long a one-off action takes. The others go on until something else happens.
    var duration: Double {
        switch self {
        case .peck: return 0.46
        case .honk: return 0.75
        case .wake: return 0.6
        case .look: return 2.4
        default: return 1
        }
    }
}

/// Where a worn picture sits: across and down the drawn square, degrees clockwise.
struct Socket { var x = 0.5, y = 0.5, angle = 0.0 }

/// A 3D character.
final class CharacterPack {
    let name: String, species: Species, animal: Animal?
    /// Takes to the air when it hurries, or never leaves it. The others run.
    var flies: Bool { species == .goose || animal?.flies == true || animal?.swims == true }
    /// Height of the drawn square, and of the character inside it, in points.
    let height: Double, tall: Double
    private struct File: Decodable { var name: String?, model: String?, height: Double? }

    init?(folder: URL) {
        guard GoosePainter.shared != nil, let d = try? Data(contentsOf: folder.appendingPathComponent("character.json")),
              let f = try? JSONDecoder().decode(File.self, from: d), let m = f.model.flatMap(Species.init) else { return nil }
        name = f.name ?? "Goose"; species = m; animal = nil; tall = min(400, max(24, f.height ?? 104)); height = tall / 1.53 * Double(GooseRig.canvas)
    }
    /// One of the animals drawn from Animals.swift.
    init(_ a: Animal) { name = a.name; species = .animal; animal = a; tall = 104; height = tall / 1.53 * Double(GooseRig.canvas) }
}

/// Something worn, held or driven. The built-in ones are part of the 3D model; your own are pictures.
final class Accessory {
    let id: String, name: String, socket: String, skin: Int, anchor: CGPoint, scale: Double, image: CGImage?
    private struct File: Decodable { var name: String?, socket: String?, anchor: [Double]?, scale: Double? }

    init(builtIn g: Gear, skin: Int = 0) { id = g.id; name = g.name; socket = ""; self.skin = skin; anchor = .zero; scale = 1; image = nil }

    /// `scale` is the image's height as a fraction of the square the character is drawn in.
    init?(folder: URL) {
        let kinds: Set<String> = ["png", "webp", "heic", "tiff", "gif"]
        let all = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        guard let url = all.filter({ kinds.contains($0.pathExtension.lowercased()) }).min(by: { $0.lastPathComponent < $1.lastPathComponent }),
              let src = CGImageSourceCreateWithURL(url as CFURL, nil),
              let img = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceShouldCacheImmediately: true,
                  kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 400] as CFDictionary) else { return nil }
        let f = (try? Data(contentsOf: folder.appendingPathComponent("accessory.json"))).flatMap { try? JSONDecoder().decode(File.self, from: $0) }
        id = folder.lastPathComponent; skin = 0; image = img
        name = f?.name ?? folder.lastPathComponent; socket = f?.socket ?? "head"
        let a = f?.anchor ?? []
        anchor = a.count == 2 ? CGPoint(x: a[0], y: a[1]) : CGPoint(x: 0.5, y: 0.5); scale = f?.scale ?? 0.3
    }
}

/// Finds the characters in the app, the built-in gear, and accessories the user added in Application Support.
enum Library {
    static let userFolder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("MeepsoCursor")
    static var bundled = Bundle.main.resourceURL!

    private static func folders(_ root: URL) -> [URL] {
        let items = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)) ?? []
        return items.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true }
    }
    private static func json(_ u: URL) -> [String: Any] { (try? Data(contentsOf: u)).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:] }

    struct Entry: Identifiable { let id: String, title: String, shelf: Gear.Shelf, folder: URL? }

    static func character(_ id: String) -> CharacterPack? { GoosePainter.shared == nil ? nil : Animal.find(id).map { CharacterPack($0) } }

    /// The built-in gear in its own order, then the user's.
    static func accessories() -> [Entry] {
        (Gear.all.map { Entry(id: $0.id, title: $0.name, shelf: $0.shelf, folder: nil) } + folders(userFolder.appendingPathComponent("Accessories")).filter { Gear.find($0.lastPathComponent) == nil }.map {
            let j = json($0.appendingPathComponent("accessory.json")), c = (j["category"] as? String)?.lowercased()
            return Entry(id: $0.lastPathComponent, title: j["name"] as? String ?? $0.lastPathComponent, shelf: Gear.Shelf.allCases.first { $0.rawValue.lowercased() == c } ?? .wearables, folder: $0)
        }).byName(\.title)
    }
    static func accessory(_ id: String, skin: Int = 0) -> Accessory? {
        if let g = Gear.find(id) { return Accessory(builtIn: g, skin: skin) }
        return Accessory(folder: userFolder.appendingPathComponent("Accessories").appendingPathComponent(id))
    }
    /// Called when the app starts.
    static func createUserFolders() {
        try? FileManager.default.createDirectory(at: userFolder.appendingPathComponent("Accessories"), withIntermediateDirectories: true)
    }
}

extension Array {
    /// In the order of the alphabet, however long the numbers in them are.
    func byName(_ name: KeyPath<Element, String>) -> [Element] { sorted { $0[keyPath: name].localizedStandardCompare($1[keyPath: name]) == .orderedAscending } }
    func appending(_ more: [Element]) -> [Element] { self + more }
}
// What the window and the menu list: by name, with "Off" first.
extension Footprints { static let listed = [off] + allCases.filter { $0 != .off }.byName(\.title) }
extension Contrail { static let listed = [off] + allCases.filter { $0 != .off }.byName(\.title) }
extension Pastime { static let listed = everyday.byName(\.title) }
