// Puts a transparent character picture on the app icon. Usage: MakeIcon <character.png> <icon.png>
import AppKit
let a = CommandLine.arguments
let pic = NSImage(contentsOfFile: a[1])!.cgImage(forProposedRect: nil, context: nil, hints: nil)!, space = CGColorSpace(name: CGColorSpace.sRGB)!
let c = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
c.interpolationQuality = .high
c.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil)); c.clip()
let sky = [CGColor(srgbRed: 0.62, green: 0.84, blue: 1, alpha: 1), CGColor(srgbRed: 0.36, green: 0.58, blue: 0.95, alpha: 1)]
c.drawLinearGradient(CGGradient(colorsSpace: space, colors: sky as CFArray, locations: nil)!, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 100), options: [])
c.draw(pic, in: CGRect(x: -108, y: -118, width: 1240, height: 1240))
c.setFillColor(.white); c.setStrokeColor(.black); c.setLineWidth(8); c.addEllipse(in: CGRect(x: 770, y: 215, width: 84, height: 84)); c.drawPath(using: .fillStroke)
try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
