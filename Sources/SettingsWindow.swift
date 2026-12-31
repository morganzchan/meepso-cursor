import AppKit
import ServiceManagement
import SwiftUI

final class SettingsWindow: NSObject, NSWindowDelegate {
    private let settings: Settings, reload: () -> Void
    private(set) var window: NSWindow?
    init(_ s: Settings, reload: @escaping () -> Void) { settings = s; self.reload = reload }

    func open() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 980, height: 720), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            w.title = "Meepso Cursor"; w.titlebarAppearsTransparent = true; w.isReleasedWhenClosed = false; w.delegate = self
            w.contentView = NSHostingView(rootView: SettingsView(settings: settings, reload: reload))
            w.contentMinSize = NSSize(width: 780, height: 520); w.center()
            window = w
        }
        // A normal app with a Dock icon while the window is open, just a menu bar item otherwise
        NSApp.setActivationPolicy(.regular); NSApp.activate(ignoringOtherApps: true); window?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ n: Notification) { window?.contentView = nil; window = nil; NSApp.setActivationPolicy(.accessory) }
}

/// The pages of the window.
private enum Page: String, CaseIterable { case character = "Meepso", dot = "Dot", wearables = "Wearables", props = "Props", vehicles = "Vehicles", idle = "Idle", trails = "Trails", more = "More" }

