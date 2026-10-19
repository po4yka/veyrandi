import CoreGraphics
import ImageIO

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

    /// Maps a display-normalized Vision region into an inward crop on the original oriented raster.
    static func recognitionCrop(
        region: CGRect, rasterSize: CGSize, orientation: CGImagePropertyOrientation
    ) -> CGRect? {
        guard valid(region), CGRect(x: 0, y: 0, width: 1, height: 1).contains(region),
            rasterSize.width.isFinite, rasterSize.height.isFinite, rasterSize.width > 0, rasterSize.height > 0
        else { return nil }
        let display = CGRect(x: region.minX, y: 1 - region.maxY, width: region.width, height: region.height)
        guard let raw = rawRasterRegion(display, orientation: orientation) else { return nil }
        let left = (raw.minX * rasterSize.width).rounded(.up)
        let top = (raw.minY * rasterSize.height).rounded(.up)
        let right = (raw.maxX * rasterSize.width).rounded(.down)
        let bottom = (raw.maxY * rasterSize.height).rounded(.down)
        let crop = CGRect(x: left, y: top, width: right - left, height: bottom - top)
        guard right > left, bottom > top, valid(crop),
            CGRect(origin: .zero, size: rasterSize).contains(crop)
        else { return nil }
        return crop
    }

    private static func rawRasterRegion(_ display: CGRect, orientation: CGImagePropertyOrientation) -> CGRect? {
        switch orientation {
        case .up: return display
        case .down:
            return .init(x: 1 - display.maxX, y: 1 - display.maxY, width: display.width, height: display.height)
        case .left:
            return .init(x: 1 - display.maxY, y: display.minX, width: display.height, height: display.width)
        case .right:
            return .init(x: display.minY, y: 1 - display.maxX, width: display.height, height: display.width)
        case .upMirrored:
            return .init(x: 1 - display.maxX, y: display.minY, width: display.width, height: display.height)
        case .downMirrored:
            return .init(x: display.minX, y: 1 - display.maxY, width: display.width, height: display.height)
        case .leftMirrored:
            return .init(x: display.minY, y: display.minX, width: display.height, height: display.width)
        case .rightMirrored:
            return .init(x: 1 - display.maxY, y: 1 - display.maxX, width: display.height, height: display.width)
        @unknown default: return nil
        }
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
