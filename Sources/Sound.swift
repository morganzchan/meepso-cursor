import AVFoundation

/// Something that can be heard. Each is worked out in code the first time it is needed, in a few slightly different takes.
enum Sound: String, CaseIterable { case pistol, rifle, shell, longShell, tin, clank, pop, launch, boom, piano, drum
    var takes: Int { [.launch: 1, .boom: 2, .pop: 3, .piano: 14, .drum: 2][self] ?? 4 }
    static let rate = 44100.0
    /// The props that need them.
    static let guns: Set<String> = ["handgun", "assault-rifle", "rocket-launcher"]

    /// The sound as numbers from -1 to 1.
    func samples(_ take: Int) -> [Float] {
        var seed = UInt64(take + 1) &* 0x9E3779B97F4A7C15 &+ UInt64(Sound.allCases.firstIndex(of: self)! + 1) &* 0xBF58476D1CE4E5B9
        func random() -> Double { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return Double(seed % 2_000_003) / 1_000_001 - 1 }   // the same every time
        let tune = 1 + 0.05 * (Double(take) - Double(takes - 1) / 2)
        func make(_ seconds: Double, _ f: (Double) -> Double) -> [Double] { (0..<Int(seconds * Sound.rate)).map { f(Double($0) / Sound.rate) } }
        /// Noise with the highs above `cut` taken off, dying away over `fade` seconds.
        func hiss(_ seconds: Double, cut: Double, fade: Double, swell: Double = 0) -> [Double] {
            let k = 1 - exp(-2 * .pi * cut / Sound.rate); var a = 0.0, b = 0.0
            return make(seconds) { t in a += (random() - a) * k; b += (a - b) * k; return b * exp(-t / fade) * (swell > 0 ? min(1, t / swell) : 1) / sqrt(k) }
        }
        /// A thud that drops in pitch.
        func thump(_ seconds: Double, _ from: Double, _ to: Double, fade: Double) -> [Double] { var p = 0.0; return make(seconds) { t in p += 2 * .pi * (to + (from - to) * exp(-t / (fade * 0.5))) / Sound.rate; return sin(p) * exp(-t / fade) } }
        /// Struck metal: tones that don't belong together, the high ones dying first.
        func ring(_ seconds: Double, _ tones: [Double], fade: Double) -> [Double] {
            var parts: [(speed: Double, fade: Double, size: Double, start: Double)] = []
            for (n, f) in tones.enumerated() {
                let pitch: Double = f * tune * (1 + 0.012 * random()), last: Double = fade * pow(tones[0] / f, 0.6)
                parts.append((2 * .pi * pitch, last, 1 / Double(n + 2), random() * .pi))
            }
            return make(seconds) { t in
                var v = 0.0; for p in parts { v += sin(p.speed * t + p.start) * exp(-t / p.fade) * p.size }
                return v * min(1, t / 0.0004)
            }
        }
        func mix(_ parts: ([Double], Double)...) -> [Double] {
            var out = [Double](repeating: 0, count: parts.map(\.0.count).max()!); for (p, g) in parts { for i in p.indices { out[i] += p[i] * g } }; return out
        }
        let raw: [Double], drive: Double
        switch self {
        case .pistol: raw = mix((hiss(0.45, cut: 11000, fade: 0.006), 2.6), (hiss(0.45, cut: 2600 * tune, fade: 0.035), 1.5), (thump(0.45, 190 * tune, 62, fade: 0.06), 1.1), (hiss(0.45, cut: 900, fade: 0.12), 0.35)); drive = 1.8
        case .rifle: raw = mix((hiss(0.4, cut: 13000, fade: 0.005), 3.2), (hiss(0.4, cut: 3600 * tune, fade: 0.024), 1.9), (thump(0.4, 150 * tune, 55, fade: 0.045), 1.0), (hiss(0.4, cut: 1200, fade: 0.10), 0.35)); drive = 2.2
        case .shell: raw = mix((ring(0.28, [4300, 6150, 8900, 11600], fade: 0.075), 1), (hiss(0.02, cut: 12000, fade: 0.0015), 0.25)); drive = 0.8
        case .longShell: raw = mix((ring(0.32, [3100, 4720, 7050, 9800], fade: 0.09), 1), (hiss(0.02, cut: 12000, fade: 0.0015), 0.25)); drive = 0.8
        case .tin: raw = mix((ring(0.4, [820, 1490, 2310, 3520, 5200], fade: 0.10), 1), (hiss(0.1, cut: 8000, fade: 0.006), 1.0)); drive = 1.2
        case .clank: raw = mix((ring(0.25, [560, 1070, 1730, 2900], fade: 0.05), 1), (hiss(0.06, cut: 3500, fade: 0.008), 0.6)); drive = 1
        case .pop: raw = mix((hiss(0.14, cut: 9000 * tune, fade: 0.009), 2), (thump(0.14, 420 * tune, 180, fade: 0.02), 0.8)); drive = 1.5
        case .piano:       // take by take, a little tune
            let note = [0, 0, 7, 7, 9, 9, 7, 5, 5, 4, 4, 2, 2, 0][take % 14], f = 392 * pow(2, Double(note) / 12) / tune
            raw = mix((ring(0.7, [f, f * 2.001, f * 3.003, f * 4.01], fade: 0.24), 1), (hiss(0.02, cut: 5000, fade: 0.003), 0.15)); drive = 0.7
        case .drum: raw = take == 0 ? mix((thump(0.26, 170, 58, fade: 0.09), 1.4), (hiss(0.03, cut: 4000, fade: 0.004), 0.4)) : mix((hiss(0.2, cut: 7000, fade: 0.045), 1.3), (thump(0.2, 240, 170, fade: 0.04), 0.6)); drive = 1.2
        case .launch: raw = mix((hiss(0.9, cut: 2400, fade: 0.24, swell: 0.05), 1.6), (thump(0.9, 140, 50, fade: 0.10), 1.0)); drive = 1.4
        case .boom: raw = mix((hiss(1.4, cut: 5000, fade: 0.02), 1.8), (hiss(1.4, cut: 420 * tune, fade: 0.30), 2.0), (thump(1.4, 110 * tune, 34, fade: 0.26), 1.5)); drive = 1.7
        }
        // Squashed a little, as loud things are, then evened out and faded so that it never ends in a click
        let shaped = raw.map { tanh($0 * drive) }, peak = max(0.001, shaped.map(abs).max()!), tail = Int(0.02 * Sound.rate)
        return shaped.enumerated().map { i, v in Float(v / peak * 0.9 * min(1, Double(shaped.count - i) / Double(tail))) }
    }
    func wav(_ take: Int) -> Data {
        let s = samples(take); var d = Data()
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        d.append(contentsOf: Array("RIFF".utf8)); put(UInt32(36 + s.count * 2)); d.append(contentsOf: Array("WAVEfmt ".utf8)); put(UInt32(16)); put(UInt16(1)); put(UInt16(1))
        put(UInt32(Sound.rate)); put(UInt32(Sound.rate) * 2); put(UInt16(2)); put(UInt16(16)); d.append(contentsOf: Array("data".utf8)); put(UInt32(s.count * 2))
        for v in s { put(Int16(max(-1, min(1, v)) * 32767)) }
        return d
    }
}

