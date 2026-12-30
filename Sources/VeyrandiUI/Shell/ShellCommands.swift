#if os(iOS)
    public import SwiftUI
    import UIKit

    @MainActor
    struct ShellCommandContext {
        let state: ShellState
        let recordPanes: Bool
        let locked: Bool
        let writable: Bool

        func canRun(_ command: ShellCommand) -> Bool {
            guard !locked, writable || command != .add else { return false }
            if state.sheet != nil { return command == .back }
            return state.canRun(command, recordPanes: recordPanes)
        }

        func run(_ command: ShellCommand) {
            guard canRun(command) else { return }
            if let sheet = topSheet {
                if command == .back { Self.innerLevels(of: sheet)?.popViewController(animated: true) }
            } else {
                state.run(command, recordPanes: recordPanes)
            }
        }

        private var topSheet: UIViewController? {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let keyWindow = scenes.flatMap { $0.windows }.first { $0.isKeyWindow }
            guard var top = keyWindow?.rootViewController?.presentedViewController,
                !(top is UISearchController)
            else { return nil }
            while let next = top.presentedViewController, !(next is UISearchController) { top = next }
            return top
        }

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

    @MainActor
    public struct ShellCommands: Commands {
        @FocusedValue(\.shellCommands) private var context
        @FocusedValue(\.recordCommands) private var record

        public init() {}

        public var body: some Commands {
            CommandGroup(replacing: .newItem) {
                item("Add", .add, key: "n")
            }
            CommandGroup(replacing: .appSettings) {
                item("Settings", .settings, key: ",")
            }
            CommandMenu(Text.shell("Actions")) {
                item("Search", .search, key: "f")
                item("Back", .back, key: "[")
                Divider()
                Button {
                    record?.edit?()
                } label: {
                    Text.shell("Edit")
                }
                .keyboardShortcut("e", modifiers: .command)
                .disabled(!recordReady || record?.edit == nil)
                Button(role: .destructive) {
                    record?.trash()
                } label: {
                    Text.shell("Move to Trash")
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(!recordReady)
            }
            CommandMenu(Text.shell("Go to")) {
                ForEach(Array(RootDestination.allCases.enumerated()), id: \.element) { index, destination in
                    item(
                        LocalizedStringKey(destination.titleKey), .show(destination),
                        key: KeyEquivalent(Character(String(index + 1))))
                }
            }
        }

        private var recordReady: Bool {
            guard let context, record != nil else { return false }
            return !context.locked && context.state.sheet == nil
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
