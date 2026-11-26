#if os(iOS)
    import SwiftUI

    struct ContextItem: View {
        let command: ContextCommand
        let isSearchPresented: Binding<Bool>
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.horizontalSizeClass) private var widthClass
        private static let namedWidth: CGFloat = 80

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
                    if widthClass == .regular {
                        ThinkingOrbMark()
                    } else {
                        WidthLimit(width: Self.namedWidth) {
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 6) {
                                    ThinkingOrbMark()
                                    title.font(.subheadline.weight(.semibold)).lineLimit(1).fixedSize()
                                }
                                ThinkingOrbMark()
                            }
                        }
                    }
                }
            }
            .accessibilityLabel(title)
            .accessibilityIdentifier(command.accessibilityIdentifier)
        }

        private var title: Text {
            Text.shell(LocalizedStringKey(command.titleKey(amountsHidden: amountsHidden)))
        }

        private struct WidthLimit: Layout {
            let width: CGFloat

            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
                subviews.first?.sizeThatFits(.init(width: width, height: proposal.height)) ?? .zero
            }

            func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
                subviews.first?.place(at: bounds.origin, proposal: .init(bounds.size))
            }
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
