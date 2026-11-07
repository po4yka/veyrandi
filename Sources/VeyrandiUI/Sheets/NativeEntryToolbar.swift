#if os(iOS)
    import SwiftUI

    /// The entry form actions. Cancel and Choose method ask before they leave the draft.
    struct NativeEntryToolbar: ToolbarContent {
        let entry: NativeEntrySession
        let close: () -> Void
        /// True returns to the method chooser; false closes the sheet.
        let askToLeave: (_ returningToChooser: Bool) -> Void

        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale
        @Environment(\.colorSchemeContrast) private var contrast

        @ToolbarContentBuilder var body: some ToolbarContent {
            if entry.saved {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        close()
                    } label: {
                        Label {
                            Text.shell("Done")
                        } icon: {
                            Image(systemName: "checkmark")
                        }
                    }
                    .accessibilityIdentifier("native.entry.done")
                }
            } else {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        askToLeave(false)
                    } label: {
                        Label {
                            Text.shell("Cancel")
                        } icon: {
                            Image(systemName: "xmark")
                        }
                    }
                    .disabled(entry.busy).accessibilityIdentifier("native.entry.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        askToLeave(true)
                    } label: {
                        Label {
                            Text.shell("Choose method")
                        } icon: {
                            NativeToolbarInkSymbol.image(
                                systemName: "square.grid.2x2", palette: palette,
                                colorScheme: colorScheme, contrast: contrast, displayScale: displayScale)
                        }
                    }
                    .disabled(entry.busy)
                }
            }
        }
    }
#endif
