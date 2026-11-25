import CoreGraphics
import Foundation
import ImageIO

/// Test-only native OCR geometry and reading. Phrase normalization never takes the expected phrase.
enum ShellTextReading {
    struct Line: Sendable {
        let text: String
        let bounds: CGRect
    }

    /// Selects one complete original token without changing the observed text or its native string indices.
    /// The text with no space after a comma. Vision can leave out that space on a translucent surface. Each
    /// other character and each other space stays in a comparison, so a truncated or changed value is not equal.
    static func commaSpacing(_ text: String) -> String {
        text.replacingOccurrences(of: ", ", with: ",")
    }

    static func exactAmountRange(_ expected: String, in actual: String) -> Range<String.Index>? {
        guard !expected.isEmpty, let range = actual.range(of: expected),
            actual.range(of: expected, range: range.upperBound..<actual.endIndex) == nil
        else { return nil }
        let prefix = actual[..<range.lowerBound], suffix = actual[range.upperBound...]
        guard prefix.last?.isLetter != true, prefix.last?.isNumber != true,
            suffix.first?.isLetter != true, suffix.first?.isNumber != true
        else { return nil }
        if financialToken(expected), !completeFinancialBoundary(prefix: prefix, suffix: suffix) { return nil }
        return range
    }

    private static let currencyCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))

    private static func financialToken(_ text: String) -> Bool {
        if text.contains(where: currencySymbol) { return true }
        var number = text[...]
        if let first = number.first, "+−-".contains(first) { number = number.dropFirst() }
        let precedingCode = number.prefix(while: \.isLetter)
        if !precedingCode.isEmpty {
            guard currencyCodes.contains(String(precedingCode)) else { return false }
            number = number.dropFirst(precedingCode.count).drop(while: \.isWhitespace)
            if let first = number.first, "+−-".contains(first) { number = number.dropFirst() }
        } else {
            let followingCode = number.reversed().prefix(while: \.isLetter)
            if !followingCode.isEmpty {
                guard currencyCodes.contains(String(followingCode.reversed())) else { return false }
                number = number.dropLast(followingCode.count)
                while number.last?.isWhitespace == true { number = number.dropLast() }
            }
        }
        if let last = number.last, "%‰".contains(last) { number = number.dropLast() }
        return number.contains(where: \.isNumber)
            && number.allSatisfy { $0.isNumber || $0.isWhitespace || ".,".contains($0) }
    }

    private static func completeFinancialBoundary(prefix: Substring, suffix: Substring) -> Bool {
        let before = prefix.reversed().drop(while: \.isWhitespace)
        let after = suffix.drop(while: \.isWhitespace)
        // Grouping spaces do not detach adjacent digits from the original financial token.
        for character in [before.first, after.first].compactMap({ $0 }) {
            if character.isNumber || "+−-–—%‰".contains(character) || currencySymbol(character) { return false }
        }
        if let separator = prefix.last, ".,/".contains(separator), prefix.dropLast().last?.isNumber == true {
            return false
        }
        if let separator = suffix.first, ".,/".contains(separator), suffix.dropFirst().first?.isNumber == true {
            return false
        }
        // Inspect actual adjacent qualifiers; never translate a code or symbol into the expected currency.
        let precedingCode = String(before.prefix(while: \.isLetter).reversed())
        let followingCode = String(after.prefix(while: \.isLetter))
        return !currencyCodes.contains(precedingCode) && !currencyCodes.contains(followingCode)
    }

    private static func currencySymbol(_ character: Character) -> Bool {
        character.unicodeScalars.contains { $0.properties.generalCategory == .currencySymbol }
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

    /// Encloses every observed text region on the original raster with a margin that follows the observed line
    /// height; no words select or change this crop.
    static func observedTextCrop(
        _ observations: [CGRect], rasterSize: CGSize, orientation: CGImagePropertyOrientation
    ) -> CGRect? {
        guard !observations.isEmpty,
            observations.allSatisfy({ valid($0) && $0.size.width > 0 && $0.size.height > 0 }),
            rasterSize.width.isFinite, rasterSize.height.isFinite,
            rasterSize.width > 0, rasterSize.height > 0
        else { return nil }
        let union = observations.reduce(CGRect.null) { $0.union($1) }
            .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard valid(union) else { return nil }
        let display = CGRect(x: union.minX, y: 1 - union.maxY, width: union.width, height: union.height)
        guard let raw = rawRasterRegion(display, orientation: orientation) else { return nil }
        // Vision drops an edge glyph when the crop ends two pixels past the text ("Cancel" read as "Cance"), so the
        // margin is half of the smallest observed line height in original pixels, and at least two pixels.
        let rotated = [.left, .right, .leftMirrored, .rightMirrored].contains(orientation)
        let lineHeight = (observations.map(\.height).min() ?? 0) * (rotated ? rasterSize.width : rasterSize.height)
        let margin = max(2, (lineHeight / 2).rounded(.up))
        let left = max(0, (raw.minX * rasterSize.width).rounded(.down) - margin)
        let top = max(0, (raw.minY * rasterSize.height).rounded(.down) - margin)
        let right = min(rasterSize.width, (raw.maxX * rasterSize.width).rounded(.up) + margin)
        let bottom = min(rasterSize.height, (raw.maxY * rasterSize.height).rounded(.up) + margin)
        guard right > left, bottom > top else { return nil }
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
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

    /// Integral raw pixels wholly inside a lower-left, display-normalized region. No raster transform is applied.
    static func nativePixelCrop(
        region: CGRect, width: Int, height: Int, orientation: CGImagePropertyOrientation
    ) -> CGRect? {
        guard width > 0, height > 0, valid(region), region.minX >= 0, region.minY >= 0,
            region.maxX <= 1, region.maxY <= 1
        else { return nil }
        let rawWidth = CGFloat(width), rawHeight = CGFloat(height)
        let quarterTurn = orientation == .left || orientation == .right
        let displayWidth = quarterTurn ? rawHeight : rawWidth
        let displayHeight = quarterTurn ? rawWidth : rawHeight
        let left = (region.minX * displayWidth).rounded(.up)
        let top = ((1 - region.maxY) * displayHeight).rounded(.up)
        let right = (region.maxX * displayWidth).rounded(.down)
        let bottom = ((1 - region.minY) * displayHeight).rounded(.down)
        let display = CGRect(x: left, y: top, width: right - left, height: bottom - top)
        guard valid(display) else { return nil }
        let raw: CGRect
        switch orientation {
        case .up:
            raw = display
        case .down:
            raw = CGRect(x: rawWidth - right, y: rawHeight - bottom, width: display.width, height: display.height)
        case .right:
            raw = CGRect(x: top, y: rawHeight - right, width: display.height, height: display.width)
        case .left:
            raw = CGRect(x: rawWidth - bottom, y: left, width: display.height, height: display.width)
        default:
            return nil
        }
        guard valid(raw), CGRect(x: 0, y: 0, width: rawWidth, height: rawHeight).contains(raw) else { return nil }
        return raw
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
