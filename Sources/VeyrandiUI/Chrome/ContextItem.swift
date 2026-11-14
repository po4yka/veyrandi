#if os(iOS)
    import SwiftUI

    /// The context item of a root toolbar. The label states the action that the next activation performs; the
    /// amounts symbol shows the current state.
    struct ContextItem: View {
        let command: ContextCommand
        /// The presentation state of the search field. Search sets it, and the other commands ignore it.
        let isSearchPresented: Binding<Bool>
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden

        var body: some View {
            Button(action: perform) {
                switch command.mark(amountsHidden: amountsHidden) {
                case .symbol(let name):
                    Label {
                        title
                    } icon: {
                        Image(systemName: name).contentTransition(.symbolEffect(.replace))
                    }
                case .orb:
                    // A toolbar shows the title of a Label whose icon is a custom view. The wide title pushed the
                    // labeled Add into the system overflow, so the orb stands alone.
                    ThinkingOrbMark()
                }
            }
            .accessibilityLabel(title)
            .accessibilityIdentifier(command.accessibilityIdentifier)
        }

        private var title: Text {
            Text.shell(LocalizedStringKey(command.titleKey(amountsHidden: amountsHidden)))
        }

        private func perform() {
            switch command {
            case .amounts: state.toggleAmounts()
            case .askAI: state.open(.analytics(.askAI))
            case .search: isSearchPresented.wrappedValue = true
            }
        }
    }
#endif
