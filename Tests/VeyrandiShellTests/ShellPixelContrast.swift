import CoreGraphics

/// Test-only sampling of unchanged, opaque sRGB pixels. No contrast acceptance floor enters classification.
enum ShellPixelContrast {
    struct Reading: Equatable {
        let ratio: Double
        let flatCoreCount: Int
        let backgroundRGB: Int
        let foregroundRGB: Int
        let foregroundGroupCount: Int
    }

    private struct InkGroup {
        var count: Int
        var flatCoreCount: Int
        var worstRGB: Int
        var backgroundRGB: Int
        var ratio: Double
    }

    private typealias TextCanvas = (rgb: Int, value: Double)

    /// The contrast of one line of text on a surface that is not one flat color, such as the veil. The ground is
    /// the median luminance of the crop. The ink is the luminance of the one percent of the pixels that is
    /// farthest from the ground: the core of the glyphs, without their soft edges. A crop with fewer than 200
    /// pixels gives no reading.
    static func inkRatio(rgba: [UInt8]) -> Double? {
        let values = stride(from: 0, to: rgba.count - 3, by: 4).map {
            luminance(Int(rgba[$0]) << 16 | Int(rgba[$0 + 1]) << 8 | Int(rgba[$0 + 2]))
        }
        .sorted()
        guard values.count >= 200 else { return nil }
        let ground = values[values.count / 2]
        let dark = values[values.count / 100], light = values[values.count - 1 - values.count / 100]
        let ink = ground - dark >= light - ground ? dark : light
        return (max(ink, ground) + 0.05) / (min(ink, ground) + 0.05)
    }

    static func read(rgba: [UInt8], width: Int, height: Int) -> Reading? {
        guard width > 0, height > 0, width <= Int.max / height,
            width * height <= Int.max / 4, rgba.count == width * height * 4
        else { return nil }
        var colors: [Int: Int] = [:], borderColors: [Int: Int] = [:]
        for index in stride(from: 0, to: rgba.count, by: 4) where rgba[index + 3] == 255 {
            let rgb = Int(rgba[index]) << 16 | Int(rgba[index + 1]) << 8 | Int(rgba[index + 2])
            colors[rgb, default: 0] += 1
            let pixel = index / 4, pixelX = pixel % width, pixelY = pixel / width
            if pixelX == 0 || pixelY == 0 || pixelX == width - 1 || pixelY == height - 1 {
                borderColors[rgb, default: 0] += 1
            }
        }
        guard let largestBorderCount = borderColors.values.max() else { return nil }
        let canvases = Set(borderColors.filter { $0.value == largestBorderCount }.keys)
        let palette = textCanvases(canvases)
        // A maximum border count supplies at least one canvas, retained by the palette.
        let darkest = palette[0], lightest = palette[palette.count - 1]
        var groups: [Int: InkGroup] = [:]
        for (rgb, count) in colors where !canvases.contains(rgb) {
            let value = luminance(rgb)
            // Separation from any possible canvas retains faint ink near another possible canvas.
            let separation = max(abs(value - darkest.value), abs(value - lightest.value))
            guard separation > 0.05,
                let pair = weakestTextPair(value, canvases: palette)
            else { continue }
            let bin = Int((value * 255).rounded(.down))
            var group =
                groups[bin]
                ?? InkGroup(
                    count: 0, flatCoreCount: 0, worstRGB: rgb, backgroundRGB: pair.rgb, ratio: pair.ratio)
            group.count += count
            group.flatCoreCount = max(group.flatCoreCount, count)
            if pair.ratio < group.ratio || (pair.ratio == group.ratio && rgb > group.worstRGB) {
                group.worstRGB = rgb; group.backgroundRGB = pair.rgb; group.ratio = pair.ratio
            }
            groups[bin] = group
        }
        guard
            let foreground = groups.max(by: { first, second in
                if first.value.count != second.value.count { return first.value.count < second.value.count }
                if first.value.ratio != second.value.ratio { return first.value.ratio > second.value.ratio }
                return first.key < second.key
            })?.value, foreground.flatCoreCount >= 12
        else { return nil }
        return Reading(
            ratio: foreground.ratio, flatCoreCount: foreground.flatCoreCount,
            backgroundRGB: foreground.backgroundRGB, foregroundRGB: foreground.worstRGB,
            foregroundGroupCount: foreground.count)
    }

