import AppKit
import ImageIO
import UniformTypeIdentifiers

/// Compose the first Store screenshot from two Retina window captures taken on macOS.
enum ShortcutScreenshot {
    static let filename = "langmin-0-shortcuts-light.png"

    // write(captures, to): Keep the copied passage visible beside Langmin's real result.
    static func write(captures: URL, to directory: URL) {
        func capture(_ name: String) -> NSBitmapImageRep {
            let file = captures.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: file), let image = NSBitmapImageRep(data: data) else {
                fatalError("Cannot read shortcut screenshot capture at \(file.path)")
            }
            return image
        }

        let document = capture("textedit.png")
        let panel = capture("translate-hud.png")
        let size = HeroCanvas.appStoreSize
        let canvas = HeroCanvas.bitmap(size: size)
        HeroCanvas.draw(into: canvas) { cg in
            HeroCanvas.drawWallpaper(in: cg, size: size, dark: false)
            HeroCanvas.drawCaption(.init(
                headline: "Translate without switching apps.",
                subtitle: "Copy text in any app and press Control-Shift-5. Langmin shows the translation."
            ), canvasSize: size, dark: false)

            // The captures contain the native rounded corners. Shadow their actual outlines.
            func window(_ image: NSBitmapImageRep, x: CGFloat, y: CGFloat, width: CGFloat, blur: CGFloat) {
                let height = width * CGFloat(image.pixelsHigh) / CGFloat(image.pixelsWide)
                cg.saveGState()
                cg.setShadow(offset: CGSize(width: 0, height: -10), blur: blur, color: CGColor(gray: 0, alpha: 0.27))
                cg.draw(image.cgImage!, in: CGRect(x: x, y: y, width: width, height: height))
                cg.restoreGState()
            }
            window(document, x: 130, y: 164, width: 1000, blur: 40)
            window(panel, x: 604, y: 545, width: 710, blur: 22)

            drawShortcuts(centerX: size.width / 2, y: 50)
        }

        // Discard the opaque wallpaper's alpha channel in the Store PNG.
        let rgb = CGContext(data: nil, width: canvas.pixelsWide, height: canvas.pixelsHigh,
                            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        rgb.draw(canvas.cgImage!, in: CGRect(x: 0, y: 0, width: rgb.width, height: rgb.height))
        let output = directory.appendingPathComponent(filename)
        let destination = CGImageDestinationCreateWithURL(output as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, rgb.makeImage()!, nil)
        guard CGImageDestinationFinalize(destination) else { fatalError("Cannot write \(output.path)") }
        print("wrote \(output.path)")
    }

    // drawShortcuts(centerX, y): Pair the default global shortcuts with their actions.
    private static func drawShortcuts(centerX: CGFloat, y: CGFloat) {
        let ink = NSColor(srgbRed: 0.12, green: 0.15, blue: 0.21, alpha: 1)
        let shortcuts = [("⌃⇧1", "Proofread"), ("⌃⇧2", "Rewrite"), ("⌃⇧5", "Translate")].map { keys, action in
            (NSAttributedString(string: keys, attributes: [.font: NSFont.systemFont(ofSize: 20, weight: .medium), .foregroundColor: ink]),
             NSAttributedString(string: action, attributes: [.font: NSFont.systemFont(ofSize: 21, weight: .medium), .foregroundColor: ink]))
        }
        let keyWidth: CGFloat = 74, gap: CGFloat = 40
        let total = shortcuts.reduce(0) { $0 + keyWidth + 10 + $1.1.size().width } + 2 * gap
        var x = centerX - total / 2
        for (keys, action) in shortcuts {
            let rect = NSRect(x: x, y: y, width: keyWidth, height: 38)
            let keycap = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
            NSColor.white.withAlphaComponent(0.73).setFill()
            keycap.fill()
            ink.withAlphaComponent(0.18).setStroke()
            keycap.stroke()
            keys.draw(at: NSPoint(x: rect.midX - keys.size().width / 2, y: rect.midY - keys.size().height / 2))
            action.draw(at: NSPoint(x: rect.maxX + 10, y: rect.midY - action.size().height / 2))
            x = rect.maxX + 10 + action.size().width + gap
        }
    }
}
