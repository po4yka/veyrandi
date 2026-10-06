// Render SF Symbol silhouettes as PNG lookup keys. The keys only identify the matching glyph
// in the SF Symbols app font; the exported artwork comes from that font (export-sf-symbols.py).
// Usage: swift render-symbol-keys.swift <output-directory> <symbol-name>...
import AppKit

let arguments = Array(CommandLine.arguments.dropFirst())
guard let outputDirectory = arguments.first else {
    FileHandle.standardError.write(Data("Usage: render-symbol-keys.swift <output-directory> <symbol-name>...\n".utf8))
    exit(2)
}
for name in arguments.dropFirst() {
    let configuration = NSImage.SymbolConfiguration(pointSize: 200, weight: .regular, scale: .medium)
    guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(configuration) else {
        print("MISSING \(name)")
        continue
    }
    let width = Int(image.size.width.rounded(.up))
    let height = Int(image.size.height.rounded(.up))
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { continue }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    image.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
    NSGraphicsContext.restoreGraphicsState()
    let url = URL(fileURLWithPath: outputDirectory).appendingPathComponent("\(name).png")
    try? bitmap.representation(using: .png, properties: [:])?.write(to: url)
    print("OK \(name)")
}
