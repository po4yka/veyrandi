#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct ContextItem: View {
        let command: ContextCommand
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
                    HStack(spacing: 4) {
                        ThinkingOrbMark()
                        Text.shell("AI").font(Font.allo(.subheadline, weight: .medium)).fixedSize()
                    }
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