/// One thing heard at one moment. `volume` runs 0 to 1.
struct Noise { let sound: Sound; var volume = 1.0 }

/// Plays them. All the work is off the main thread, so the pointer never waits for it.
final class Speaker {
    static let shared = Speaker()
    /// Kept low: it lives on your desktop while you do other things.
    private let loudness: Double
    init(loudness: Double = 0.32) { self.loudness = loudness }
    private let queue = DispatchQueue(label: "goose.sound", qos: .userInteractive)
    private var players: [Sound: [AVAudioPlayer]] = [:], turn: [Sound: Int] = [:]
    /// Silences anything still ringing as well.
    var muted = false { didSet { if muted, !oldValue { queue.async { self.players.values.joined().forEach { $0.stop() } } } } }

    /// How many are ringing right now.
    var ringing: Int { queue.sync { players.values.joined().filter(\.isPlaying).count } }

    /// Gets a gun's sounds ready ahead of the first shot.
    func warm() { guard !muted else { return }; queue.async { for s in Sound.allCases { _ = self.ready(s) } } }
    func play(_ all: [Noise]) {
        guard !muted, !all.isEmpty else { return }
        queue.async { for n in all.prefix(6) {
            let set = self.ready(n.sound); guard !set.isEmpty else { continue }
            let k = self.turn[n.sound, default: 0]; self.turn[n.sound] = k + 1; let p = set[k % set.count]
            p.stop(); p.currentTime = 0; p.volume = Float(min(1, n.volume) * self.loudness); p.play()
        } }
    }
    private func ready(_ s: Sound) -> [AVAudioPlayer] {
        if let p = players[s] { return p }
        let p = (0..<s.takes * 2).compactMap { try? AVAudioPlayer(data: s.wav($0 % s.takes)) }; players[s] = p; return p
    }
}
