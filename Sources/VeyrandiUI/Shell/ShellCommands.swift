#if os(iOS)
    public import SwiftUI
    import UIKit

    /// What the menu bar reads from the scene: the shell and the commands that can run now.
    @MainActor
    struct ShellCommandContext {
        let state: ShellState
        let recordPanes: Bool
        let locked: Bool
        /// False for a Viewer or a person whose access ended: Add stays dimmed.
        let writable: Bool

        /// Whether the menu shows the command as available. It reads only observed state, so it never stays dimmed
        /// after a sheet closes. Back stays available over a shell sheet, because it goes back one level there.
        func canRun(_ command: ShellCommand) -> Bool {
            guard !locked, writable || command != .add else { return false }
            if state.sheet != nil { return command == .back }
            return state.canRun(command, recordPanes: recordPanes)
        }

        /// A sheet of a screen is not in the shell state, so the press reads the window. Over any sheet, Back goes
        /// back one level inside the sheet and every other command waits.
        func run(_ command: ShellCommand) {
            guard canRun(command) else { return }
            if let sheet = topSheet {
                if command == .back { Self.innerLevels(of: sheet)?.popViewController(animated: true) }
            } else {
                state.run(command, recordPanes: recordPanes)
            }
        }

        /// The top sheet of the window, from the shell or from a screen, which the shell state does not know. An
        /// active search is not a sheet.
        private var topSheet: UIViewController? {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let keyWindow = scenes.flatMap { $0.windows }.first { $0.isKeyWindow }
            guard var top = keyWindow?.rootViewController?.presentedViewController,
                !(top is UISearchController)
            else { return nil }
            while let next = top.presentedViewController, !(next is UISearchController) { top = next }
            return top
        }

        /// The navigation stack inside a sheet that has a level to go back from.
        private static func innerLevels(of controller: UIViewController) -> UINavigationController? {
            var queue = [controller]
            while !queue.isEmpty {
                let next = queue.removeFirst()
                if let navigation = next as? UINavigationController, navigation.viewControllers.count > 1 {
                    return navigation
                }
                queue += next.children
            }
            return nil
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