private struct SettingsView: View {
    @ObservedObject var settings: Settings
    let reload: () -> Void
    @State private var extras = Library.accessories()
    @State private var art = 0
    @State private var atLogin = SMAppService.mainApp.status == .enabled
    @State private var problem: String?
    @State private var page = Page.character
    @State private var find = ""
    @State private var trail = "Footprints"
    private func fits(_ t: String) -> Bool { find.isEmpty || t.localizedCaseInsensitiveContains(find.trimmingCharacters(in: .whitespaces)) }
    private var long: Bool { [.dot, .wearables, .props, .vehicles, .idle, .trails].contains(page) }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 14) {
                Preview(settings: settings, art: art).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                HStack(spacing: 12) {
                Toggle(isOn: Binding(get: { !settings.paused }, set: { settings.paused = !$0 })) {
                    Text(settings.paused ? "Paused, normal pointer" : "Meepso Cursor is on").frame(maxWidth: .infinity, alignment: .leading)   // so the switch stays put
                }
                .toggleStyle(.switch)
                Button { settings.sound.toggle() } label: {
                    Image(systemName: settings.sound ? "speaker.wave.2.fill" : "speaker.slash.fill").foregroundStyle(settings.sound ? Color.primary : .secondary).frame(width: 22, height: 16)
                }
                .help(settings.sound ? "Mute sounds" : "Turn sounds on").accessibilityLabel(settings.sound ? "Mute sounds" : "Turn sounds on")
                }
                .padding(.horizontal, 6)
            }
            .padding(EdgeInsets(top: 44, leading: 20, bottom: 20, trailing: 4)).frame(width: 330)

            VStack(spacing: 0) {
                Picker("Section", selection: $page) { ForEach(Page.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented).labelsHidden().padding(EdgeInsets(top: 44, leading: 24, bottom: 12, trailing: 28))
                    .onChange(of: page) { _ in find = "" }
                if long {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                        TextField("Search \(page == .idle ? "idle activities" : page == .dot ? "shapes and icons" : page.rawValue.lowercased())", text: $find).textFieldStyle(.plain)
                        if !find.isEmpty { Button { find = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.secondary) }.buttonStyle(.plain).accessibilityLabel("Clear search") }
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6).background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(0.06)))
                    .padding(EdgeInsets(top: 0, leading: 24, bottom: 10, trailing: 28))
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) { content }
                        .padding(EdgeInsets(top: 8, leading: 24, bottom: 28, trailing: 28)).frame(maxWidth: .infinity, alignment: .leading)
                }
                .id(page).clipped()
                if page == .props || page == .vehicles { skins(page == .props ? .props : .vehicles).padding(EdgeInsets(top: 12, leading: 24, bottom: 20, trailing: 28)) }
            }
        }
        .ignoresSafeArea()
        .frame(minWidth: 860, minHeight: 520)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            extras = Library.accessories(); atLogin = SMAppService.mainApp.status == .enabled
        }
    }

    @ViewBuilder private var content: some View {
        switch page {
        case .character:
            group("Size") { slider("Size", $settings.size, 0.5...2.5, "\(Int((settings.size * 100).rounded()))%", reset: 1) }
            slider("Distance from the dot", $settings.distance, 0...400, settings.distance < 1 ? "Close" : "\(Int(settings.distance.rounded())) pt", reset: 0)
                .help("From further away, she pounces when you click")
            group("Showing", note: "With her hidden you still have the dot.") { Toggle("Show Meepso", isOn: $settings.show) }
            group("What she does") {
                VStack(alignment: .leading, spacing: 8) { ForEach(Self.habits, id: \.0) { h in
                    HStack(alignment: .firstTextBaseline, spacing: 12) { Text(h.0).fontWeight(.semibold).frame(width: 130, alignment: .leading); Text(h.1).foregroundColor(.secondary) }.accessibilityElement(children: .combine)
                } }
            }
        case .dot:
            group("Color", note: settings.look.isIcon ? "Icons keep their own colors. This one is for the bar over text and the arrows at window edges." : nil) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 30, maximum: 30), spacing: 10)], alignment: .leading, spacing: 10) {
                    ForEach(DotLook.colors, id: \.hex) { c in Swatch(name: c.name, hex: c.hex, on: settings.tint == c.hex) { settings.tint = c.hex } }
                }
                ColorPicker("Any other color", selection: Binding(get: { DotLook.color(settings.tint) }, set: { settings.tint = Self.hex($0) }), supportsOpacity: false)
            }
            if DotLook.shapes.contains(where: { fits($0.title) }) { group("Shape") { looks(DotLook.shapes.filter { fits($0.title) }) } }
            if DotLook.icons.contains(where: { fits($0.title) }) { group("Icon") { looks(DotLook.icons.filter { fits($0.title) }) } }
            group("Size") {
                slider("Size", $settings.dot, 7...26, "\(Int(settings.dot.rounded())) pt", reset: 12)
                Toggle("Change shape over text, links and window edges", isOn: $settings.react)
            }
        case .wearables: shelf(.wearables, "Mix as many as you like, one in each place: head, eyes, neck, back and feet.")
        case .props: shelf(.props, "One at a time. Each has its own thing to do when you stop moving.")
        case .vehicles: shelf(.vehicles, "She drives after the dot, and shows off when you stop moving.")
        case .idle:
            group("Get out of the way", note: settings.perch == .off ? "Click a corner or an edge of the little screen, or let her roam. She goes when you leave the mouse alone, to type for example." : settings.perch == .edges ? "She roams in the shaded area, which also shows on your screen while you change it. Make it wider for more room to wander. She comes back when you move the mouse." : settings.perch.roams ? "She walks and runs about, stops for idle activities, and naps where she is at nap time. She comes back when you move the mouse." : "She does her idle activities and sleeps there. She comes back when you move the mouse.") {
                HStack(alignment: .center, spacing: 24) {
                    PerchPicker(perch: $settings.perch, edge: edgeShare)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack { Text(settings.perch == .off ? "Stays by the dot" : settings.perch.title).fontWeight(.medium); Spacer(); Button("Stay by the Dot") { settings.perch = .off }.disabled(settings.perch == .off) }
                        HStack(spacing: 8) { ForEach([Perch.roam, .edges], id: \.self) { p in Toggle(p.title, isOn: Binding(get: { settings.perch == p }, set: { settings.perch = $0 ? p : .off })).toggleStyle(.button) } }
                        HStack(spacing: 12) {
                            Text("Go after")
                            Slider(value: Binding(get: { Double(Settings.waitStop(settings.perchAfter)) }, set: { settings.perchAfter = Settings.waits[Int($0.rounded())] }), in: 0...Double(Settings.waits.count - 1), step: 1) { Text("Go after") }.labelsHidden()
                            Text(Settings.nap(settings.perchAfter)).monospacedDigit().foregroundColor(.secondary).frame(width: 56, alignment: .trailing)
                        }.disabled(settings.perch == .off)
                        if settings.perch == .edges { HStack(spacing: 12) {
                            Text("Edge width")
                            Slider(value: $settings.edge, in: 0.05...0.5) { Text("Edge width") }.labelsHidden()
                            Text(edgeShare >= 0.495 ? "All" : "\(Int((edgeShare * 100).rounded()))%").monospacedDigit().foregroundColor(.secondary).frame(width: 56, alignment: .trailing)
                        } }
                    }
                }
            }
            group("Napping", note: settings.nap <= Scene.boredAfter(true) ? "At \(Int(settings.nap)) seconds she goes straight to sleep, without doing anything first." : nil) {
                HStack(spacing: 12) {
                    Text("Fall asleep after")
                    Slider(value: Binding(get: { Double(Settings.napStop(settings.nap)) }, set: { settings.nap = Settings.naps[Int($0.rounded())] }), in: 0...Double(Settings.naps.count - 1), step: 1) { Text("Fall asleep after") }.labelsHidden()
                    Text(Settings.nap(settings.nap)).monospacedDigit().foregroundColor(.secondary).frame(width: 56, alignment: .trailing)
                }
            }
            group("When you're still", note: "She wags, sits down after 5 seconds, and after 10 goes through these in a random order until nap time, and stops as soon as you move.") {
                HStack {
                    Text("\(Pastime.everyday.filter { settings.pastimes.contains($0.rawValue) }.count) of \(Pastime.everyday.count) on").foregroundColor(.secondary)
                    Spacer()
                    Button("Turn All On") { settings.pastimes = Pastime.everyday.map(\.rawValue) }
                    Button("Turn All Off") { settings.pastimes = [] }
                }
                grid(92) { ForEach(Pastime.listed.filter { fits($0.title) }, id: \.self) { p in
                    Card(title: p.title, on: settings.pastimes.contains(p.rawValue), height: 52) { Thumbs.pastime(p).resizable().interpolation(.high).scaledToFit() } tap: { settings.toggle(p) }
                } }
            }
        case .trails:
            Picker("Kind", selection: $trail) { ForEach(["Footprints", "Contrail"], id: \.self) { Text($0) } }.pickerStyle(.segmented).labelsHidden().frame(width: 240)
            if trail == "Footprints" { group("Footprints", note: "Vehicles leave their own tracks unless this is off.") {
                grid(92) { ForEach(Footprints.listed.filter { fits($0.title) }, id: \.self) { f in
                    Card(title: f.title, on: settings.footprints == f, height: 44) { stamp(f.stamp) } tap: { settings.footprints = f }
                } }
            } } else { group("Contrail", note: "Appears when she goes flat out. Flick the pointer to see it.") {
                grid(92) { ForEach(Contrail.listed.filter { fits($0.title) }, id: \.self) { c in
                    Card(title: c.title, on: settings.contrail == c, height: 44) { stamp(c.stamp) } tap: { settings.contrail = c }
                } }
            } }
        case .more:
            group("Startup") {
                Toggle("Open at login", isOn: Binding(get: { atLogin }, set: login))
                if let problem { Text(problem).font(.callout).foregroundColor(.red) }
            }
            group("Your own art", note: "Add a folder with an image to wear your own pictures. They show up under Wearables.") {
                HStack {
                    Button("Open Art Folder") { NSWorkspace.shared.open(Library.userFolder) }
                    Button("Reload Art") { refresh(); reload() }
                }
            }
        }
    }
    private static let habits = [("Move slowly", "She walks after the dot"), ("Move fast", "She gallops"), ("Click", "She bows down and boops the dot"), ("Drag", "She takes the dot in her mouth and tugs"), ("Right-click", "Woof!"), ("Shake the pointer", "She gets dizzy"), ("Stop", "She wags, sits down, then plays or naps on her back")]

    /// Skins for whatever is on.
    private func skins(_ s: Gear.Shelf) -> some View {
        ForEach(extras.filter { $0.shelf == s && settings.accessories.contains($0.id) && Skin.all[$0.id] != nil }) { a in
            group("\(a.title) skin") {
                HStack(spacing: 8) { ForEach(Array(Skin.all[a.id]!.enumerated()), id: \.offset) { n, skin in
                    Card(title: skin.name, on: (settings.skins[a.id] ?? 0) == n, height: 58) { Thumb(key: "\(art)a\(a.id)\(n)") { Thumbs.accessory(a, n) } } tap: { settings.skins[a.id] = n }
                } }
            }
        }
    }
    /// One category of accessories.
    private func shelf(_ s: Gear.Shelf, _ note: String) -> some View {
        let here = extras.filter { $0.shelf == s }, none = !here.contains { settings.accessories.contains($0.id) }
        return VStack(alignment: .leading, spacing: 24) {
          group(s.rawValue, note: note) {
            grid(104) {
                if find.isEmpty { Card(title: "None", on: none, height: 84) { Image(systemName: "nosign").font(.title).foregroundColor(.secondary) } tap: { settings.accessories.removeAll { id in here.contains { $0.id == id } } } }
                ForEach(here.filter { fits($0.title) }) { a in
                    Card(title: a.title, on: settings.accessories.contains(a.id), height: 84) { Thumb(key: "\(art)a\(a.id)\(settings.skins[a.id] ?? 0)") { Thumbs.accessory(a, settings.skins[a.id] ?? 0) } } tap: { settings.toggle(a.id) }
                }
            }
        }
          if s == .wearables { skins(s) }   // several can be on; the others have theirs pinned below the list
        }
    }

    private func refresh() { Thumbs.clear(); extras = Library.accessories(); art += 1 }
    private func login(_ on: Bool) {
        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister(); problem = nil }
        catch { problem = "Couldn't change this: \(error.localizedDescription) Moving the app to Applications usually fixes it." }
        atLogin = SMAppService.mainApp.status == .enabled
    }
    private func group<C: View>(_ title: String, note: String? = nil, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(.title3, design: .rounded).weight(.bold)).accessibilityAddTraits(.isHeader)
            content()
            if let note { Text(note).font(.callout).foregroundColor(.secondary) }
        }
    }
    private func grid<C: View>(_ width: CGFloat, @ViewBuilder _ content: () -> C) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: width, maximum: width * 1.5), spacing: 10)], alignment: .leading, spacing: 10, content: content)
    }
    /// How wide the edges really are on this screen: never narrower than the character needs.
    private var edgeShare: Double {
        let a = (NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1400, height: 800), short = min(a.width, a.height)
        guard let pack = settings.loadPack() else { return settings.edge }
        return min(0.5, max(settings.edge, 2.3 * pack.tall * settings.size / 1.53 / short))
    }
    private func slider(_ title: String, _ v: Binding<Double>, _ range: ClosedRange<Double>, _ text: String, reset: Double) -> some View {
        HStack(spacing: 12) {
            Text(title)
            Slider(value: v, in: range) { Text(title) }.labelsHidden()
            Text(text).monospacedDigit().foregroundColor(.secondary).frame(width: 48, alignment: .trailing)
            Button("Reset") { v.wrappedValue = reset }.disabled(v.wrappedValue == reset)
        }
    }
    private func looks(_ all: [DotLook]) -> some View {
        grid(80) { ForEach(all, id: \.self) { l in
            Card(title: l.title, on: settings.look == l, height: 40) { Image(decorative: l.picture(settings.tint), scale: 2).resizable().interpolation(.high).scaledToFit() } tap: { settings.look = l }
        } }
    }
    private static func hex(_ c: CGColor) -> Int {
        guard let v = c.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)?.components, v.count >= 3 else { return 0xFFFFFF }
        return v.prefix(3).reduce(0) { $0 << 8 | Int((min(max($1, 0), 1) * 255).rounded()) }
    }
    @ViewBuilder private func stamp(_ s: Stamp?) -> some View {
        if let s { Image(decorative: Stamps.image(s), scale: 2).resizable().scaledToFit().frame(width: 28, height: 28) } else { Image(systemName: "nosign").font(.title2).foregroundColor(.secondary) }
    }
}

