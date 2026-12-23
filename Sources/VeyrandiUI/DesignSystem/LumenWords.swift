#if os(iOS)
    import SwiftUI

    struct LumenWords: View {
        private enum Content {
            case key(String.LocalizationValue)
            case verbatim(String)
        }

        private let content: Content
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        init(_ key: String.LocalizationValue) { content = .key(key) }
        init(verbatim text: String) { content = .verbatim(text) }

        var body: some View {
            if textSize.isAccessibilitySize {
                let words = text.split(separator: " ").joined(separator: "\n")
                ViewThatFits(in: .horizontal) {
                    ForEach(Self.sizes(upTo: textSize), id: \.self) { size in
                        LumenWordLayout {
                            Text(verbatim: text)
                            Text(verbatim: words).hidden()
                        }
                        .dynamicTypeSize(size)
                    }
                }
            } else {
                Text(verbatim: text)
            }
        }

        private var text: String {
            switch content {
            case .key(let key): Localizer(locale: locale)(key)
            case .verbatim(let text): text
            }
        }

        static func sizes(upTo size: DynamicTypeSize) -> [DynamicTypeSize] {
            DynamicTypeSize.allCases.filter { $0 >= .xxxLarge && $0 <= size }.reversed()
        }
    }

    private struct LumenWordLayout: Layout {
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let width = proposal.width ?? subviews[1].sizeThatFits(.unspecified).width.rounded(.up)
            return subviews[0].sizeThatFits(.init(width: width, height: nil))
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            subviews[0].place(at: bounds.origin, proposal: .init(width: proposal.width ?? bounds.width, height: nil))
            subviews[1].place(at: bounds.origin, proposal: .zero)
        }
    }
#endif
