#if os(iOS)
    import SwiftUI

    /// The Add control of the root toolbar: a tinted button with the plus symbol and the text label.
    ///
    /// Compact horizontal bars use the symbol and text. Regular width and vertical bars use the symbol only.
    /// Icon-only bars keep the localized title and approved image in a native semantic label.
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
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            Button {
                state.present(.add, from: "shell.toolbar.add")
            } label: {
                if #available(iOS 27.1, *) {
                    VerticalAddPresentation(title: actionTitle, icon: plus)
                } else {
                    AddLabelPresentation(title: actionTitle, icon: plus, iconOnly: horizontalSizeClass == .regular)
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

        private var actionTitle: some View {
            Text.shell("Add")
                .font(.headline.weight(.bold))
                .foregroundStyle(ink)
        }

        private var plus: Image {
            NativeToolbarInkSymbol.image(
                systemName: "plus", palette: palette, colorScheme: colorScheme, contrast: contrast,
                displayScale: displayScale)
        }

    }

    private struct AddLabelPresentation<Title: View>: View {
        let title: Title
        let icon: Image
        let iconOnly: Bool

        var body: some View {
            if iconOnly {
                Label {
                    title
                } icon: {
                    icon
                }
                .labelStyle(.iconOnly)
            } else {
                HStack {
                    icon
                    title
                }
            }
        }
    }

    @available(iOS 27.1, *)
    private struct VerticalAddPresentation<Title: View>: View {
        let title: Title
        let icon: Image
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.toolbarVerticalEdge) private var verticalEdge

        var body: some View {
            AddLabelPresentation(
                title: title, icon: icon, iconOnly: verticalEdge != nil || horizontalSizeClass == .regular)
        }
    }
#endif
