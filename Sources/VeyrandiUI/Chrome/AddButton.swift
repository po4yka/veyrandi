#if os(iOS)
    import SwiftUI

    struct AddButton: View {
        let destination: RootDestination
        var showsWord = true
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
                    VerticalAddPresentation(title: actionTitle, icon: plus, showsWord: showsWord)
                } else {
                    AddLabelPresentation(
                        title: actionTitle, icon: plus, iconOnly: !showsWord || horizontalSizeClass == .regular)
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
                .font(Font.allo(.body, weight: .medium))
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
        let showsWord: Bool
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @Environment(\.toolbarVerticalEdge) private var verticalEdge

        var body: some View {
            AddLabelPresentation(
                title: title, icon: icon,
                iconOnly: !showsWord || verticalEdge != nil || horizontalSizeClass == .regular)
        }
    }
#endif
