import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiUI

/// The sRGB channels of a color, each in 0...255.
private struct RGB: Equatable {
    let red: Double
    let green: Double
    let blue: Double

    /// The WCAG 2 relative luminance.
    var luminance: Double {
        func linear(_ channel: Double) -> Double {
            let value = channel / 255
            return value <= 0.039_28 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// The WCAG 2 contrast ratio against another color.
    func contrast(with other: RGB) -> Double {
        let lighter = max(luminance, other.luminance)
        let darker = min(luminance, other.luminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}

/// The color set is read as JSON because the compiled asset does not exist on the host.
private func color(_ assetName: String, dark: Bool) throws -> RGB {
    let url = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../Sources/VeyrandiUI/Resources/Colors.xcassets")
        .appending(path: "\(assetName).colorset/Contents.json").standardized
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
    @Test(
        "Every selected palette supports bold primary labels and control glyphs", arguments: NativePalette.allCases,
        [false, true])
    func boldControlContrast(palette: NativePalette, dark: Bool) throws {
        let tint = try color(ShellTint.assetName(for: palette), dark: dark)
        let ink = try color(ShellTint.inkAssetName(for: palette), dark: dark)
        #expect(ink.contrast(with: tint) >= 3)
    }

    @Test("The light tint is Harbor, #1F6F7F")
    func lightTint() throws {
        #expect(try color(ShellTint.assetName(for: .harbor), dark: false) == RGB(red: 0x1F, green: 0x6F, blue: 0x7F))
    }

    @Test("The dark tint is Harbor dark, #4FB0BF")
    func darkTint() throws {
        #expect(try color(ShellTint.assetName(for: .harbor), dark: true) == RGB(red: 0x4F, green: 0xB0, blue: 0xBF))
    }

    @Test("The ink on the tint is white in light and Harbor ink #062A30 in dark")
    func ink() throws {
        #expect(try color(ShellTint.inkAssetName(for: .harbor), dark: false) == RGB(red: 0xFF, green: 0xFF, blue: 0xFF))
        #expect(try color(ShellTint.inkAssetName(for: .harbor), dark: true) == RGB(red: 0x06, green: 0x2A, blue: 0x30))
    }

    @Test("The ink on the tint has a contrast of at least 4.5 to 1", arguments: [false, true])
    func inkContrast(dark: Bool) throws {
        let tint = try color(ShellTint.assetName(for: .harbor), dark: dark)
        let ink = try color(ShellTint.inkAssetName(for: .harbor), dark: dark)
        #expect(ink.contrast(with: tint) >= 4.5)
    }
}

#if canImport(UIKit)
    import UIKit

    extension ShellTintTests {
        /// Runs in the iOS unit lane. The compiled colors must equal the color sets for both appearances.
        @MainActor
        @Test(
            "The compiled colors match the color sets",
            arguments: NativePalette.allCases.flatMap {
                [ShellTint.assetName(for: $0), ShellTint.inkAssetName(for: $0)]
            },
            [false, true])
        func compiledColor(assetName: String, dark: Bool) throws {
            let traits = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
            let named = try #require(
                UIColor(named: assetName, in: VeyrandiTypography.localizationBundle, compatibleWith: traits))
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            #expect(named.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha))

            let expected = try color(assetName, dark: dark)
            #expect(abs(red * 255 - expected.red) < 1)
            #expect(abs(green * 255 - expected.green) < 1)
            #expect(abs(blue * 255 - expected.blue) < 1)
            #expect(alpha == 1)
        }
    }
#endif
