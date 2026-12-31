import AppKit

/// Hides the real pointer while another app is in front.
/// CGDisplayHideCursor normally only works for the active app. The "SetsCursorInBackground" window server property lifts that.
/// It is private API, looked up at run time: if a future macOS drops it the app still runs, with both pointers showing.
/// macOS brings the pointer back by itself if this process quits or crashes.
final class SystemCursor {
    private typealias Connection = @convention(c) () -> Int32
    private typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32
    private typealias Visible = @convention(c) () -> Int32
    private static func symbol<T>(_ n: String, _ t: T.Type) -> T? { dlsym(UnsafeMutableRawPointer(bitPattern: -2), n).map { unsafeBitCast($0, to: t) } }

    private let visible = SystemCursor.symbol("CGCursorIsVisible", Visible.self)
    private var hidden = false
    private(set) var wantsHidden = false
    let supported: Bool

    init() {
        if let c = SystemCursor.symbol("CGSMainConnectionID", Connection.self), let set = SystemCursor.symbol("CGSSetConnectionProperty", SetProperty.self) {
            supported = set(c(), c(), "SetsCursorInBackground" as CFString, kCFBooleanTrue) == 0
        } else { supported = false }
    }
    var isVisible: Bool { (visible?() ?? 1) != 0 }

    func hide() { wantsHidden = true; reassert() }
    /// The system can show the pointer again after sleep, a Space switch or a display change.
    func reassert() {
        guard wantsHidden, isVisible else { return }
        // Hides are counted, so undo the old one first. Otherwise the count would grow for as long as the app runs.
        if hidden { CGDisplayShowCursor(CGMainDisplayID()) }
        hidden = CGDisplayHideCursor(CGMainDisplayID()) == .success
    }
    func show() {
        wantsHidden = false
        if hidden { CGDisplayShowCursor(CGMainDisplayID()); hidden = false }
    }
}
