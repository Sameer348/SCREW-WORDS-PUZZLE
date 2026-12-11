// Renders the original Screw Word Quest app icon and launch logo with CoreGraphics.
// Run from the project root:  swift tools/generate_icon.swift
import AppKit
import CoreGraphics
import Foundation

let assets = "ScrewWordQuest/Resources/Assets.xcassets"

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func save(_ ctx: CGContext, to path: String) {
    guard let image = ctx.makeImage() else { fatalError("no image") }
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else { fatalError("png") }
    try? FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent,
                                             withIntermediateDirectories: true)
    try! data.write(to: URL(fileURLWithPath: path))
}

func makeContext(_ size: Int, opaque: Bool) -> CGContext {
    let info = opaque ? CGImageAlphaInfo.noneSkipLast.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
    return CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                     space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info)!
}

/// Draws a glossy screw head with a letter, centred at `c`.
func drawScrew(_ ctx: CGContext, center c: CGPoint, radius r: CGFloat, color: UInt32, dark: UInt32, letter: String) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    // shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -r * 0.12), blur: r * 0.25, color: rgb(0x000000, 0.45))
    ctx.setFillColor(rgb(0x9AA3AD))
    ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    ctx.restoreGState()
    // metal rim
    let rim = CGGradient(colorsSpace: space, colors: [rgb(0xF4F6F8), rgb(0x8A939E), rgb(0xD9DEE3)] as CFArray,
                         locations: [0, 0.6, 1])!
    ctx.saveGState()
    ctx.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    ctx.clip()
    ctx.drawLinearGradient(rim, start: CGPoint(x: c.x - r, y: c.y + r), end: CGPoint(x: c.x + r, y: c.y - r), options: [])
    ctx.restoreGState()
    // coloured head
    let hr = r * 0.8
    let head = CGGradient(colorsSpace: space, colors: [rgb(0xFFFFFF, 0.9), rgb(color), rgb(dark)] as CFArray,
                          locations: [0, 0.35, 1])!
    ctx.saveGState()
    ctx.addEllipse(in: CGRect(x: c.x - hr, y: c.y - hr, width: hr * 2, height: hr * 2))
    ctx.clip()
    ctx.drawRadialGradient(head, startCenter: CGPoint(x: c.x - hr * 0.35, y: c.y + hr * 0.4), startRadius: 0,
                           endCenter: c, endRadius: hr * 1.05, options: [.drawsAfterEndLocation])
    ctx.restoreGState()
    // letter
    let font = NSFont.systemFont(ofSize: hr * 1.15, weight: .black)
    let descriptor = font.fontDescriptor.withDesign(.rounded) ?? font.fontDescriptor
    let rounded = NSFont(descriptor: descriptor, size: hr * 1.15) ?? font
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -hr * 0.06)
    shadow.shadowBlurRadius = hr * 0.05
    let attrs: [NSAttributedString.Key: Any] = [.font: rounded, .foregroundColor: NSColor.white, .shadow: shadow]
    let str = NSAttributedString(string: letter, attributes: attrs)
    let size = str.size()
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    str.draw(at: CGPoint(x: c.x - size.width / 2, y: c.y - size.height / 2 + hr * 0.02))
    NSGraphicsContext.restoreGraphicsState()
}

func drawPlank(_ ctx: CGContext, rect: CGRect, angle: CGFloat) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    ctx.saveGState()
    ctx.translateBy(x: rect.midX, y: rect.midY)
    ctx.rotate(by: angle)
    let r = CGRect(x: -rect.width / 2, y: -rect.height / 2, width: rect.width, height: rect.height)
    let path = CGPath(roundedRect: r, cornerWidth: rect.height * 0.18, cornerHeight: rect.height * 0.18, transform: nil)
    ctx.setShadow(offset: CGSize(width: 0, height: -rect.height * 0.08), blur: rect.height * 0.15, color: rgb(0x000000, 0.4))
    ctx.addPath(path)
    ctx.setFillColor(rgb(0xC98A4B))
    ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.addPath(path)
    ctx.clip()
    let wood = CGGradient(colorsSpace: space, colors: [rgb(0xF0BE7E), rgb(0xD39352), rgb(0xA8672F)] as CFArray,
                          locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(wood, start: CGPoint(x: 0, y: r.maxY), end: CGPoint(x: 0, y: r.minY), options: [])
    ctx.setStrokeColor(rgb(0x8B5524, 0.35))
    ctx.setLineWidth(rect.height * 0.02)
    for i in 1..<6 {
        let y = r.minY + r.height * CGFloat(i) / 6
        ctx.move(to: CGPoint(x: r.minX, y: y))
        ctx.addCurve(to: CGPoint(x: r.maxX, y: y + r.height * 0.04),
                     control1: CGPoint(x: r.midX - r.width * 0.2, y: y + r.height * 0.08),
                     control2: CGPoint(x: r.midX + r.width * 0.2, y: y - r.height * 0.08))
    }
    ctx.strokePath()
    ctx.restoreGState()
}

// MARK: App icon (1024, opaque)
let s: CGFloat = 1024
let icon = makeContext(1024, opaque: true)
let bg = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                    colors: [rgb(0x3B2A8F), rgb(0x1C1650)] as CFArray, locations: [0, 1])!
icon.drawRadialGradient(bg, startCenter: CGPoint(x: s * 0.5, y: s * 0.65), startRadius: 0,
                        endCenter: CGPoint(x: s * 0.5, y: s * 0.5), endRadius: s * 0.8, options: [.drawsAfterEndLocation])
drawPlank(icon, rect: CGRect(x: s * 0.08, y: s * 0.27, width: s * 0.84, height: s * 0.46), angle: -0.06)
drawScrew(icon, center: CGPoint(x: s * 0.31, y: s * 0.52), radius: s * 0.15, color: 0xFF5A5F, dark: 0xB0213A, letter: "W")
drawScrew(icon, center: CGPoint(x: s * 0.69, y: s * 0.48), radius: s * 0.15, color: 0x2EC4B6, dark: 0x0E7C74, letter: "Q")
// small corner bolts on the plank
for p in [CGPoint(x: s * 0.15, y: s * 0.66), CGPoint(x: s * 0.85, y: s * 0.62),
          CGPoint(x: s * 0.15, y: s * 0.37), CGPoint(x: s * 0.85, y: s * 0.33)] {
    drawScrew(icon, center: p, radius: s * 0.035, color: 0xFFC145, dark: 0xC27C0E, letter: "")
}
save(icon, to: "\(assets)/AppIcon.appiconset/AppIcon-1024.png")

// MARK: Launch logo (512, transparent)
let logo = makeContext(512, opaque: false)
drawScrew(logo, center: CGPoint(x: 256, y: 256), radius: 200, color: 0xFF5A5F, dark: 0xB0213A, letter: "W")
save(logo, to: "\(assets)/LaunchLogo.imageset/LaunchLogo.png")
print("icon + launch logo written")
