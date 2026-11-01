#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication

    /// Native toolbar chrome can replace vector ink. Resolve and rasterize the selected palette ink first.
    enum NativeToolbarInkSymbol {
        @MainActor static func image(
            systemName: String, palette: NativePalette, colorScheme: ColorScheme, displayScale: CGFloat
        ) -> Image {
            let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
            // Bar symbols keep the standard body size. The compact Text still follows Dynamic Type.
            let font = UIFont.preferredFont(
                forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
            let configuration = UIImage.SymbolConfiguration(font: font, scale: .large)
            guard
                let color = UIColor(
                    named: ShellTint.inkAssetName(for: palette), in: VeyrandiTypography.localizationBundle,
                    compatibleWith: traits),
                let symbol = UIImage(systemName: systemName, withConfiguration: configuration)
            else {
                preconditionFailure("The toolbar requires its ink asset and system symbol.")
            }
            let format = UIGraphicsImageRendererFormat()
            format.scale = displayScale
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
