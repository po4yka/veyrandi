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
        @Environment(\.horizontalSizeClass) private var widthClass
        /// The widest orb and name that leaves Add its label in a compact toolbar.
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
                    // The orb and its name when the name fits in about the width of the eye item of the other roots.
                    // A wider name, as in Russian or at a large text size, pushed the labeled Add into the system
                    // overflow, so the orb stands alone there.
                    // A toolbar proposes no width, so the limit proposes one to the choice.
                    // At a regular width the tabs can share the bar (an iPad in portrait). The name then pushed
                    // Ask AI and Add into the system overflow, so the orb stands alone there too.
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

        /// Proposes a fixed width to its one subview and takes the size that the subview selects.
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
