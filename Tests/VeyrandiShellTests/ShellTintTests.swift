import Foundation
import Testing

@testable import VeyrandiUI

/// The sRGB channels of a color, each in 0...255.
private struct RGB: Equatable {
    let red: Double
    let green: Double
    let blue: Double

    /// The HSB hue in degrees. A gray has no hue and reads 0.
    var hue: Double {
        let high = max(red, green, blue)
        let delta = high - min(red, green, blue)
        guard delta > 0 else { return 0 }
        let sextant =
            switch high {
            case red: (green - blue) / delta
            case green: (blue - red) / delta + 2
            default: (red - green) / delta + 4
            }
        return (sextant * 60 + 360).truncatingRemainder(dividingBy: 360)
    }

    /// The HSB brightness in 0...1.
    var brightness: Double { max(red, green, blue) / 255 }
}

/// The color set is read as JSON because the compiled asset does not exist on the host.
private func tint(dark: Bool) throws -> RGB {
    let url = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../Sources/VeyrandiUI/Resources/Colors.xcassets")
        .appending(path: "\(ShellTint.assetName).colorset/Contents.json").standardized
    let set = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    let entries = try #require(set["colors"] as? [[String: Any]])
    #expect(entries.count == 2)
    let entry = try #require(
        entries.first { entry in
            let appearances = entry["appearances"] as? [[String: String]] ?? []
            return appearances.contains { $0["value"] == "dark" } == dark
        })
    let color = try #require(entry["color"] as? [String: Any])
    #expect(color["color-space"] as? String == "srgb")
    let components = try #require(color["components"] as? [String: String])
    #expect(components["alpha"] == "1.000")
    func channel(_ name: String) throws -> Double {
        let text = try #require(components[name])
        #expect(text.hasPrefix("0x"))
        return Double(try #require(Int(text.dropFirst(2), radix: 16)))
    }
    return RGB(red: try channel("red"), green: try channel("green"), blue: try channel("blue"))
}

@Suite("Shell tint")
struct ShellTintTests {
    @Test("The light tint is Lagoon deep, #4358D8")
    func lightTint() throws {
        #expect(try tint(dark: false) == RGB(red: 0x43, green: 0x58, blue: 0xD8))
    }

    @Test("The dark tint keeps the hue of the light tint within two degrees and is brighter")
    func darkTint() throws {
        let light = try tint(dark: false)
        let dark = try tint(dark: true)
        #expect(abs(dark.hue - light.hue) <= 2)
        #expect(dark.brightness > light.brightness)
    }
}

#if canImport(UIKit)
    import UIKit

    extension ShellTintTests {
        /// Runs in the iOS unit lane. The compiled color must equal the color set for both appearances.
        @MainActor
        @Test("The compiled color matches the color set", arguments: [false, true])
        func compiledColor(dark: Bool) throws {
            let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
            let named = try #require(
                UIColor(named: ShellTint.assetName, in: VeyrandiTypography.localizationBundle, compatibleWith: traits))
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            #expect(named.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha))

            let expected = try tint(dark: dark)
            #expect(abs(red * 255 - expected.red) < 1)
            #expect(abs(green * 255 - expected.green) < 1)
            #expect(abs(blue * 255 - expected.blue) < 1)
            #expect(alpha == 1)
        }
    }
#endif
