import AppKit

final class Overlay {
    let window: NSWindow, renderer: Renderer, frame: CGRect, shade = CAShapeLayer()
    init(screen: NSScreen) {
        frame = screen.frame
        window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false; window.backgroundColor = .clear; window.hasShadow = false
        window.ignoresMouseEvents = true; window.isReleasedWhenClosed = false; window.animationBehavior = .none
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.cursorWindow)) - 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        renderer = Renderer(scale: screen.backingScaleFactor)
        let v = NSView(frame: CGRect(origin: .zero, size: screen.frame.size))
        v.layer = renderer.root; v.wantsLayer = true
        shade.fillRule = .evenOdd; shade.opacity = 0; shade.fillColor = NSColor.controlAccentColor.withAlphaComponent(0.22).cgColor; shade.strokeColor = NSColor.controlAccentColor.withAlphaComponent(0.7).cgColor; shade.lineWidth = 1.5
        shade.lineDashPattern = [8, 6]; shade.actions = ["path": NSNull()]; renderer.root.insertSublayer(shade, at: 0)
        window.contentView = v
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
    }
    /// Shades where it may go: all of `area` but the middle. Nothing hides it again, with a fade.
    func shade(_ area: CGRect?, _ middle: CGRect?) {
        guard let area else { if shade.opacity != 0 { shade.opacity = 0 }; return }
        shade.path = Overlay.ring(area.offsetBy(dx: -frame.minX, dy: -frame.minY), middle?.offsetBy(dx: -frame.minX, dy: -frame.minY)); if shade.opacity != 1 { shade.opacity = 1 }
    }
    static func ring(_ area: CGRect, _ middle: CGRect?) -> CGPath { let p = CGMutablePath(); p.addRect(area); if let middle { p.addRect(middle) }; return p }
}

/// How often to draw. Any use of the mouse means the display's full rate. After a minute without any, half of that is plenty,
/// and less again while the character sleeps.
struct Pace: Equatable {
    static let quietAfter = 60.0
    private(set) var still = 0.0, rate = 0      // seconds since the mouse was last used, and pictures a second (0 is the display's full rate)
    var isQuiet: Bool { still >= Pace.quietAfter }
    mutating func step(_ dt: Double, used: Bool, asleep: Bool, moving: Bool = false) {
        still = used ? 0 : still + dt
        rate = used ? 0 : asleep ? (isQuiet ? 10 : 15) : isQuiet && !moving ? 30 : 0      // a run stays smooth
    }
}

/// Drives the scene: reads the pointer, steps, draws.
final class Engine: NSObject {
    let scene: Scene, cursor = SystemCursor()
    var reactsToContent = true
    private(set) var running = false
    private var overlays: [Overlay] = [], link: AnyObject?, timer: Timer?, monitors: [Any] = []
    private var last = 0.0, painted = 0.0, clicked = false, rightClicked = false, scrolled = false, frameCount = 0, shape = DotShape.dot
    private(set) var pace = Pace(), ticks = 0
    private var edge = -1.0, wasEdges = true, shadeUntil = 0.0      // the shaded edges show while you change them
    private var rate = 0, spot = CGPoint.zero, safe: CGRect?, safeFor = CGRect.zero, away: Set<String> = []      // why nobody can see the screen, if so

    init(scene: Scene) {
        self.scene = scene
        super.init()
        let nc = NotificationCenter.default, ws = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(rebuild), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        ws.addObserver(self, selector: #selector(rebuild), name: NSWorkspace.didWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(refresh), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        ws.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        // Nothing to draw for while the screen is off, locked or showing another user
        let locks = DistributedNotificationCenter.default()
        for (center, gone, back, why) in [(ws, NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification, "off"),
                                          (ws, NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification, "switched"),
                                          (locks, Notification.Name("com.apple.screenIsLocked"), Notification.Name("com.apple.screenIsUnlocked"), "locked")] {
            center.addObserver(forName: gone, object: nil, queue: .main) { [weak self] _ in self?.leave(why) }
            center.addObserver(forName: back, object: nil, queue: .main) { [weak self] _ in self?.comeBack(why) }
        }
    }
    func leave(_ why: String) { away.insert(why); stopClock() }
    /// Back to one reason fewer, or to none at all when the mouse is used, in case a notification was missed.
    func comeBack(_ why: String? = nil) {
        guard !away.isEmpty else { return }
        if let why { away.remove(why) } else { away = [] }
        guard away.isEmpty, running else { return }
        startClock(); refresh()
    }
    var isShading: Bool { overlays.contains { $0.shade.opacity > 0 } }
    var isDrawing: Bool { link != nil || timer != nil }

    func start(hidingPointer: Bool = true) {
        guard !running else { return }
        running = true; rebuild()
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .scrollWheel, .mouseMoved, .leftMouseDragged]
        let handle: (NSEvent) -> Void = { [weak self] e in
            guard let self else { return }
            switch e.type {
            case .leftMouseDown: self.clicked = true
            case .rightMouseDown: self.rightClicked = true
            case .scrollWheel: self.scrolled = true
            default: break
            }
            self.comeBack(); self.setRate(0)
        }
        // Mouse-only monitors need no Accessibility or Input Monitoring permission
        monitors = [NSEvent.addGlobalMonitorForEvents(matching: mask, handler: handle),
                    NSEvent.addLocalMonitorForEvents(matching: mask) { handle($0); return $0 }].compactMap { $0 }
        if hidingPointer { cursor.hide() }
    }
    func stop() {
        running = false; stopClock(); cursor.show()
        monitors.forEach(NSEvent.removeMonitor); monitors = []
        overlays.forEach { $0.window.orderOut(nil) }; overlays = []
    }

