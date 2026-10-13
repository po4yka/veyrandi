import Foundation
import Testing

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

/// A color set appearance: the luminosity and the contrast level.
private struct Appearance: CustomTestStringConvertible, Sendable {
    let dark: Bool
    let highContrast: Bool
    /// The mode key of the color token source.
    var mode: String { highContrast ? (dark ? "icd" : "icl") : (dark ? "dark" : "light") }
    var testDescription: String { mode }
    static let all = [false, true].flatMap { high in [false, true].map { Appearance(dark: $0, highContrast: high) } }
}

private let repository = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardized

/// The color set is read as JSON because the compiled asset does not exist on the host.
private func color(_ assetName: String, _ appearance: Appearance) throws -> RGB {
    let url = repository.appending(path: "Sources/VeyrandiUI/Resources/Colors.xcassets")
        .appending(path: "\(assetName).colorset/Contents.json")
    let set = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    let entries = try #require(set["colors"] as? [[String: Any]])
    #expect(entries.count == 4)
    let entry = try #require(
        entries.first { entry in
            let values = (entry["appearances"] as? [[String: String]] ?? []).compactMap { $0["value"] }
            return values.contains("dark") == appearance.dark && values.contains("high") == appearance.highContrast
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

/// The expected value from the color token source (docs/design/color-tokens.json), default palette.
private func token(_ role: String, _ appearance: Appearance) throws -> RGB {
    let url = repository.appending(path: "docs/design/color-tokens.json")
    let source = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    let id = try #require(source["defaultPalette"] as? String)
    let palettes = try #require(source["palettes"] as? [String: [String: Any]])
    let values = try #require(palettes[id]?[role] as? [String: String])
    let hex = try #require(values[appearance.mode])
    let number = try #require(Int(hex.dropFirst(), radix: 16))
    return RGB(red: Double(number >> 16 & 0xFF), green: Double(number >> 8 & 0xFF), blue: Double(number & 0xFF))
}

@Suite("Shell tint")
struct ShellTintTests {
    @Test("The tint equals the default palette tint of the token source", arguments: Appearance.all)
    fileprivate func tint(appearance: Appearance) throws {
        #expect(try color(ShellTint.assetName, appearance) == token("tint", appearance))
    }

    @Test("The ink on the tint equals the default palette on-tint of the token source", arguments: Appearance.all)
    fileprivate func ink(appearance: Appearance) throws {
        #expect(try color(ShellTint.inkAssetName, appearance) == token("onTint", appearance))
    }

    @Test("The ink on the tint has 4.5 to 1, and 7 to 1 with Increase Contrast", arguments: Appearance.all)
    fileprivate func inkContrast(appearance: Appearance) throws {
        let tint = try color(ShellTint.assetName, appearance)
        let ink = try color(ShellTint.inkAssetName, appearance)
        #expect(ink.contrast(with: tint) >= (appearance.highContrast ? 7 : 4.5))
    }
}

#if canImport(UIKit)
    import UIKit

    extension ShellTintTests {
        /// Runs in the iOS unit lane. The compiled colors must equal the color sets for all four appearances.
        @MainActor
        @Test(
            "The compiled colors match the color sets",
            arguments: [ShellTint.assetName, ShellTint.inkAssetName], Appearance.all)
        fileprivate func compiledColor(assetName: String, appearance: Appearance) throws {
            let traits = UITraitCollection { traits in
                traits.userInterfaceStyle = appearance.dark ? .dark : .light
                traits.accessibilityContrast = appearance.highContrast ? .high : .normal
            }
            let named = try #require(
                UIColor(named: assetName, in: VeyrandiTypography.localizationBundle, compatibleWith: traits))
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            #expect(named.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha))

            let expected = try color(assetName, appearance)
            #expect(abs(red * 255 - expected.red) < 1)
            #expect(abs(green * 255 - expected.green) < 1)
            #expect(abs(blue * 255 - expected.blue) < 1)
            #expect(alpha == 1)
        }
    }
#endif
