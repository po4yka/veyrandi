import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPresentation

@testable import VeyrandiUI

private struct RGB: Equatable {
    let red: Double
    let green: Double
    let blue: Double

    var luminance: Double {
        func linear(_ channel: Double) -> Double {
            let value = channel / 255
            return value <= 0.039_28 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    func contrast(with other: RGB) -> Double {
        let lighter = max(luminance, other.luminance)
        let darker = min(luminance, other.luminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}

private struct Appearance: CustomTestStringConvertible, Sendable {
    let dark: Bool
    let highContrast: Bool
    var mode: String { highContrast ? (dark ? "icd" : "icl") : (dark ? "dark" : "light") }
    var testDescription: String { mode }
    static let all = [false, true].flatMap { high in [false, true].map { Appearance(dark: $0, highContrast: high) } }
}

private let repository = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardized

private func color(_ assetName: String, _ appearance: Appearance) throws -> RGB {
    let url = repository.appending(path: "Sources/VeyrandiPresentation/Resources/Colors.xcassets")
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

private func tokenSource() throws -> [String: Any] {
    let url = repository.appending(path: "docs/design/color-tokens.json")
    return try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
}

private func tokenPaletteIDs() throws -> [String] {
    let text = try String(contentsOf: repository.appending(path: "docs/design/color-tokens.json"), encoding: .utf8)
    let palettes = try #require(try tokenSource()["palettes"] as? [String: Any])
    return try palettes.keys.map { id in (id, try #require(text.range(of: "\n    \"\(id)\": {")).lowerBound) }
        .sorted { $0.1 < $1.1 }.map(\.0)
}

private func token(_ palette: NativePalette, _ role: String, _ appearance: Appearance) throws -> RGB {
    let palettes = try #require(try tokenSource()["palettes"] as? [String: [String: Any]])
    let values = try #require(palettes[palette.rawValue]?[role] as? [String: String])
    let hex = try #require(values[appearance.mode])
    let number = try #require(Int(hex.dropFirst(), radix: 16))
    return RGB(red: Double(number >> 16 & 0xFF), green: Double(number >> 8 & 0xFF), blue: Double(number & 0xFF))
}

@Suite("Shell tint")
struct ShellTintTests {
    @Test("The native palettes and their default are the palettes of the token source")
    func palettesFollowTheTokenSource() throws {
        #expect(NativePalette.allCases.map(\.rawValue) == (try tokenPaletteIDs()))
        #expect(NativeAppearancePreferences().palette.rawValue == (try tokenSource()["defaultPalette"] as? String))
    }

    @Test("The default palette keeps the plain shell color set names")
    func defaultNames() throws {
        let id = try #require(try tokenSource()["defaultPalette"] as? String)
        let palette = try #require(NativePalette(rawValue: id))
        #expect(ShellTint.assetName(for: palette) == "ShellTint")
        #expect(ShellTint.inkAssetName(for: palette) == "ShellTintInk")
        #expect(ShellTint.markAssetName(for: palette) == "ShellMark")
        #expect(ShellTint.solidAssetName(for: palette) == "ShellSolid")
    }

    @Test(
        "Each palette role equals the token source", arguments: NativePalette.allCases, Appearance.all)
    fileprivate func valuesFollowTheTokenSource(palette: NativePalette, appearance: Appearance) throws {
        #expect(try color(ShellTint.assetName(for: palette), appearance) == token(palette, "tint", appearance))
        #expect(try color(ShellTint.inkAssetName(for: palette), appearance) == token(palette, "onTint", appearance))
        #expect(try color(ShellTint.markAssetName(for: palette), appearance) == token(palette, "mark", appearance))
        #expect(try color(ShellTint.solidAssetName(for: palette), appearance) == token(palette, "solid", appearance))
    }

    @Test(
        "The ink on the tint has 4.5 to 1, and 7 to 1 with Increase Contrast", arguments: NativePalette.allCases,
        Appearance.all)
    fileprivate func inkContrast(palette: NativePalette, appearance: Appearance) throws {
        let tint = try color(ShellTint.assetName(for: palette), appearance)
        let ink = try color(ShellTint.inkAssetName(for: palette), appearance)
        #expect(ink.contrast(with: tint) >= (appearance.highContrast ? 7 : 4.5))
    }
}

#if canImport(UIKit)
    import SwiftUI
    import UIKit

    extension ShellTintTests {
        @MainActor
        @Test(
            "The compiled colors match the color sets",
            arguments: NativePalette.allCases.flatMap {
                [
                    ShellTint.assetName(for: $0), ShellTint.inkAssetName(for: $0),
                    ShellTint.markAssetName(for: $0), ShellTint.solidAssetName(for: $0),
                ]
            }, Appearance.all)
        fileprivate func compiledColor(assetName: String, appearance: Appearance) throws {
            let traits = UITraitCollection { traits in
                traits.userInterfaceStyle = appearance.dark ? .dark : .light
                traits.accessibilityContrast = appearance.highContrast ? .high : .normal
            }
            let named = try #require(
                UIColor(named: assetName, in: Bundle.presentation, compatibleWith: traits))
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

        @MainActor
        @Test(
            "The white label of a selected row in the dark sidebar has 4.5 to 1", arguments: NativePalette.allCases,
            [false, true])
        func darkSidebarSelection(palette: NativePalette, highContrast: Bool) throws {
            let traits = UITraitCollection { traits in
                traits.userInterfaceStyle = .dark
                traits.accessibilityContrast = highContrast ? .high : .normal
            }
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            let fill = UIColor(ShellTint.darkSidebar(for: palette)).resolvedColor(with: traits)
            #expect(fill.getRed(&red, green: &green, blue: &blue, alpha: nil))
            let white = RGB(red: 255, green: 255, blue: 255)
            #expect(white.contrast(with: RGB(red: red * 255, green: green * 255, blue: blue * 255)) >= 4.5)
        }
    }
#endif
