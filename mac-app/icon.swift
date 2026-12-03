import Cocoa
// Draws a 1024px app icon: red rounded square, white trophy glyph.
let size = 1024.0
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()
let rect = NSRect(x: 100, y: 100, width: 824, height: 824)
let path = NSBezierPath(roundedRect: rect, xRadius: 185, yRadius: 185)
NSGradient(starting: NSColor(red: 0.84, green: 0.25, blue: 0.21, alpha: 1), ending: NSColor(red: 0.62, green: 0.13, blue: 0.13, alpha: 1))!.draw(in: path, angle: -90)
let p = NSMutableParagraphStyle(); p.alignment = .center
let s = NSAttributedString(string: "🏆", attributes: [.font: NSFont.systemFont(ofSize: 520), .paragraphStyle: p])
s.draw(in: NSRect(x: 100, y: 180, width: 824, height: 640))
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
