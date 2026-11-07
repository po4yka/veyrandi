#if os(iOS)
    public import SwiftUI
    import UIKit

    /// What the menu bar reads from the scene: the shell and the commands that can run now.
    @MainActor
    struct ShellCommandContext {
        let state: ShellState
        let recordPanes: Bool
        let locked: Bool

        private var available: Bool { !locked }

        func canRun(_ command: ShellCommand) -> Bool {
            available && !screenSheetIsOpen && state.canRun(command, recordPanes: recordPanes)
        }

        func run(_ command: ShellCommand) {
            guard canRun(command) else { return }
            state.run(command, recordPanes: recordPanes)
        }

        /// A screen presents its own sheets, which the shell state does not know, so the check reads the window. An
        /// active search is not a sheet.
        private var screenSheetIsOpen: Bool {
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .contains { window in
                    guard window.isKeyWindow, let presented = window.rootViewController?.presentedViewController
                    else { return false }
                    return !(presented is UISearchController)
                }
        }
    }

    extension FocusedValues {
        @Entry var shellCommands: ShellCommandContext?
    }

    /// The iPad menu bar: Actions and Go to. Holding Command shows the same commands, and a command that cannot run
    /// now is dimmed. Names stand without an icon, because the menu bar hides most item symbols.
    @MainActor
    public struct ShellCommands: Commands {
        @FocusedValue(\.shellCommands) private var context

        public init() {}

        public var body: some Commands {
            // Add takes the place of New in the File menu, where the system keeps Command-N.
            CommandGroup(replacing: .newItem) {
                item("Add", .add, key: "n")
            }
            // Settings takes the place of the app settings item, where the system keeps Command-comma.
            CommandGroup(replacing: .appSettings) {
                item("Settings", .settings, key: ",")
            }
            CommandMenu(Text.shell("Actions")) {
                item("Search", .search, key: "f")
                item("Back", .back, key: "[")
            }
            CommandMenu(Text.shell("Go to")) {
                ForEach(Array(RootDestination.allCases.enumerated()), id: \.element) { index, destination in
                    item(
                        LocalizedStringKey(destination.titleKey), .show(destination),
                        key: KeyEquivalent(Character(String(index + 1))))
                }
            }
        }

        private func item(_ title: LocalizedStringKey, _ command: ShellCommand, key: KeyEquivalent) -> some View {
            Button {
                context?.run(command)
            } label: {
                Text.shell(title)
            }
            .keyboardShortcut(key, modifiers: .command)
            .disabled(context?.canRun(command) != true)
        }
    }
#endif
