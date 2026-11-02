#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication

    /// Native toolbar chrome can replace vector ink. Resolve and rasterize the selected palette ink first.
    enum NativeToolbarInkSymbol {
        private struct Key: Hashable {
            let systemName: String
            let palette: NativePalette
            let dark: Bool
            let increased: Bool
            let displayScale: CGFloat
        }
        /// Body evaluations reuse the raster; the key holds every input of the render.
        @MainActor private static var cache: [Key: Image] = [:]

        @MainActor static func image(
            systemName: String, palette: NativePalette, colorScheme: ColorScheme, contrast: ColorSchemeContrast,
            displayScale: CGFloat
        ) -> Image {
            let key = Key(
                systemName: systemName, palette: palette, dark: colorScheme == .dark, increased: contrast == .increased,
                displayScale: displayScale)
            if let image = cache[key] { return image }
            let image = render(key)
            cache[key] = image
            return image
        }

        @MainActor private static func render(_ key: Key) -> Image {
            // The contrast trait selects the Increase Contrast variant of the ink asset.
            let traits = UITraitCollection { traits in
                traits.userInterfaceStyle = key.dark ? .dark : .light
                traits.accessibilityContrast = key.increased ? .high : .normal
            }
            // Bar symbols keep the standard body size. The compact Text still follows Dynamic Type.
            let font = UIFont.preferredFont(
                forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
            let configuration = UIImage.SymbolConfiguration(font: font, scale: .large)
            guard
                let color = UIColor(
                    named: ShellTint.inkAssetName(for: key.palette), in: VeyrandiTypography.localizationBundle,
                    compatibleWith: traits),
                let symbol = UIImage(systemName: key.systemName, withConfiguration: configuration)
            else {
                preconditionFailure("The toolbar requires its ink asset and system symbol.")
            }
            let format = UIGraphicsImageRendererFormat()
            format.scale = key.displayScale
            format.preferredRange = .standard
            let renderer = UIGraphicsImageRenderer(size: symbol.size, format: format)
            let image = renderer.image { _ in
                symbol.withTintColor(color.resolvedColor(with: traits), renderingMode: .alwaysOriginal)
                    .draw(at: .zero)
            }
            return Image(uiImage: image.withRenderingMode(.alwaysOriginal)).renderingMode(.original)
        }
    }
#endif
