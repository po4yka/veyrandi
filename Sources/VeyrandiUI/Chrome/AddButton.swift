#if os(iOS)
    import SwiftUI
    import UIKit

    /// The Add control of the root toolbar: a tinted button with the plus symbol and the text label.
    ///
    /// Compact horizontal bars use the symbol and text. Regular width and vertical bars use the symbol only.
    /// The semantic label keeps the localized title and approved image available to the native toolbar.
    /// With the top tab bar of an iPad, the labeled button (74 points) does not fit beside the centered tab bar, and
    /// the system moves it into an overflow menu that is named "More", like the More menu of the shell. The symbol
    /// uses less space. RootToolbar also distributes controls between both edges at regular width.
    struct AddButton: View {
        let destination: RootDestination
        @Environment(ShellState.self) private var state
        @Environment(\.nativePalette) private var palette
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale

        var body: some View {
            Button {
                state.present(.add, from: "shell.toolbar.add")
            } label: {
                if #available(iOS 27.1, *) {
                    actionLabel.labelStyle(VerticalAddLabelStyle())
                } else {
                    actionLabel.labelStyle(AddLabelStyle(iconOnly: horizontalSizeClass == .regular))
                }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel(Text.shell("Add"))
            .accessibilityIdentifier("shell.toolbar.add")
            .returnSheetFocus(destination: destination, origin: "shell.toolbar.add")
        }

        private var ink: Color {
            ShellTint.ink(for: palette)
        }

        private var actionLabel: some View {
            Label {
                Text.shell("Add")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(ink)
            } icon: {
                plus
            }
        }

        /// The native toolbar replaces vector symbol colors even for an original image. Resolve the selected ink
        /// on each appearance update and rasterize the system symbol before the toolbar takes its image.
        private var plus: Image {
            let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
            // Bar symbols keep the standard body size. The compact Text still follows Dynamic Type.
            let font = UIFont.preferredFont(
                forTextStyle: .body, compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
            let configuration = UIImage.SymbolConfiguration(font: font, scale: .large)
            guard
                let color = UIColor(
                    named: ShellTint.inkAssetName(for: palette), in: VeyrandiTypography.localizationBundle,
                    compatibleWith: traits),
                let symbol = UIImage(systemName: "plus", withConfiguration: configuration)
            else {
                preconditionFailure("The Add button requires its ink asset and the system plus symbol.")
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

    private struct AddLabelStyle: LabelStyle {
        let iconOnly: Bool

        func makeBody(configuration: Configuration) -> some View {
            if iconOnly {
                configuration.icon
            } else {
                HStack {
                    configuration.icon
                    configuration.title
                }
            }
        }
    }

    @available(iOS 27.1, *)
    private struct VerticalAddLabelStyle: LabelStyle {
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.toolbarVerticalEdge) private var verticalEdge

        func makeBody(configuration: Configuration) -> some View {
            Label(configuration)
                .labelStyle(AddLabelStyle(iconOnly: verticalEdge != nil || horizontalSizeClass == .regular))
        }
    }
#endif
