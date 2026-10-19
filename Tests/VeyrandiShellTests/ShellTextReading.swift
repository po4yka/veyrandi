import CoreGraphics

/// Test-only reading of native OCR observations. The expected phrase is never an input.
enum ShellTextReading {
    struct Line: Sendable {
        let text: String
        let bounds: CGRect
    }

    /// Projects native point coordinates onto the actual capture grid, removing only unrepresented subpixel drift.
    static func pixelFrame(_ frame: CGRect, scale: CGFloat) -> CGRect {
        let minX = (frame.minX * scale).rounded()
        let minY = (frame.minY * scale).rounded()
        let maxX = (frame.maxX * scale).rounded()
        let maxY = (frame.maxY * scale).rounded()
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// Display-normalized Vision region from actual capture-grid rectangles, with no image transform.
    static func visibleRegion(framePixels: CGRect, viewportPixels: CGRect) -> CGRect? {
        guard valid(framePixels), valid(viewportPixels) else { return nil }
        let visible = framePixels.intersection(viewportPixels)
        guard valid(visible) else { return nil }
        return CGRect(
            x: (visible.minX - framePixels.minX) / framePixels.width,
            y: (framePixels.maxY - visible.maxY) / framePixels.height,
            width: visible.width / framePixels.width, height: visible.height / framePixels.height)
    }

    static func reading(_ observations: [Line]) -> String {
        let lines = observations.sorted {
            $0.bounds.midY == $1.bounds.midY
                ? $0.bounds.minX < $1.bounds.minX : $0.bounds.midY > $1.bounds.midY
        }
        var result = ""
        for index in lines.indices {
            let text = words(lines[index].text)
            if index > 0, isContinuation(after: index - 1, in: lines) {
                result.removeLast()
            } else if !result.isEmpty, !text.isEmpty {
                result += " "
            }
            result += text
        }
        return result.lowercased()
    }

    private static func words(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private static func isContinuation(after index: Int, in lines: [Line]) -> Bool {
        let previous = lines[index]
        let next = lines[index + 1]
        let previousText = words(previous.text)
        let nextText = words(next.text)
        guard previousText.last == "-", previousText.dropLast().last?.isLetter == true,
            nextText.first?.isLetter == true, nextText.first?.isLowercase == true,
            lines.allSatisfy({ valid($0.bounds) }), previous.bounds.minY >= next.bounds.maxY
        else { return false }
        return !lines.enumerated().contains { peerIndex, peer in
            guard peerIndex != index, peerIndex != index + 1 else { return false }
            let beforeRightPeer = overlap(previous.bounds, peer.bounds) && peer.bounds.midX > previous.bounds.midX
            let afterLeftPeer = overlap(next.bounds, peer.bounds) && peer.bounds.midX < next.bounds.midX
            return beforeRightPeer || afterLeftPeer
        }
    }

    private static func valid(_ bounds: CGRect) -> Bool {
        // Vision estimates can overhang a crop edge; continuation depends on finite relative row geometry.
        bounds.width > 0 && bounds.height > 0 && bounds.minX.isFinite && bounds.minY.isFinite
            && bounds.maxX.isFinite && bounds.maxY.isFinite
    }

    private static func overlap(_ first: CGRect, _ second: CGRect) -> Bool {
        max(first.minY, second.minY) < min(first.maxY, second.maxY)
    }
}
