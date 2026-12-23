// Draws the installer window background as a PDF.
//
//   swift scripts/make-dmg-background.swift <output.pdf> [--notarized]
//
// Finder sizes a bitmap background by its pixels and ignores its resolution, so a 2x image would fill
// the window at twice its size. A PDF keeps its point size and stays sharp on every display.
import AppKit

let arguments = CommandLine.arguments.dropFirst()
guard let output = arguments.first else {
    FileHandle.standardError.write(Data("usage: make-dmg-background.swift <output.pdf> [--notarized]\n".utf8))
    exit(64)
}
let isNotarized = arguments.contains("--notarized")
let width: CGFloat = 680, height: CGFloat = isNotarized ? 330 : 480

let ink = NSColor(red: 0.09, green: 0.14, blue: 0.22, alpha: 1)
let quiet = NSColor(red: 0.33, green: 0.40, blue: 0.50, alpha: 1)
let cloth = NSColor(red: 0.27, green: 0.61, blue: 0.93, alpha: 1)

func text(_ string: String, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = ink,
          in rect: NSRect, alignment: NSTextAlignment = .left) {
    let style = NSMutableParagraphStyle()
    style.alignment = alignment
    NSAttributedString(string: string, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: style,
    ]).draw(with: rect, options: .usesLineFragmentOrigin)
}

/// A rectangle with the zigzag edge of a microfibre cloth, like the one in the icon.
func clothPath(_ rect: NSRect, tooth: CGFloat) -> NSBezierPath {
    let path = NSBezierPath()
    let columns = Int(rect.width / tooth), rows = Int(rect.height / tooth), depth = tooth * 0.42
    let stepX = rect.width / CGFloat(columns), stepY = rect.height / CGFloat(rows)
    path.move(to: NSPoint(x: rect.minX, y: rect.minY))
    for i in 0..<columns {
        let x = rect.minX + CGFloat(i) * stepX
        path.line(to: NSPoint(x: x + stepX / 2, y: rect.minY - depth))
        path.line(to: NSPoint(x: x + stepX, y: rect.minY))
    }
    for i in 0..<rows {
        let y = rect.minY + CGFloat(i) * stepY
        path.line(to: NSPoint(x: rect.maxX + depth, y: y + stepY / 2))
        path.line(to: NSPoint(x: rect.maxX, y: y + stepY))
    }
    for i in 0..<columns {
        let x = rect.maxX - CGFloat(i) * stepX
        path.line(to: NSPoint(x: x - stepX / 2, y: rect.maxY + depth))
        path.line(to: NSPoint(x: x - stepX, y: rect.maxY))
    }
    for i in 0..<rows {
        let y = rect.maxY - CGFloat(i) * stepY
        path.line(to: NSPoint(x: rect.minX - depth, y: y - stepY / 2))
        path.line(to: NSPoint(x: rect.minX, y: y - stepY))
    }
    path.close()
    path.lineJoinStyle = .round
    return path
}

func draw() {
    // Flat colour on purpose: Finder shows visible bands in a PDF gradient.
    NSColor(red: 0.945, green: 0.965, blue: 0.985, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()

    text("Install CleanSlate", size: 28, weight: .semibold,
         in: NSRect(x: 0, y: 26, width: width, height: 36), alignment: .center)
    text("Drag CleanSlate into your Applications folder.", size: 14, color: quiet,
         in: NSRect(x: 0, y: 66, width: width, height: 20), alignment: .center)

    // Finder centres the icons at y = 168.
    cloth.setStroke()
    let arrow = NSBezierPath()
    arrow.lineWidth = 5
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.move(to: NSPoint(x: 276, y: 168))
    arrow.line(to: NSPoint(x: 404, y: 168))
    arrow.move(to: NSPoint(x: 386, y: 150))
    arrow.line(to: NSPoint(x: 404, y: 168))
    arrow.line(to: NSPoint(x: 386, y: 186))
    arrow.stroke()

    guard !isNotarized else { return }
    let panel = clothPath(NSRect(x: 36, y: 310, width: 470, height: 142), tooth: 10)
    NSColor.white.setFill()
    panel.fill()
    cloth.withAlphaComponent(0.55).setStroke()
    panel.lineWidth = 1
    panel.stroke()

    text("The first time you open CleanSlate", size: 13, weight: .semibold,
         in: NSRect(x: 56, y: 324, width: 440, height: 18))
    text("Apple hasn’t notarized CleanSlate, so macOS asks you to approve it once.", size: 12, color: quiet,
         in: NSRect(x: 56, y: 344, width: 440, height: 18))
    let steps = [
        "Open CleanSlate from Applications. When macOS blocks it, click Done.",
        "Open System Settings › Privacy & Security and click Open Anyway.",
        "Enter your password, then click Open.",
    ]
    for (index, step) in steps.enumerated() {
        let y = 370 + CGFloat(index) * 25
        text("\(index + 1)", size: 12, weight: .semibold, color: cloth, in: NSRect(x: 56, y: y, width: 14, height: 18))
        text(step, size: 12, in: NSRect(x: 74, y: y, width: 424, height: 18))
    }
    text("Read the full guide", size: 12, weight: .medium, color: quiet,
         in: NSRect(x: 516, y: 318, width: 144, height: 18), alignment: .center)
}

var box = CGRect(x: 0, y: 0, width: width, height: height)
guard let context = CGContext(URL(fileURLWithPath: output) as CFURL, mediaBox: &box, nil) else {
    fatalError("Couldn’t write \(output)")
}
context.beginPDFPage(nil)
// Flipped, so y counts down from the top like Finder's icon positions.
context.translateBy(x: 0, y: height)
context.scaleBy(x: 1, y: -1)
NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
draw()
context.endPDFPage()
context.closePDF()
