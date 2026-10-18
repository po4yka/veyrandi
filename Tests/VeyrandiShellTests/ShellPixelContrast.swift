import Foundation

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
        var worstLuminance: Double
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
        guard let background = backgroundColor(borderColors) else { return nil }
        let backgroundLuminance = luminance(background)
        var groups: [Int: InkGroup] = [:]
        for (rgb, count) in colors {
            let value = luminance(rgb)
            guard value < backgroundLuminance - 0.05 else { continue }
            let bin = Int((value * 255).rounded(.down))
            var group = groups[bin] ?? InkGroup(count: 0, flatCoreCount: 0, worstRGB: rgb, worstLuminance: value)
            group.count += count
            group.flatCoreCount = max(group.flatCoreCount, count)
            if value > group.worstLuminance || (value == group.worstLuminance && rgb > group.worstRGB) {
                group.worstRGB = rgb; group.worstLuminance = value
            }
            groups[bin] = group
        }
        guard
            let foreground = groups.max(by: { first, second in
                if first.value.count != second.value.count { return first.value.count < second.value.count }
                if first.value.worstLuminance != second.value.worstLuminance {
                    return first.value.worstLuminance < second.value.worstLuminance
                }
                return first.key < second.key
            })?.value, foreground.flatCoreCount >= 12
        else { return nil }
        return Reading(
            ratio: (backgroundLuminance + 0.05) / (foreground.worstLuminance + 0.05),
            flatCoreCount: foreground.flatCoreCount, backgroundRGB: background,
            foregroundRGB: foreground.worstRGB, foregroundGroupCount: foreground.count)
    }

    /// Diagnostic geometry of the same sampled core; never use this mask to remove contrast input pixels.
    static func corePixels(rgba: [UInt8], width: Int, height: Int) -> [Bool]? {
        guard let reading = read(rgba: rgba, width: width, height: height) else { return nil }
        let backgroundLuminance = luminance(reading.backgroundRGB)
        let selectedBin = Int((luminance(reading.foregroundRGB) * 255).rounded(.down))
        return stride(from: 0, to: rgba.count, by: 4).map { index in
            guard rgba[index + 3] == 255 else { return false }
            let rgb = Int(rgba[index]) << 16 | Int(rgba[index + 1]) << 8 | Int(rgba[index + 2])
            let value = luminance(rgb)
            return value < backgroundLuminance - 0.05 && Int((value * 255).rounded(.down)) == selectedBin
        }
    }

    private static func backgroundColor(_ colors: [Int: Int]) -> Int? {
        // The crop border supplies the actual background. A tied darker color gives the lower contrast.
        colors.max { first, second in
            if first.value != second.value { return first.value < second.value }
            let firstLuminance = luminance(first.key), secondLuminance = luminance(second.key)
            if firstLuminance != secondLuminance { return firstLuminance > secondLuminance }
            return first.key > second.key
        }?.key
    }

    private static func luminance(_ rgb: Int) -> Double {
        let channels = [Double((rgb >> 16) & 255), Double((rgb >> 8) & 255), Double(rgb & 255)].map { component in
            let value = component / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722
    }
}