private struct Swatch: View {
    let name: String, hex: Int, on: Bool, tap: () -> Void
    var body: some View {
        Button(action: tap) {
            Circle().fill(Color(cgColor: DotLook.color(hex))).overlay(Circle().strokeBorder(Color.primary.opacity(0.25), lineWidth: 1)).padding(4)
                .overlay(Circle().strokeBorder(on ? Color.accentColor : .clear, lineWidth: 2.5)).frame(width: 30, height: 30).contentShape(Circle())
        }
        .buttonStyle(.plain).help(name).accessibilityLabel(name).accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct Card<Art: View>: View {
    let title: String, on: Bool, height: CGFloat
    @ViewBuilder let art: () -> Art
    let tap: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: tap) {
            VStack(spacing: 6) {
                art().frame(maxWidth: .infinity).frame(height: height)
                Text(title).font(.callout).lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(8).contentShape(RoundedRectangle(cornerRadius: 12)).contentShape(.focusEffect, RoundedRectangle(cornerRadius: 12, style: .continuous))
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(on ? Color.accentColor.opacity(0.16) : Color.primary.opacity(hover ? 0.09 : 0.05)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(on ? Color.accentColor : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain).onHover { hover = $0 }.accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct Thumb: View {
    let key: String, make: () -> CGImage?
    var body: some View {
        if let i = Thumbs.cached(key, make) { Image(decorative: i, scale: 2).resizable().interpolation(.high).scaledToFit() } else { Image(systemName: "photo").foregroundColor(.secondary) }
    }
}

/// Small pictures for the cards. Built-in accessories are shown on Meepso.
private enum Thumbs {
    private static var cache: [String: CGImage] = [:]
    static func clear() { cache = [:] }
    static func cached(_ k: String, _ make: () -> CGImage?) -> CGImage? { if let i = cache[k] { return i }; let i = make(); cache[k] = i; return i }

    private static func meepso(_ worn: Set<String>, _ skin: Int = 0, heading: Float, crop: CGRect?) -> CGImage? {
        let r = GooseRig(.animal, Animal.all[0]), px = 640; r.worn = worn; r.skins = Dictionary(uniqueKeysWithValues: worn.map { ($0, skin) })
        for _ in 0..<90 { r.step(1 / 60, action: .idle, time: 0, progress: 0, heading: heading, speed: 0, dot: [1, 0]) }
        guard let s = GoosePainter.shared?.draw(r, pixels: px, on: GooseCanvas()), let i = GoosePainter.image(s) else { return nil }
        guard let crop = crop ?? fit(i) else { return i }
        return i.cropping(to: CGRect(x: crop.minX * 640, y: crop.minY * 640, width: crop.width * 640, height: crop.height * 640))
    }
    /// The square, as fractions, that everything solid in a picture fits in. Shadows don't count.
    private static func fit(_ i: CGImage, _ solid: Double = 0.8) -> CGRect? {
        let n = 80; var px = [UInt8](repeating: 0, count: n * n * 4)
        guard let c = CGContext(data: &px, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        c.draw(i, in: CGRect(x: 0, y: 0, width: n, height: n)); let on = (0..<n * n).filter { Double(px[$0 * 4 + 3]) > solid * 255 }
        guard let x0 = on.map({ $0 % n }).min(), let x1 = on.map({ $0 % n }).max(), let y0 = on.first.map({ $0 / n }), let y1 = on.last.map({ $0 / n }) else { return nil }
        let s = min(Double(n), Double(max(x1 - x0, y1 - y0) + 5)), m = Double(n) - s
        return CGRect(x: min(m, max(0, Double(x0 + x1 + 1) / 2 - s / 2)) / Double(n), y: min(m, max(0, Double(y0 + y1 + 1) / 2 - s / 2)) / Double(n), width: s / Double(n), height: s / Double(n))
    }
    static func pastime(_ p: Pastime) -> Image {
        if case .stage = p.art { let i = p.art.image; return Image(decorative: cached("p\(p.rawValue)") { fit(i, 0.35).flatMap { r in i.cropping(to: CGRect(x: r.minX * CGFloat(i.width), y: r.minY * CGFloat(i.height), width: r.width * CGFloat(i.width), height: r.height * CGFloat(i.height))) } } ?? i, scale: 2) }
        return Image(decorative: p == .butterfly ? cached("butterfly", moth)! : p.art.image, scale: 2)
    }
    private static func moth() -> CGImage? {
        let c = CGContext(data: nil, width: 256, height: 256, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!, w = PropArt.wing.image
        c.draw(w, in: CGRect(x: 126, y: 60, width: 118, height: 136)); c.saveGState(); c.translateBy(x: 256, y: 0); c.scaleBy(x: -1, y: 1); c.draw(w, in: CGRect(x: 126, y: 60, width: 118, height: 136)); c.restoreGState()
        c.draw(PropArt.bug.image, in: CGRect(x: 78, y: 66, width: 100, height: 120)); return c.makeImage()
    }
    static func accessory(_ e: Library.Entry, _ skin: Int) -> CGImage? {
        guard let g = Gear.find(e.id) else { return Library.accessory(e.id)?.image }
        var heading: Float = 0.75
        switch g.place {
        case .vehicle: heading = 0.55
        case .hand: heading = g.id == "knife" ? 0.35 : ["guitar", "banjo"].contains(g.id) ? 1.1 : 0.3
        case .back: heading = g.id == "backpack" ? -0.5 : -0.75
        case .eyes: heading = 1.25
        default: break
        }
        return meepso([e.id], skin, heading: heading, crop: nil)
    }
}

// MARK: live preview

/// The real character, chasing a dot that wanders by itself.
private struct Preview: NSViewRepresentable {
    @ObservedObject var settings: Settings
    let art: Int
    func makeNSView(context: Context) -> PreviewView { PreviewView(settings) }
    func updateNSView(_ v: PreviewView, context: Context) { v.update(art) }
}

/// A little screen with a place to click in each corner and along each edge.
private struct PerchPicker: View {
    @Binding var perch: Perch
    let edge: Double      // how wide the shaded edges are, as a share of the shorter side
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.06))
            RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.18), lineWidth: 1.5)
            if perch == .edges {
                let b = 106 * edge
                Path(Overlay.ring(CGRect(x: 0, y: 0, width: 170, height: 106), edge < 0.495 ? CGRect(x: b, y: b, width: 170 - 2 * b, height: 106 - 2 * b) : nil)).fill(Color.accentColor.opacity(0.35), style: FillStyle(eoFill: true))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous)).allowsHitTesting(false).accessibilityHidden(true)
            }
            ForEach(Perch.spots, id: \.self) { p in
                Button { perch = perch == p ? .off : p } label: {
                    ZStack { Circle().fill(perch == p ? Color.accentColor : Color.primary.opacity(0.16)).frame(width: 16, height: 16); if perch == p { Image(systemName: "pawprint.fill").font(.system(size: 8)).foregroundColor(.white) } }
                        .frame(width: 44, height: 30).contentShape(Rectangle())
                }
                .buttonStyle(.plain).help(p.title).accessibilityLabel(p.title).accessibilityAddTraits(perch == p ? .isSelected : [])
                .position(x: 24 + 122 * p.at.x, y: 19 + 68 * (1 - p.at.y))
            }
        }
        .frame(width: 170, height: 106)
    }
}

