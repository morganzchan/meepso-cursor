import AppKit

let args = CommandLine.arguments
if let n = args.firstIndex(of: "--render-demo"), args.count > n + 2 {
    renderDemo(resources: args[n + 1], out: args[n + 2])   // offline check of every behaviour; no windows
    exit(0)
}
if let n = args.firstIndex(of: "--render-zoo"), args.count > n + 1 { renderZoo(args[n + 1], args.dropFirst(n + 2).first?.split(separator: ",").map(String.init) ?? []); exit(0) }
if let n = args.firstIndex(of: "--time"), args.count > n + 1 { timeDrawing(args.dropFirst(n + 1).map { $0 }); exit(0) }
if let n = args.firstIndex(of: "--render-icon"), args.count > n + 1 { renderIcon(args[n + 1]); exit(0) }
func list(_ n: Int) -> [String] { n < args.count ? args[n].split(separator: ",").map(String.init) : [] }
if let n = args.firstIndex(of: "--render-skins"), args.count > n + 1 { renderSkins(args[n + 1], list(n + 2), n + 3 < args.count ? args[n + 3] : "meepso"); exit(0) }
if let n = args.firstIndex(of: "--render-stamps"), args.count > n + 1 { renderStamps(args[n + 1]); exit(0) }
if let n = args.firstIndex(of: "--render-stage"), args.count > n + 1 { renderStage(args[n + 1]); exit(0) }
if let n = args.firstIndex(of: "--smooth"), args.count > n + 2 { Library.bundled = URL(fileURLWithPath: args[n + 1]); for s in smoothness(Array(args.dropFirst(n + 2))) { print("\(s.name): the dot waits \(String(format: "%.1f", s.wait * 1000)) ms, \(Int(s.pictures)) pictures a second, detail \(s.detail)") }; exit(0) }
if let n = args.firstIndex(of: "--render-dots"), args.count > n + 2 { renderDots(args[n + 1], args[n + 2] == "icons"); exit(0) }
if let n = args.firstIndex(of: "--render-piece"), args.count > n + 2 { renderPiece(args[n + 1], args[n + 2]); exit(0) }
if let n = args.firstIndex(of: "--render-idles"), args.count > n + 3 { renderIdles(args[n + 1], args[n + 2], list(n + 3), n + 4 < args.count ? args[n + 4] : "meepso"); exit(0) }
if let n = args.firstIndex(of: "--render-poses"), args.count > n + 2 { renderPoses(args[n + 1], args[n + 2], args.dropFirst(n + 3).first?.split(separator: ",").map(String.init) ?? []); exit(0) }
if let n = args.firstIndex(of: "--check-fetch"), args.count > n + 1 { Library.bundled = URL(fileURLWithPath: args[n + 1]); for k in Animal.all.compactMap({ Library.character($0.id) }) { print(k.animal!.id, grabbing(k), grabbing(k, fps: 30, dotAt: 60), grabbing(k, fps: 120, dotAt: 60)) }; exit(0) }
let app = NSApplication.shared
if let n = args.firstIndex(of: "--eat"), args.count > n + 2 { renderEat(args[n + 1], args[n + 2]); exit(0) }
if args.contains("--check-shade") { checkShade(); exit(0) }
if let n = args.firstIndex(of: "--band"), args.count > n + 2 { renderBand(args[n + 1], args[n + 2]); exit(0) }
if let n = args.firstIndex(of: "--manners-clip"), args.count > n + 2 { mannersClip(args[n + 1], args[n + 2]); exit(0) }
if let n = args.firstIndex(of: "--manners"), args.count > n + 2 { renderManners(args[n + 1], Array(args.dropFirst(n + 2))); exit(0) }
if let n = args.firstIndex(of: "--cost"), args.count > n + 3 { cost(Double(args[n + 1])!, Double(args[n + 2])!, Array(args.dropFirst(n + 3))); exit(0) }
if args.contains("--check-window") { checkWindow(); exit(0) }
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
