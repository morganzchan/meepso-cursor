import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var item: NSStatusItem!, engine: Engine!
    private let settings = Settings()
    private lazy var window = SettingsWindow(settings, reload: { [unowned self] in reload() })

    func applicationDidFinishLaunching(_ n: Notification) {
        Library.createUserFolders()
        guard let pack = settings.loadPack() else {
            let a = NSAlert(); a.messageText = "Meepso Cursor can't draw Meepso"; a.informativeText = "It needs a Mac with Metal graphics. If yours has it, please reinstall the app."; a.runModal()
            NSApp.terminate(nil); return
        }
        engine = Engine(scene: Scene(pack: pack))
        settings.changed = { [unowned self] in apply() }
        apply()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.title = "🐶"
        item.button?.setAccessibilityLabel("Meepso Cursor")
        let m = NSMenu(); m.delegate = self; item.menu = m
        NSApp.mainMenu = mainMenu()
        // Opening the app shows the window, except when it starts by itself at login
        let e = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = e?.eventID == AEEventID(kAEOpenApplication) && e?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        if !atLogin { window.open() }
        settleWithMeepCursor()
    }
    /// Meep Cursor, the version with every character, also draws a dot. With both running there would be two of everything.
    private func settleWithMeepCursor() {
        guard let other = NSRunningApplication.runningApplications(withBundleIdentifier: "app.goosecursor.GooseCursor").first else { return }
        let a = NSAlert(); a.messageText = "Meep Cursor is running too"; a.informativeText = "Both would draw a dot and a character at the same time."
        a.addButton(withTitle: "Quit Meep Cursor"); a.addButton(withTitle: "Keep Both"); NSApp.activate(ignoringOtherApps: true)
        if a.runModal() == .alertFirstButtonReturn { other.terminate() }
    }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool { window.open(); return false }
    func applicationWillTerminate(_ n: Notification) { engine?.stop() }

    private func apply() {
        settings.dress(engine.scene); engine.reactsToContent = settings.react
        Speaker.shared.muted = !settings.sound
        if !Sound.guns.isDisjoint(with: settings.accessories) { Speaker.shared.warm() }
        settings.paused ? engine.stop() : engine.start()
    }
    private func reload() { settings.forgetArt(); engine.scene.accessories = []; apply() }

    // MARK: menu (rebuilt each time it opens, so new packs show up straight away)

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        let s = settings
        add(m, "Customize…") { [unowned self] in window.open() }
        add(m, s.paused ? "Resume" : "Pause (Show Normal Pointer)") { s.paused.toggle() }
        add(m, "Show Meepso", on: s.show) { s.show.toggle() }
        add(m, "Mute Sounds", on: !s.sound) { s.sound.toggle() }
        m.addItem(.separator())
        let all = Library.accessories()
        for shelf in Gear.Shelf.allCases {
            let am = sub(m, shelf.rawValue), here = all.filter { $0.shelf == shelf }
            add(am, "None", on: !here.contains { s.accessories.contains($0.id) }) { s.accessories.removeAll { id in here.contains { $0.id == id } } }; am.addItem(.separator())
            for a in here { add(am, a.title, on: s.accessories.contains(a.id)) { s.toggle(a.id) } }
        }
        let dm = sub(m, "Dot"), hm = sub(dm, "Shape"), im = sub(dm, "Icon"), om = sub(dm, "Color")
        for l in DotLook.shapes + DotLook.icons { add(l.isIcon ? im : hm, l.title, on: s.look == l) { s.look = l } }
        for c in DotLook.colors { add(om, c.name, on: s.tint == c.hex) { s.tint = c.hex } }
        let fm = sub(m, "Footprints"), tm = sub(m, "Contrail"), pm = sub(m, "When You're Still"), sm = sub(m, "Meepso's Size")
        for f in Footprints.listed { add(fm, f.title, on: s.footprints == f) { s.footprints = f } }
        for c in Contrail.listed { add(tm, c.title, on: s.contrail == c) { s.contrail = c } }
        for p in Pastime.listed { add(pm, p.title, on: s.pastimes.contains(p.rawValue)) { s.toggle(p) } }
        let rm = sub(m, "Get Out of the Way"), dm2 = sub(m, "Distance from the Dot")
        for p in Perch.allCases { add(rm, p == .off ? "Stay by the Dot" : p.title, on: s.perch == p) { s.perch = p }; if p == .off || p == .bottomRight { rm.addItem(.separator()) } }
        rm.addItem(.separator()); let em = sub(rm, "Edge Width"); for (name, v) in Settings.edges { add(em, name, on: s.edge == v) { s.edge = v; s.perch = .edges } }
        for (name, v) in Settings.distances { add(dm2, name, on: s.distance == v) { s.distance = v } }
        for (name, v) in Settings.sizes { add(sm, name, on: s.size == v) { s.size = v } }
        m.addItem(.separator())
        add(m, "Quit Meepso Cursor") { NSApp.terminate(nil) }
    }
    private func sub(_ m: NSMenu, _ t: String) -> NSMenu { let i = NSMenuItem(title: t, action: nil, keyEquivalent: ""); i.submenu = NSMenu(); m.addItem(i); return i.submenu! }
    private func add(_ m: NSMenu, _ t: String, on: Bool = false, _ run: @escaping () -> Void) {
        let i = NSMenuItem(title: t, action: #selector(fire(_:)), keyEquivalent: ""); i.target = self; i.state = on ? .on : .off
        i.representedObject = Block(run); m.addItem(i)
    }
    @objc private func fire(_ i: NSMenuItem) { (i.representedObject as? Block)?.run() }
    private final class Block { let run: () -> Void; init(_ r: @escaping () -> Void) { run = r } }

    /// Shown at the top of the screen while the window is open.
    private func mainMenu() -> NSMenu {
        let bar = NSMenu(), app = NSMenu(), win = NSMenu(title: "Window")
        app.addItem(withTitle: "Hide Meepso Cursor", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(.separator()); app.addItem(withTitle: "Quit Meepso Cursor", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        win.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        win.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        for m in [app, win] { let i = NSMenuItem(); i.submenu = m; bar.addItem(i) }
        return bar
    }
}
