import CoreGraphics
import CoreText
import Foundation

struct MacPDFPages {
    enum Failure: Error { case empty, rendering }
    private let text = NSMutableAttributedString()

    func heading(_ value: String) {
        append(value + "\n\n", size: 20, bold: true)
    }

    func section(_ value: String) {
        append("\n" + value + "\n", size: 13, bold: true)
    }

    func line(_ value: String) {
        append(value + "\n", size: 11, bold: false)
    }

    private func append(_ value: String, size: CGFloat, bold: Bool) {
        let font = CTFontCreateWithName((bold ? "Helvetica-Bold" : "Helvetica") as CFString, size, nil)
        text.append(
            NSAttributedString(
                string: value,
                attributes: [
                    NSAttributedString.Key(kCTFontAttributeName as String): font
                ]))
    }

    func render() throws -> Data {
        guard text.length > 0 else { throw Failure.empty }
        let bytes = NSMutableData()
        var bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let sink = CGDataConsumer(data: bytes),
            let context = CGContext(consumer: sink, mediaBox: &bounds, nil)
        else { throw Failure.rendering }
        let setter = CTFramesetterCreateWithAttributedString(text)
        let path = CGPath(rect: bounds.insetBy(dx: 48, dy: 48), transform: nil)
        var offset = 0
        while offset < text.length {
            try Task.checkCancellation()
            let frame = CTFramesetterCreateFrame(setter, CFRange(location: offset, length: 0), path, nil)
            let visible = CTFrameGetVisibleStringRange(frame)
            guard visible.location == offset, visible.length > 0 else { throw Failure.rendering }
            context.beginPDFPage(nil)
            context.textMatrix = .identity
            CTFrameDraw(frame, context)
            context.endPDFPage()
            offset += visible.length
        }
        context.closePDF()
        return bytes as Data
    }
}
