import AppKit
import simd

/// Another set of colours for an accessory, prop or vehicle. `colors` replaces numbered colours in the goose shader.
struct Skin {
    let name: String, colors: [Int: Int]
    init(_ name: String, _ colors: [Int: Int] = [:]) { self.name = name; self.colors = colors }

    /// Five for each built-in item. The first is how it was made.
    static let all = classic.merging(Gear.all.compactMap { g in g.model.map { m in (g.id, m.looks.map { l in Skin(l.0, Dictionary(uniqueKeysWithValues: l.1.prefix(3).enumerated().map { ($0 + 100, $1 & 0xFFFFFF) })) }) } }) { a, _ in a }
    private static let classic: [String: [Skin]] = [
        "top-hat": [Skin("Classic"), Skin("Royal", [2: 0x5B3A9E, 1: 0xFFC247]), Skin("Snow", [2: 0xF4F1FA, 1: 0x4DA3E8]), Skin("Emerald", [2: 0x1F7A55, 1: 0xF6D365]), Skin("Rose", [2: 0xF08BB0, 1: 0xFFF3F7])],
        "party-hat": [Skin("Candy"), Skin("Ocean", [3: 0x3FA7E8, 4: 0xDDF5FF]), Skin("Lime", [3: 0x79C943, 4: 0xFFF27A]), Skin("Midnight", [3: 0x3B3570, 4: 0xFFD35A]), Skin("Fire", [3: 0xF0483E, 4: 0xFFB347])],
        "sunglasses": [Skin("Black"), Skin("Red", [2: 0xD9363E, 6: 0xFFD0D0]), Skin("Blue", [2: 0x2E6FD9, 6: 0xCFE6FF]), Skin("Gold", [2: 0xE0A21B, 6: 0xFFF3C4]), Skin("Pink", [2: 0xF06BA6, 6: 0xFFE3F0])],
        "crown": [Skin("Gold"), Skin("Silver", [9: 0xD5DCEA, 21: 0xA9B2C6, 1: 0x4DA3E8, 5: 0xB08CF0]), Skin("Rose gold", [9: 0xF2A99A, 21: 0xD98476, 1: 0xFFFFFF, 5: 0xE0588F]), Skin("Emerald", [9: 0x3FBF7F, 21: 0x2A8A5B, 1: 0xFFE07A, 5: 0xFFFFFF]), Skin("Dark", [9: 0x44404F, 21: 0x2B2833, 1: 0xE0353E, 5: 0xE0353E])],
        "baseball-cap": [Skin("Red"), Skin("Blue", [1: 0x3C82E0, 5: 0xFFFFFF, 15: 0xDCEBFF]), Skin("Green", [1: 0x3FA35B, 5: 0xFFD24D]), Skin("Black", [1: 0x37363F, 5: 0x23222A, 15: 0x9A98A8]), Skin("Pink", [1: 0xFF9CC2, 5: 0xE0588F, 15: 0xFFFFFF])],
        "cowboy-hat": [Skin("Tan"), Skin("Black", [10: 0x37333D, 24: 0x8A6A3A]), Skin("White", [10: 0xF6F0E4, 24: 0xA8703F]), Skin("Sheriff", [10: 0xC9995A, 24: 0x5B2D2A, 9: 0xFFE07A]), Skin("Pink", [10: 0xFF8FBC, 24: 0xFFFFFF, 9: 0xFFD24D])],
        "wizard-hat": [Skin("Purple"), Skin("Midnight", [27: 0x2A3568, 4: 0xDDF5FF, 9: 0x8FB8F0]), Skin("Forest", [27: 0x2F7350, 4: 0xFFE07A]), Skin("Crimson", [27: 0xA82C3E, 4: 0xFFD27A]), Skin("Witch", [27: 0x2E2A38, 4: 0xFF9B3D, 9: 0xFF9B3D])],
        "beanie": [Skin("Pink"), Skin("Blue", [3: 0x4B8FE6]), Skin("Mustard", [3: 0xF0B429]), Skin("Red", [3: 0xDB3F48]), Skin("Charcoal", [3: 0x4A4856, 15: 0xB7B4C6, 23: 0xFF7A59])],
        "headphones": [Skin("Red"), Skin("Blue", [1: 0x3C8CF0]), Skin("White", [1: 0xF4F1FA, 2: 0xD5DAE6, 23: 0x9AA6B8]), Skin("Gold", [1: 0xFFCF4A, 2: 0x3A3442]), Skin("Mint", [1: 0x74D6B8, 2: 0x3C5A66])],
        "bow-tie": [Skin("Red"), Skin("Navy", [1: 0x34498F]), Skin("Pink", [1: 0xFF8FBC]), Skin("Black", [1: 0x33303D, 23: 0x6E6A80]), Skin("Gold", [1: 0xE8B436, 23: 0xFFF6D6])],
        "cape": [Skin("Hero"), Skin("Royal", [1: 0x5B3A9E]), Skin("Night", [1: 0x2B2937, 9: 0x8F2632]), Skin("Sky", [1: 0x3FA7E8, 9: 0xFFFFFF]), Skin("Forest", [1: 0x2F8A57, 9: 0xE0C27A])],
        "angel-wings": [Skin("White"), Skin("Gold", [23: 0xFFE08A, 14: 0xFFC247]), Skin("Dark", [23: 0x4A4658, 14: 0x2B2833]), Skin("Pink", [23: 0xFFC2DA, 14: 0xFF8FBC]), Skin("Ice", [23: 0xCDF1FF, 14: 0x74C4F0])],
        "rain-boots": [Skin("Yellow"), Skin("Red", [21: 0xE0454C, 1: 0x3A2C3C]), Skin("Blue", [21: 0x3C8CF0, 1: 0xFFD24D]), Skin("Green", [21: 0x4FA35A, 1: 0x2F6B3C]), Skin("Pink", [21: 0xFF8FBC, 1: 0xE0588F])],
        "katana": [Skin("Crimson"), Skin("Navy", [1: 0x3C62C0]), Skin("Black", [1: 0x6E6A80, 7: 0x3B3A44, 14: 0xB6BAC8, 9: 0x8A8798]), Skin("Jade", [1: 0x3FA35B, 7: 0x9BE0BE, 14: 0xE6FFF2]), Skin("Sakura", [1: 0xFF8FBC, 7: 0xFFD3E4, 14: 0xFFFFFF, 9: 0xFFFFFF])],
        "laser-sword": [Skin("Blue"), Skin("Green", [26: 0x5BF06A]), Skin("Red", [26: 0xFF3B46]), Skin("Purple", [26: 0xB45CFF]), Skin("Gold", [26: 0xFFD23C, 7: 0x4A4658])],
        "battle-axe": [Skin("Steel"), Skin("Gold", [7: 0xFFCF4A, 14: 0xFFF0B0, 9: 0xD9434A]), Skin("Obsidian", [7: 0x34303F, 14: 0xE0454C, 10: 0x5A4A48]), Skin("Frost", [7: 0x8EDCFA, 14: 0xF2FDFF, 10: 0x5B7FB0]), Skin("Viking", [7: 0x9A8F86, 14: 0xE6DED2, 9: 0x7A5636, 24: 0xC0392B])],
        "baseball-bat": [Skin("Wood"), Skin("Black", [29: 0x3A3845]), Skin("Blue", [29: 0x4B8FE6, 1: 0xFFFFFF]), Skin("Pink", [29: 0xFF9CC2, 1: 0xFFFFFF]), Skin("Aluminium", [29: 0xC9D0DD, 1: 0x2E6FD9])],
        "rocket-launcher": [Skin("Army"), Skin("Desert", [12: 0xC9A877, 7: 0xE6D2A8]), Skin("Black", [12: 0x3E3D49, 7: 0x8A8798]), Skin("Arctic", [12: 0xE6ECF5, 7: 0x5BB8F5]), Skin("Pink", [12: 0xFF8FBC, 7: 0xFFFFFF])],
        "water-blaster": [Skin("Green"), Skin("Pink", [25: 0xFF7FB0, 5: 0x8E6BE0]), Skin("Blue", [25: 0x3C9CF0, 5: 0xFFD24D]), Skin("Yellow", [25: 0xFFD23C, 5: 0xE0454C, 4: 0xFFFFFF]), Skin("Black", [25: 0x3E3D49, 5: 0x5BE0C0, 4: 0x5BE0C0])],
        "magic-wand": [Skin("Star"), Skin("Fairy", [27: 0xFF8FBC, 4: 0xFFC2DA]), Skin("Frost", [27: 0x4DA3E8, 4: 0xCDF1FF]), Skin("Forest", [27: 0x3F8F55, 4: 0xC8F27A]), Skin("Classic", [27: 0x23222A, 4: 0xFFFFFF])],
        "fishing-rod": [Skin("Red"), Skin("Blue", [1: 0x3C82E0]), Skin("Bamboo", [1: 0xC9A84E, 9: 0x7A5636]), Skin("Black", [1: 0x37363F, 10: 0x5A5866]), Skin("Pink", [1: 0xFF8FBC, 10: 0xFFFFFF])],
        "guitar": [Skin("Acoustic"), Skin("Red", [30: 0xD9363E, 9: 0xFFFFFF]), Skin("Blue", [30: 0x3C82E0, 9: 0xFFFFFF, 10: 0xF1F5FA]), Skin("Black", [30: 0x33303D, 9: 0xFFCF4A]), Skin("Pink", [30: 0xFF8FBC, 24: 0xFFE3F0, 9: 0xE0588F])],
        "umbrella": [Skin("Red"), Skin("Blue", [1: 0x3C82E0]), Skin("Rainy", [1: 0xFFD23C, 23: 0x5BB8F5]), Skin("Watermelon", [1: 0x4FAE5A, 23: 0xFF6B78]), Skin("Black", [1: 0x33303D, 23: 0x4F4B5E])],
        "bubble-wand": [Skin("Pink"), Skin("Blue", [3: 0x4B9CF0]), Skin("Yellow", [3: 0xFFD23C]), Skin("Green", [3: 0x5CC46A]), Skin("Purple", [3: 0x9A6BE8])],
        "scarf": [Skin("Red"), Skin("Blue", [1: 0x3C82E0]), Skin("Green", [1: 0x3FA35B]), Skin("Mustard", [1: 0xF0B429]), Skin("Lavender", [1: 0xA98BE8])],
        "backpack": [Skin("Blue"), Skin("Red", [5: 0xE0454C, 4: 0xFFE3B8]), Skin("Forest", [5: 0x4C8A4A, 4: 0xD9B178]), Skin("Pink", [5: 0xF58AB5, 4: 0xFFF6FA]), Skin("Black", [5: 0x3A3845, 4: 0xFF9B3D])],
        "sword": [Skin("Steel"), Skin("Gold", [7: 0xFFCF4A, 14: 0xFFF0B0, 9: 0xF4F1FA, 10: 0x8E2F3C]), Skin("Obsidian", [7: 0x34303F, 14: 0xE0454C, 9: 0x8A8798, 10: 0x7A2430]), Skin("Ice", [7: 0x8EDCFA, 14: 0xF2FDFF, 9: 0x3F8FD6, 10: 0x2C5A94]), Skin("Emerald", [7: 0x59CF8D, 14: 0xDDFBE6, 9: 0xE0A21B, 10: 0x6B4A2E])],
        "knife": [Skin("Kitchen"), Skin("Tactical", [7: 0x3B3A44, 14: 0xA9ACB8, 10: 0x23222A, 9: 0x6E6C7C]), Skin("Gold", [7: 0xFFCF4A, 14: 0xFFF0B0, 10: 0xF4F1FA, 9: 0xE0A21B]), Skin("Sakura", [7: 0xF9C6DA, 14: 0xFFF4F9, 10: 0xE0588F, 9: 0xFFFFFF]), Skin("Toxic", [7: 0x9BE84A, 14: 0xEDFFCF, 10: 0x3A3845, 9: 0x9BE84A])],
        "handgun": [Skin("Black"), Skin("Silver", [18: 0xC3C8D4, 19: 0x5A5D6B, 20: 0xEEF1F7]), Skin("Two-tone", [18: 0x4A4B55, 19: 0x1E1E26, 20: 0xE2B23C]), Skin("Desert", [18: 0xC9A877, 19: 0x6E5636, 20: 0x8D909B]), Skin("Royal", [18: 0x6B4BC0, 19: 0x35226B, 20: 0xD9CCFF])],
        "assault-rifle": [Skin("Wood"), Skin("Black", [8: 0x3C3D47, 10: 0x2A2A33]), Skin("Desert", [8: 0xA58A60, 10: 0xD2B384]), Skin("Arctic", [8: 0x9AA6B8, 10: 0xF1F5FA]), Skin("Gold", [8: 0xE8B436, 10: 0x3A2C3C])],
        "convertible": [Skin("Cherry"), Skin("Sky", [1: 0x5BB8F5, 15: 0xFFFFFF]), Skin("Mint", [1: 0x7ED9B5, 15: 0xFFF6E0]), Skin("Midnight", [1: 0x343A6B, 15: 0xFFC247, 17: 0xB9875A]), Skin("Bubblegum", [1: 0xFF8FBC, 15: 0xFFFFFF])],
        "jeep": [Skin("Safari"), Skin("Sand", [12: 0xD9B57C, 15: 0x7A5636, 17: 0x9A7450]), Skin("Red", [12: 0xD9434A, 15: 0xFFFFFF]), Skin("Navy", [12: 0x3A5A94, 15: 0xF6D365]), Skin("Black", [12: 0x3E3D49, 15: 0xFF9B3D, 17: 0x8A8798])],
        "lamborghini": [Skin("Yellow"), Skin("Orange", [21: 0xFF7A1F]), Skin("Lime", [21: 0x8FDB2E]), Skin("Purple", [21: 0x7A45D6, 7: 0xFFCF4A]), Skin("White", [21: 0xF2F3F8, 7: 0x5A5D6B, 17: 0xD9434A])],
        "motorcycle": [Skin("Red"), Skin("Blue", [1: 0x2F7BE0, 15: 0xFFFFFF]), Skin("Green", [1: 0x58C322, 15: 0x23222A]), Skin("Black", [1: 0x37363F, 15: 0xE2B23C, 7: 0xE2B23C]), Skin("Pastel", [1: 0xF9B4CF, 15: 0xFFFFFF, 7: 0xCFE3FA])],
        "boat": [Skin("Classic"), Skin("Navy", [1: 0x2C4A8A, 5: 0xF0483E]), Skin("Teal", [1: 0x2FA59A, 5: 0xFFC247, 10: 0xC08A55]), Skin("Pirate", [1: 0x3A2C3C, 15: 0x8A5A3A, 10: 0x6B432C, 5: 0x23222A]), Skin("Sunset", [1: 0xFF8A4D, 15: 0xFFE3B8, 5: 0xE0588F])],
        "submarine": [Skin("Yellow"), Skin("Navy", [21: 0x3E5C99, 4: 0xF0483E]), Skin("Red", [21: 0xE24A4F, 4: 0xFFF1D0]), Skin("Mint", [21: 0x74D6B8, 4: 0xFF9BB8]), Skin("Steel", [21: 0x8F98AB, 4: 0xFF9B3D, 9: 0xD5DAE6])],
        "jet": [Skin("Display team"), Skin("Stealth", [7: 0x44444F, 1: 0x2A2A33, 20: 0x5C5D6A, 15: 0x6E6C7C]), Skin("Navy", [7: 0x3F63B5, 1: 0xFFD24D, 20: 0x2F4A8C]), Skin("Forest", [7: 0x7C9A5E, 1: 0x4C5E3A, 20: 0x5E7A46]), Skin("Pink", [7: 0xFFC2DA, 1: 0xE0588F, 20: 0xF58AB5])],
        "spaceship": [Skin("Retro"), Skin("Cosmic", [15: 0x5A46A8, 1: 0xFF7FC0, 22: 0x3B2F78]), Skin("Mars", [15: 0xE8794A, 1: 0x7A2E2A, 22: 0xA8482F]), Skin("Alien", [15: 0xA8E86A, 1: 0x5B3A9E, 22: 0x4C8A4A]), Skin("Lunar", [15: 0xDDE2EC, 1: 0x4A5168, 22: 0x8F98AB, 9: 0x5BB8F5])],
        "ufo": [Skin("Silver"), Skin("Green", [7: 0x8BE07A, 22: 0x3F8F55]), Skin("Pink", [7: 0xFFB3D4, 22: 0xE0588F]), Skin("Midnight", [7: 0x4A4680, 22: 0x2B2750]), Skin("Gold", [7: 0xFFCF5A, 22: 0xC9821F])],
        "helicopter": [Skin("Blue"), Skin("Rescue", [5: 0xE0393F, 1: 0xFFFFFF]), Skin("Army", [5: 0x6F8A55, 15: 0x4C5E3A, 1: 0x3A4830]), Skin("Yellow", [5: 0xFFC62E, 15: 0x37363F]), Skin("Black", [5: 0x3A3946, 15: 0xE2B23C, 1: 0xE2B23C])],
        "tank": [Skin("Army"), Skin("Desert", [12: 0xD2B384, 15: 0x7A5636, 17: 0x9A7450]), Skin("Arctic", [12: 0xE9EFF7, 15: 0x4DA3E8]), Skin("Navy", [12: 0x4A66A0, 15: 0xFFD24D]), Skin("Pink", [12: 0xFF9CC2, 15: 0xFFFFFF])],
        "steam-train": [Skin("Classic"), Skin("Green", [1: 0x2F8A57]), Skin("Blue", [1: 0x3C82E0]), Skin("Black", [1: 0x7A2E2A, 28: 0x33303D]), Skin("Candy", [1: 0xFF8FBC, 28: 0x74D6B8, 9: 0xFFF6E0])],
        "skateboard": [Skin("Pink"), Skin("Blue", [3: 0x3C9CF0, 4: 0xFFFFFF]), Skin("Green", [3: 0x79C943, 4: 0xFF7FB0]), Skin("Fire", [3: 0xF0483E, 4: 0xFFB347]), Skin("Wood", [3: 0xD9A066, 4: 0xE0454C, 19: 0x5A4438])],
        "magic-carpet": [Skin("Ruby"), Skin("Sapphire", [1: 0x2F5FC0, 27: 0x7FC4F5]), Skin("Emerald", [1: 0x2A8A5B, 27: 0x8FE0A8]), Skin("Amethyst", [1: 0x6B3FA8, 27: 0xFF9CC8]), Skin("Midnight", [1: 0x2B2A48, 27: 0x5B7FE0, 9: 0xE6ECF5])],
        "hot-air-balloon": [Skin("Circus"), Skin("Ocean", [1: 0x3C82E0, 21: 0xBFE9FF]), Skin("Sunset", [1: 0xE0588F, 21: 0xFFB347]), Skin("Forest", [1: 0x3FA35B, 21: 0xEAF6C8]), Skin("Grape", [1: 0x7A45D6, 21: 0xF9C6DA])],
    ]

    /// Up to four replacements, each with the number it replaces last.
    var uniforms: [SIMD4<Float>] {
        colors.sorted { $0.key < $1.key }.prefix(4).map { k, h in [Float(h >> 16 & 255) / 255, Float(h >> 8 & 255) / 255, Float(h & 255) / 255, Float(k)] }
    }
}
