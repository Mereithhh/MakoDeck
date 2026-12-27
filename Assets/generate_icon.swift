#!/usr/bin/env swift
import AppKit
import Foundation

func renderIconPNG(size: Int) -> Data? {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: size * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    let s = CGFloat(size)
    let rect = CGRect(x: 0, y: 0, width: s, height: s)
    let inset = s * 0.06
    let cardRect = rect.insetBy(dx: inset, dy: inset)
    let corner = s * 0.22

    // Obsidian squircle backdrop
    let path = CGPath(roundedRect: cardRect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()

    let bgColors = [
        NSColor(red: 0.04, green: 0.05, blue: 0.07, alpha: 1).cgColor,
        NSColor(red: 0.09, green: 0.11, blue: 0.14, alpha: 1).cgColor
    ] as CFArray
    if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
    }

    // Razer Acid Green top-left ambient bloom
    let greenBloom = [
        NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 0.35).cgColor,
        NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 0.0).cgColor
    ] as CFArray
    if let rad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: greenBloom, locations: [0, 1]) {
        ctx.drawRadialGradient(rad, startCenter: CGPoint(x: s * 0.5, y: s * 0.56), startRadius: s * 0.02, endCenter: CGPoint(x: s * 0.5, y: s * 0.56), endRadius: s * 0.44, options: [])
    }

    // Chroma RGB underglow bar at bottom
    let glowBar = CGRect(x: s * 0.18, y: s * 0.17, width: s * 0.64, height: s * 0.065)
    let glowPath = CGPath(roundedRect: glowBar, cornerWidth: glowBar.height * 0.5, cornerHeight: glowBar.height * 0.5, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: s * 0.06, color: NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 0.95).cgColor)
    ctx.addPath(glowPath)
    ctx.clip()
    let chromaColors = [
        NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 1).cgColor,
        NSColor(red: 0.00, green: 0.90, blue: 1.00, alpha: 1).cgColor,
        NSColor(red: 0.56, green: 0.24, blue: 1.00, alpha: 1).cgColor,
        NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 1).cgColor
    ] as CFArray
    if let cg = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: chromaColors, locations: [0, 0.35, 0.72, 1]) {
        ctx.drawLinearGradient(cg, start: CGPoint(x: glowBar.minX, y: glowBar.midY), end: CGPoint(x: glowBar.maxX, y: glowBar.midY), options: [])
    }
    ctx.restoreGState()

    // Speaker driver rings
    let center = CGPoint(x: s * 0.5, y: s * 0.56)
    let outerR = s * 0.255
    let innerR = s * 0.155
    let coreR  = s * 0.065

    // Outer acoustic ring
    ctx.setFillColor(NSColor(white: 0.10, alpha: 1).cgColor)
    ctx.fillEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))
    ctx.setStrokeColor(NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 0.95).cgColor)
    ctx.setLineWidth(s * 0.022)
    ctx.setShadow(offset: .zero, blur: s * 0.04, color: NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 0.9).cgColor)
    ctx.strokeEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2))

    // Inner cone ring
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.setStrokeColor(NSColor(white: 1.0, alpha: 0.18).cgColor)
    ctx.setLineWidth(s * 0.012)
    ctx.strokeEllipse(in: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2))

    // Center neon dust cap
    ctx.setFillColor(NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 1).cgColor)
    ctx.setShadow(offset: .zero, blur: s * 0.035, color: NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 0.95).cgColor)
    ctx.fillEllipse(in: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2))

    ctx.restoreGState()

    // Outer metallic green border
    ctx.addPath(path)
    ctx.setStrokeColor(NSColor(red: 0.27, green: 0.84, blue: 0.17, alpha: 0.55).cgColor)
    ctx.setLineWidth(s * 0.014)
    ctx.strokePath()

    guard let cgImage = ctx.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    return rep.representation(using: .png, properties: [:])
}

let fm = FileManager.default
let iconsetPath = "Assets/AppIcon.iconset"
try? fm.removeItem(atPath: iconsetPath)
try fm.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

let specs: [(Int, String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png")
]

for (px, filename) in specs {
    guard let png = renderIconPNG(size: px) else { continue }
    try png.write(to: URL(fileURLWithPath: "\(iconsetPath)/\(filename)"))
}

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", iconsetPath, "-o", "Assets/AppIcon.icns"]
try proc.run()
proc.waitUntilExit()
try? fm.removeItem(atPath: iconsetPath)
print("Generated Assets/AppIcon.icns (exit=\(proc.terminationStatus))")
