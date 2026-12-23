#if os(iOS)
    import SwiftUI

    struct LumenWords: View {
        private enum Content {
            case key(String.LocalizationValue)
            case verbatim(String)
        }

        private let content: Content
        private let smallest: DynamicTypeSize?
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        init(_ key: String.LocalizationValue) {
            content = .key(key)
            smallest = nil
        }

        init(verbatim text: String, smallest: DynamicTypeSize? = nil) {
            content = .verbatim(text)
            self.smallest = smallest
        }

        var body: some View {
            if textSize.isAccessibilitySize || smallest != nil {
                let parts = smallest == nil ? text : text.replacing("-", with: "- ")
                let words = parts.split(separator: " ").joined(separator: "\n")
                ViewThatFits(in: .horizontal) {
                    ForEach(Self.sizes(from: smallest ?? .xxxLarge, upTo: textSize), id: \.self) { size in
                        LumenWordLayout {
                            Text(verbatim: text)
                            Text(verbatim: words).lineLimit(nil).minimumScaleFactor(1).hidden()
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

        static func sizes(from smallest: DynamicTypeSize = .xxxLarge, upTo size: DynamicTypeSize) -> [DynamicTypeSize] {
            DynamicTypeSize.allCases.filter { $0 >= min(smallest, size) && $0 <= size }.reversed()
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
