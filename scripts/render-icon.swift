// Saves an app's icon as macOS draws it, optionally in one of the macOS 26 icon styles.
//
//   swift scripts/render-icon.swift build/CleanSlate.app icon.png -AppleIconAppearanceTheme TintedDark
//
// Styles: RegularLight, RegularDark, ClearLight, ClearDark, TintedLight, TintedDark.
import AppKit

let arguments = CommandLine.arguments
guard arguments.count >= 3 else {
    FileHandle.standardError.write(Data("usage: render-icon.swift <app> <output.png> [-AppleIconAppearanceTheme <style>]\n".utf8))
    exit(64)
}
let pixels = 512
let icon = NSWorkspace.shared.icon(forFile: URL(fileURLWithPath: arguments[1]).path)
let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
icon.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: arguments[2]))
