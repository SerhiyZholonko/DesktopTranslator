#!/usr/bin/env swift
// Renders a temporary 1024x1024 app icon (gradient rounded square + speech-bubble symbol).
// Usage: swift scripts/generate-placeholder-icon.swift out.png
// Then:  scripts/set-app-icon.sh out.png
import AppKit

guard CommandLine.arguments.count > 1 else {
    FileHandle.standardError.write(Data("Usage: generate-placeholder-icon.swift out.png\n".utf8))
    exit(1)
}

let canvas = 1024
guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: canvas, pixelsHigh: canvas, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
), let context = NSGraphicsContext(bitmapImageRep: rep) else {
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context

// macOS icon body: 824 pt square centred in the 1024 canvas, with room for the shadow.
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
shadow.shadowBlurRadius = 24
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.set()
NSColor.white.setFill()
shape.fill()
NSGraphicsContext.restoreGraphicsState()

let top = NSColor(calibratedRed: 0.20, green: 0.55, blue: 1.00, alpha: 1)
let bottom = NSColor(calibratedRed: 0.35, green: 0.25, blue: 0.85, alpha: 1)
NSGradient(starting: top, ending: bottom)?.draw(in: shape, angle: -90)

let configuration = NSImage.SymbolConfiguration(pointSize: 430, weight: .semibold)
if let symbol = NSImage(systemSymbolName: "character.bubble", accessibilityDescription: nil)?
    .withSymbolConfiguration(configuration) {
    let tinted = NSImage(size: symbol.size, flipped: false) { rect in
        symbol.draw(in: rect)
        NSColor.white.set()
        rect.fill(using: .sourceAtop)
        return true
    }
    let origin = NSPoint(x: body.midX - tinted.size.width / 2, y: body.midY - tinted.size.height / 2)
    tinted.draw(at: origin, from: .zero, operation: .sourceOver, fraction: 1)
}

NSGraphicsContext.restoreGraphicsState()

guard let data = rep.representation(using: .png, properties: [:]) else { exit(1) }
try data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("Wrote \(CommandLine.arguments[1])")
