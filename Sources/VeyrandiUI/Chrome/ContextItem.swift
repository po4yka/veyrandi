#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct ContextItem: View {
        let command: ContextCommand
        let isSearchPresented: Binding<Bool>
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.sharesBarWithTabs) private var sharesBarWithTabs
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
                    aiLayout {
                        ThinkingOrbMark()
                        Text.shell("AI").font(Font.allo(sharesBarWithTabs ? .caption2 : .subheadline, weight: .medium))
                            .fixedSize()
                    }
                }
            }
            .accessibilityLabel(title)
            .accessibilityIdentifier(command.accessibilityIdentifier)
        }

        private var aiLayout: AnyLayout {
            sharesBarWithTabs ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 4))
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
