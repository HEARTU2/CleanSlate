// Draws the icon for macOS 13 to 15 as an icon set. Run through scripts/make-icon.sh.
//
// It uses the cloth and gleams of the macOS 26 icon, and adds what those older versions expect in the
// picture itself: Apple's icon shape (824 of 1024 points), a rim, a glass reflection and a shadow.
import AppKit

guard CommandLine.arguments.count == 3,
      case let assets = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("Assets"),
      let cloth = NSImage(contentsOf: assets.appendingPathComponent("Cloth.png")),
      let gleams = NSImage(contentsOf: assets.appendingPathComponent("Gleams.svg"))
else {
    FileHandle.standardError.write(Data("usage: swift scripts/make-icon.swift <AppIcon.icon> <output.iconset>\n".utf8))
    exit(64)
}
let iconSet = URL(fileURLWithPath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)

let space = CGColorSpace(name: CGColorSpace.sRGB)!
let grid = CGRect(x: 100, y: 100, width: 824, height: 824)

func color(_ red: Double, _ green: Double, _ blue: Double, _ alpha: Double = 1) -> CGColor {
    CGColor(colorSpace: space, components: [red, green, blue, alpha])!
}

func shape(inset: Double = 0) -> CGPath {
    CGPath(roundedRect: grid.insetBy(dx: inset, dy: inset), cornerWidth: 185.4 - inset, cornerHeight: 185.4 - inset, transform: nil)
}

/// Everything is placed on a grid of 1024 points, whatever the size in pixels.
func render(_ pixels: Int) -> Data {
    let scale = Double(pixels) / 1024
    let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    context.scaleBy(x: scale, y: scale)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    NSGraphicsContext.current!.imageInterpolation = .high

    /// Core Graphics doesn't scale shadows with the rest.
    func shadow(down: Double, blur: Double, _ color: CGColor) {
        context.setShadow(offset: CGSize(width: 0, height: -down * scale), blur: blur * scale, color: color)
    }
    func gradient(_ first: CGColor, _ last: CGColor, from start: CGPoint, to end: CGPoint) {
        let colors = CGGradient(colorsSpace: space, colors: [first, last] as CFArray, locations: [0, 1])!
        context.drawLinearGradient(colors, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    func isolated(_ draw: () -> Void) {
        context.saveGState()
        draw()
        context.restoreGState()
    }
    func ring(from outer: Double, to inner: Double, _ top: CGColor, _ bottom: CGColor) {
        isolated {
            context.addPath(shape(inset: outer))
            context.addPath(shape(inset: inner))
            context.clip(using: .evenOdd)
            gradient(top, bottom, from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 100))
        }
    }

    isolated {
        shadow(down: 10, blur: 20, color(0, 0, 0, 0.3))
        context.addPath(shape())
        context.setFillColor(color(0.02, 0.05, 0.12))
        context.fillPath()
    }
    isolated {
        context.addPath(shape(inset: 2))
        context.clip()
        gradient(color(0.20, 0.27, 0.38), color(0.012, 0.035, 0.09), from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 200))
        isolated {
            // The reflection covers the corner above a diagonal and fades out downwards.
            context.addLines(between: [CGPoint(x: 0, y: 1024), CGPoint(x: 940, y: 1024), CGPoint(x: 0, y: 330)])
            context.closePath()
            context.clip()
            gradient(color(1, 1, 1, 0.13), color(1, 1, 1, 0), from: CGPoint(x: 560, y: 924), to: CGPoint(x: 160, y: 400))
        }
        isolated {
            shadow(down: -6, blur: 30, color(0, 0, 0, 0.55))
            cloth.draw(in: grid)
        }
        isolated {
            shadow(down: 0, blur: 26, color(0.45, 0.75, 1, 0.8))
            gleams.draw(in: grid)
        }
    }
    // A little wider at 32 pixels, where it would otherwise almost vanish.
    let rim = pixels == 32 ? 22.0 : 17
    ring(from: 0, to: rim, color(0.93, 0.94, 0.96), color(0.50, 0.52, 0.56))
    if pixels >= 128 {
        ring(from: 0, to: 4, color(1, 1, 1, 0.75), color(0.36, 0.38, 0.42, 0.8))
        ring(from: rim, to: rim + 8, color(0.01, 0.02, 0.05), color(0, 0.01, 0.03))
    }
    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

for points in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = "icon_\(points)x\(points)\(factor == 2 ? "@2x" : "").png"
        try render(points * factor).write(to: iconSet.appendingPathComponent(name))
    }
}
