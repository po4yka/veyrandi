#if os(iOS)
    import SwiftUI

    /// The Add control of the root toolbar: a tinted button with the plus symbol and the text label.
    ///
    /// The system toolbar draws only the symbol for a `Label`, so the compact width uses a stack of the symbol and the
    /// text. At regular width (an iPad) the button shows the symbol only and keeps "Add" as its accessibility label.
    /// With the top tab bar of an iPad, the labeled button (74 points) does not fit beside the centered tab bar, and
    /// the system moves it into an overflow menu that is named "More", like the More menu of the shell. The symbol
    /// uses less space. RootToolbar also distributes controls between both edges at regular width.
    struct AddButton: View {
        let destination: RootDestination
        @Environment(ShellState.self) private var state
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass

        var body: some View {
            Button {
                state.present(.add)
            } label: {
                if horizontalSizeClass == .regular {
                    Label {
                        Text.shell("Add")
                    } icon: {
                        Image(systemName: "plus")
                    }
                    .labelStyle(.iconOnly)
                } else {
                    HStack {
                        Image(systemName: "plus")
                        Text.shell("Add")
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Color(ShellTint.inkAssetName, bundle: VeyrandiTypography.localizationBundle))
            .accessibilityIdentifier("shell.toolbar.add")
            .returnSheetFocus(destination: destination, sheet: .add)
        }
    }
#endif