private final class PreviewView: NSView {
    private let settings: Settings, renderer = Renderer(scale: 2), sky = CAGradientLayer()
    private var scene: Scene?, shown = "", timer: Timer?, last = 0.0, clock = 0.0, trail = Contrail.off, stage = -1, fun: [String] = [], worn: [String] = []
    private var dot = CGPoint.zero, from = CGPoint.zero

    init(_ s: Settings) {
        settings = s
        super.init(frame: .zero)
        let l = CALayer(); l.masksToBounds = true; layer = l; wantsLayer = true
        sky.colors = [CGColor(srgbRed: 0.60, green: 0.80, blue: 0.62, alpha: 1), CGColor(srgbRed: 0.47, green: 0.71, blue: 0.56, alpha: 1)]
        l.addSublayer(sky); l.addSublayer(renderer.root)
        trail = s.contrail; fun = s.pastimes; worn = s.accessories
        setAccessibilityElement(true); setAccessibilityRole(.image); setAccessibilityLabel("Live preview of Meepso")
    }
    required init?(coder: NSCoder) { nil }
    override func layout() { super.layout(); CATransaction.begin(); CATransaction.setDisableActions(true); sky.frame = bounds; CATransaction.commit() }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow(); timer?.invalidate(); timer = nil
        guard window != nil else { return }
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common); timer = t
    }
    func update(_ art: Int) {
        let key = "\(art)"
        if key != shown, let p = settings.loadPack() { shown = key; scene = Scene(pack: p); clock = 0; stage = -1 }
        guard let scene else { return }
        settings.dress(scene); scene.showCharacter = true; scene.sleepAfter = settings.perch == .off ? 1.6 : settings.perch.roams ? 60 : 3.2; scene.perchAfter = 1.2; scene.distance = min(settings.distance * 0.3, 110)
        scene.pastimes = []
        // Show a newly chosen pastime, or what a new accessory brings with it, straight away
        let new = settings.pastimes.first { !fun.contains($0) }.flatMap(Pastime.init) ?? settings.accessories.first { !worn.contains($0) }.flatMap { a in Pastime.allCases.first { $0.gear.contains(a) } }
        if settings.accessories != worn || settings.pastimes != fun { scene.endPlay() }
        fun = settings.pastimes; worn = settings.accessories
        if let new, bounds.width > 10 { scene.begin(new, bounds) }
        // Show a newly chosen contrail straight away
        if settings.contrail != trail { trail = settings.contrail; if trail != .off { clock = Self.path[0..<3].reduce(0) { $0 + $1.2 } } }
    }

    /// Where the dot goes, as fractions of the view, how long that takes, and whether it clicks on arrival
    private static let path: [(Double, Double, Double, Bool)] = [(0.72, 0.30, 1.5, false), (0.74, 0.70, 1.4, false), (0.20, 0.72, 0.9, false), (0.88, 0.40, 0.30, false), (0.88, 0.40, 0.9, false),
        (0.18, 0.30, 0.32, false), (0.18, 0.30, 1.0, false), (0.45, 0.26, 1.0, false), (0.45, 0.26, 0.8, false), (0.45, 0.26, 1.0, true), (0.45, 0.26, 4.2, false)]

    private func tick() {
        guard let scene, let w = window, w.occlusionState.contains(.visible) || CommandLine.arguments.contains("--check-window"), bounds.width > 10 else { last = 0; return }
        let now = CACurrentMediaTime(), dt = last == 0 ? 1 / 60 : min(now - last, 0.1); last = now
        if scene.isPlaying {   // hold the dot still until it has finished
            scene.step(dt, SceneInput(pointer: dot, screen: bounds)); Speaker.shared.play(scene.noises); scene.paintLive(scale: w.backingScaleFactor); renderer.draw(scene, origin: .zero); return
        }
        clock += dt
        var t = clock, n = 0
        while t > Self.path[n].2 { t -= Self.path[n].2; n += 1; if n == Self.path.count { n = 0; clock = t } }
        let step = Self.path[n], arrived = n != stage
        if arrived { from = stage < 0 ? CGPoint(x: bounds.width * 0.3, y: bounds.height * 0.3) : dot; stage = n }
        let k = t / step.2, e = k * k * (3 - 2 * k)
        dot = CGPoint(x: from.x + (bounds.width * step.0 - from.x) * e, y: from.y + (bounds.height * step.1 - from.y) * e)
        scene.step(dt, SceneInput(pointer: dot, screen: bounds, leftClicked: arrived && step.3))
        scene.paintLive(scale: w.backingScaleFactor)
        renderer.draw(scene, origin: .zero)
    }
}