    @objc private func refresh() {
        guard running else { return }
        overlays.forEach { $0.window.orderFrontRegardless() }; cursor.reassert()
    }
    @objc private func rebuild() {
        guard running else { return }
        stopClock()
        overlays.forEach { $0.window.orderOut(nil) }
        overlays = NSScreen.screens.map(Overlay.init)
        startClock()
        cursor.reassert()
    }
    private func startClock() {
        stopClock(); last = 0; rate = 0
        guard away.isEmpty else { return }
        if #available(macOS 14, *), let v = overlays.first?.window.contentView {
            let l = v.displayLink(target: self, selector: #selector(tick)); l.add(to: .main, forMode: .common); link = l
        } else {
            let t = Timer(timeInterval: 1 / 60, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
            RunLoop.main.add(t, forMode: .common); timer = t
        }
    }
    private func stopClock() {
        if #available(macOS 14, *) { (link as? CADisplayLink)?.invalidate() }
        link = nil; timer?.invalidate(); timer = nil
    }
    /// Any mouse event restores the full rate at once.
    private func setRate(_ r: Int) {
        guard r != rate else { return }
        rate = r
        if #available(macOS 14, *), let l = link as? CADisplayLink {
            let f = Float(r); l.preferredFrameRateRange = r == 0 ? .default : CAFrameRateRange(minimum: f * 0.66, maximum: f * 1.34, preferred: f)
        }
    }

    @objc private func tick() {
        let now = CACurrentMediaTime(), dt = last == 0 ? 1 / 60 : min(now - last, 0.12), p = NSEvent.mouseLocation, down = NSEvent.pressedMouseButtons & 1 != 0
        let used = p != spot || down || clicked || rightClicked || scrolled
        if timer != nil, rate > 0, !used, now - last < 0.9 / Double(rate) { return }      // macOS 13's timer keeps its own pace
        last = now; frameCount += 1; ticks += 1; spot = p
        cursor.reassert()
        if frameCount % 4 == 0 { shape = reactsToContent ? detectShape() : .dot }
        let screen = (overlays.first { NSMouseInRect(p, $0.frame, false) } ?? overlays.first)?.frame ?? .zero
        if scene.perch != .off || scene.distance > 0, screen != safeFor || frameCount % 60 == 0 { safeFor = screen; safe = NSScreen.screens.first { $0.frame == screen }?.visibleFrame }
        scene.step(dt, SceneInput(pointer: p, screen: screen, safe: safe, leftDown: down,
                                  leftClicked: clicked, rightClicked: rightClicked, scrolled: scrolled, shape: shape))
        let edges = scene.perch == .edges
        if edges, edge >= 0, edge != scene.edge || !wasEdges { shadeUntil = now + 1.6 }; edge = scene.edge; wasEdges = edges
        let shading = edges && now < shadeUntil, whole = safe ?? screen
        for o in overlays { o.shade(shading && o.frame == screen ? whole : nil, shading ? scene.middle(whole) : nil) }
        Speaker.shared.play(scene.noises)
        pace.step(dt, used: used, asleep: scene.isAsleep, moving: scene.isMoving); setRate(pace.rate)
        clicked = false; rightClicked = false; scrolled = false
        // The dot moves at the display's full rate; the goose needs less, and least of all when resting
        let every = scene.action == .sleep ? 1 / 16.0 : scene.action == .idle ? 1 / 31.0 : 1 / 62.0
        if now - painted >= every { painted = now; scene.paintLive(scale: overlays.map { $0.window.backingScaleFactor }.max() ?? 2) }
        for o in overlays { o.renderer.draw(scene, origin: o.frame.origin) }
    }

    /// What pointer the front app is asking for, so the dot can still hint at text, links and edges to pull.
    private func detectShape() -> DotShape {
        guard let c = NSCursor.currentSystem else { return .dot }
        return Pointer.shape(of: c.image)
    }
}
