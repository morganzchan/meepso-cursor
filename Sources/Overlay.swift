import AppKit

final class Overlay {
    let window: NSWindow, renderer: Renderer, frame: CGRect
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
        window.contentView = v
        window.setFrame(screen.frame, display: true)
        window.orderFrontRegardless()
    }
}

/// Drives the scene: reads the pointer, steps, draws.
final class Engine: NSObject {
    let scene: Scene, cursor = SystemCursor()
    var reactsToContent = true
    private(set) var running = false
    private var overlays: [Overlay] = [], link: AnyObject?, timer: Timer?, monitors: [Any] = []
    private var last = 0.0, painted = 0.0, clicked = false, rightClicked = false, scrolled = false, frameCount = 0, shape = DotShape.dot, slow = false

    init(scene: Scene) {
        self.scene = scene
        super.init()
        let nc = NotificationCenter.default, ws = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(rebuild), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        ws.addObserver(self, selector: #selector(rebuild), name: NSWorkspace.didWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(refresh), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        ws.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }

    func start() {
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
            self.setSlow(false)
        }
        // Mouse-only monitors need no Accessibility or Input Monitoring permission
        monitors = [NSEvent.addGlobalMonitorForEvents(matching: mask, handler: handle),
                    NSEvent.addLocalMonitorForEvents(matching: mask) { handle($0); return $0 }].compactMap { $0 }
        cursor.hide()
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
        last = 0; slow = false
        if #available(macOS 14, *), let v = overlays.first?.window.contentView {
            let l = v.displayLink(target: self, selector: #selector(tick)); l.add(to: .main, forMode: .common); link = l
        } else {
            let t = Timer(timeInterval: 1 / 60, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
            RunLoop.main.add(t, forMode: .common); timer = t
        }
        cursor.reassert()
    }
    private func stopClock() {
        if #available(macOS 14, *) { (link as? CADisplayLink)?.invalidate() }
        link = nil; timer?.invalidate(); timer = nil
    }
    /// While the character sleeps, draw at a lower rate. Any mouse event restores full speed at once.
    private func setSlow(_ s: Bool) {
        guard s != slow else { return }
        slow = s
        if #available(macOS 14, *), let l = link as? CADisplayLink {
            l.preferredFrameRateRange = s ? CAFrameRateRange(minimum: 10, maximum: 20, preferred: 15) : .default
        }
    }

    @objc private func tick() {
        let now = CACurrentMediaTime(), dt = last == 0 ? 1 / 60 : min(now - last, 0.1)
        last = now; frameCount += 1
        let p = NSEvent.mouseLocation
        cursor.reassert()
        if frameCount % 4 == 0 { shape = reactsToContent ? detectShape() : .dot }
        let screen = (overlays.first { NSMouseInRect(p, $0.frame, false) } ?? overlays.first)?.frame ?? .zero
        scene.step(dt, SceneInput(pointer: p, screen: screen, leftDown: NSEvent.pressedMouseButtons & 1 != 0,
                                  leftClicked: clicked, rightClicked: rightClicked, scrolled: scrolled, shape: shape))
        Speaker.shared.play(scene.noises)
        if scene.isAsleep, !clicked, !scrolled { setSlow(true) } else if !scene.isAsleep { setSlow(false) }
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