    private static func textCanvases(_ colors: Set<Int>) -> [TextCanvas] {
        var sorted: [TextCanvas] = colors.map { (rgb: $0, value: luminance($0)) }
        sorted.sort { first, second in
            first.value == second.value ? first.rgb < second.rgb : first.value < second.value
        }
        var unique: [TextCanvas] = []
        // Equal luminance gives equal contrast; preserve the lowest actual RGB for the original tie rule.
        for canvas in sorted where unique.last?.value != canvas.value { unique.append(canvas) }
        return unique
    }

    private static func weakestTextPair(_ ink: Double, canvases: [TextCanvas]) -> (rgb: Int, ratio: Double)? {
        var lower = 0, upper = canvases.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            if canvases[middle].value < ink { lower = middle + 1 } else { upper = middle }
        }
        var neighbors: [TextCanvas] = []
        if lower > 0 { neighbors.append(canvases[lower - 1]) }
        if lower < canvases.count { neighbors.append(canvases[lower]) }
        // Contrast increases away from the ink luminance on either side, so only these neighbors can win.
        return neighbors.map { canvas in
            (rgb: canvas.rgb, ratio: (max(ink, canvas.value) + 0.05) / (min(ink, canvas.value) + 0.05))
        }.min { first, second in
            first.ratio == second.ratio ? first.rgb < second.rgb : first.ratio < second.ratio
        }
    }

    private static func luminance(_ rgb: Int) -> Double {
        let channels = [Double((rgb >> 16) & 255), Double((rgb >> 8) & 255), Double(rgb & 255)].map { component in
            let value = component / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722
    }
}

extension ShellPixelContrast {
    struct GlyphReading: Equatable {
        let ratio: Double
        let supportCount: Int
        let fullCoverageCount: Int
        let flatCoreCount: Int
        let canvasCount: Int
        let foregroundRGB: Int
        let backgroundRGB: Int
        /// Indices address original source pixels, not RGBA bytes.
        let foregroundIndex: Int
        let backgroundIndex: Int
    }

    private struct GlyphSample {
        let rgb: Int
        let pixel: Int
        let value: Double
    }

    private typealias GlyphPair = (ratio: Double, glyph: GlyphSample, canvas: GlyphSample)

    /// Measures supplied physical-pixel coverage only. This does not qualify its native owner or mapping.
    /// All support must fit with its complete neighboring canvas. Partial alpha defines support, not opaque ink.
    static func readGlyph(rgba: [UInt8], width: Int, height: Int, alpha: [UInt8]) -> GlyphReading? {
        guard width > 0, height > 0, width <= Int.max / height,
            width * height <= Int.max / 4, rgba.count == width * height * 4, alpha.count == width * height
        else { return nil }
        let support = alpha.indices.filter { alpha[$0] > 0 }
        guard !support.isEmpty else { return nil }
        var canvas = Set<Int>()
        for pixel in support {
            let pixelX = pixel % width, pixelY = pixel / width
            guard pixelX > 0, pixelY > 0, pixelX < width - 1, pixelY < height - 1,
                rgba[pixel * 4 + 3] == 255
            else { return nil }
            for deltaY in -1...1 {
                for deltaX in -1...1 where deltaX != 0 || deltaY != 0 {
                    let neighbor = pixel + deltaY * width + deltaX
                    if alpha[neighbor] == 0 { canvas.insert(neighbor) }
                }
            }
        }
        let core = support.filter { alpha[$0] == 255 }
        guard let ink = glyphPalette(rgba: rgba, pixels: core), ink.flatCoreCount >= 12,
            let background = glyphPalette(rgba: rgba, pixels: Array(canvas)),
            let worst = worstGlyphPair(ink.samples, background.samples)
        else { return nil }
        return GlyphReading(
            ratio: worst.ratio, supportCount: support.count, fullCoverageCount: core.count,
            flatCoreCount: ink.flatCoreCount, canvasCount: canvas.count,
            foregroundRGB: worst.glyph.rgb, backgroundRGB: worst.canvas.rgb,
            foregroundIndex: worst.glyph.pixel, backgroundIndex: worst.canvas.pixel)
    }

