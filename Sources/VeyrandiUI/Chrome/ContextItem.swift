#if os(iOS)
    import SwiftUI

    /// The context item of a root toolbar. The label and the symbol state the action that the next activation
    /// performs.
    struct ContextItem: View {
        let command: ContextCommand
        /// The presentation state of the search field. Search sets it, and the other commands ignore it.
        let isSearchPresented: Binding<Bool>
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden

        var body: some View {
            Button(action: perform) {
                Label {
                    Text.shell(LocalizedStringKey(command.titleKey(amountsHidden: amountsHidden)))
                } icon: {
                    switch command.mark(amountsHidden: amountsHidden) {
                    case .symbol(let name): Image(systemName: name).contentTransition(.symbolEffect(.replace))
                    case .orb: ThinkingOrbMark()
                    }
                }
            }
            .accessibilityIdentifier(command.accessibilityIdentifier)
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