    /// Derives a conservative interior only for the supported public native clip profiles.
    static func clipInterior(bounds: CGRect, radius: Double, curve: String, maskedCorners: Int) -> CGRect? {
        guard !bounds.isNull, !bounds.isInfinite, bounds.minX.isFinite, bounds.minY.isFinite,
            bounds.maxX.isFinite, bounds.maxY.isFinite, bounds.size.width > 0, bounds.size.height > 0,
            radius.isFinite, radius >= 0, radius <= Double(min(bounds.width, bounds.height)) / 2,
            ["circular", "continuous"].contains(curve), (0...15).contains(maskedCorners)
        else { return nil }
        if radius == 0 { return bounds }
        if curve == "circular" { return bounds.insetBy(dx: radius / 2, dy: radius / 2) }
        guard bounds.width == bounds.height, radius == Double(bounds.width) / 2, maskedCorners == 15
        else { return nil }
        // The supported square squircle's edge-midpoint convex hull contains this central half rectangle.
        return bounds.insetBy(dx: bounds.width / 4, dy: bounds.height / 4)
    }

    /// Every support pixel owns its whole physical cell. No alpha threshold or clipping is applied.
    static func supportFits(
        alpha: [UInt8], width: Int, height: Int, scale: Double, safeFrames: [CGRect]
    ) -> Bool {
        guard width > 0, height > 0, width <= Int.max / height, alpha.count == width * height,
            scale.isFinite, scale > 0, !safeFrames.isEmpty,
            safeFrames.allSatisfy({
                !$0.isNull && !$0.isInfinite && $0.minX.isFinite && $0.minY.isFinite
                    && $0.maxX.isFinite && $0.maxY.isFinite && $0.width > 0 && $0.height > 0
            })
        else { return false }
        var found = false
        for pixel in alpha.indices where alpha[pixel] > 0 {
            found = true
            let cell = CGRect(
                x: Double(pixel % width) / scale, y: Double(pixel / width) / scale,
                width: 1 / scale, height: 1 / scale)
            guard safeFrames.allSatisfy({ $0.contains(cell) }) else { return false }
        }
        return found
    }

    private static func glyphPalette(
        rgba: [UInt8], pixels: [Int]
    ) -> (samples: [GlyphSample], flatCoreCount: Int)? {
        var counts: [Int: Int] = [:], first: [Int: Int] = [:]
        for pixel in pixels {
            let index = pixel * 4
            guard rgba[index + 3] == 255 else { return nil }
            let rgb = Int(rgba[index]) << 16 | Int(rgba[index + 1]) << 8 | Int(rgba[index + 2])
            counts[rgb, default: 0] += 1
            first[rgb] = min(first[rgb] ?? pixel, pixel)
        }
        guard let flatCoreCount = counts.values.max() else { return nil }
        let palette: [GlyphSample] = first.map { entry -> GlyphSample in
            let value: Double = luminance(entry.key)
            return GlyphSample(rgb: entry.key, pixel: entry.value, value: value)
        }
        let sorted: [GlyphSample] = palette.sorted { (left: GlyphSample, right: GlyphSample) -> Bool in
            if left.value == right.value { return left.rgb < right.rgb }
            return left.value < right.value
        }
        // Equal luminances give equal contrast; retain the lowest actual RGB and its first source pixel.
        var samples: [GlyphSample] = []
        for sample in sorted where samples.last?.value != sample.value { samples.append(sample) }
        return (samples, flatCoreCount)
    }

    private static func worstGlyphPair(_ ink: [GlyphSample], _ canvas: [GlyphSample]) -> GlyphPair? {
        var best: GlyphPair?
        var neighbor = 0
        for glyph in ink {
            while neighbor + 1 < canvas.count, canvas[neighbor + 1].value <= glyph.value { neighbor += 1 }
            // Contrast increases away from this glyph's luminance, so only the two nearest canvas values can win.
            for index in neighbor...min(neighbor + 1, canvas.count - 1) {
                let background = canvas[index]
                let ratio = (max(glyph.value, background.value) + 0.05) / (min(glyph.value, background.value) + 0.05)
                let candidate: GlyphPair = (ratio, glyph, background)
                let improves =
                    best.map {
                        ratio < $0.ratio
                            || (ratio == $0.ratio
                                && (glyph.rgb, background.rgb, glyph.pixel, background.pixel)
                                    < ($0.glyph.rgb, $0.canvas.rgb, $0.glyph.pixel, $0.canvas.pixel))
                    } ?? true
                if improves { best = candidate }
            }
        }
        return best
    }
}
