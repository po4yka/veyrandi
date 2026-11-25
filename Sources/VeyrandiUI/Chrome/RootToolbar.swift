#if os(iOS)
    import SwiftUI

    /// The toolbar of every root: the space avatar, the context item, the More menu, and Add. While the top of the
    struct RootToolbar: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        let destination: RootDestination
        /// The presentation state of the search field of the root. Only Transactions has a field.
        let isSearchPresented: Binding<Bool>
        let isRegularWidth: Bool
        let isHeaderVisible: Bool
        /// The width of the widest line of the inline title: the root title or the period.
        let titleWidth: CGFloat
        /// The width of the bar.
        let barWidth: CGFloat
        /// The widths of the trailing items while Add shows its word.
        @Binding var itemWidths: RootBarItemWidths

        var body: some ToolbarContent {
            if isHeaderVisible {
                ToolbarItem(placement: .topBarLeading) {
                    SpaceAvatarButton(destination: destination)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                ContextItem(command: destination.contextCommand, isSearchPresented: isSearchPresented)
                    .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                        itemWidths.context = width
                    }
            }
            ToolbarItem(placement: isRegularWidth ? .topBarLeading : .topBarTrailing) {
                MoreMenu()
                    .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                        itemWidths.more = width
                    }
            }
            if writable {
                ToolbarItem(placement: .topBarTrailing) {
                    AddButton(destination: destination, showsWord: isHeaderVisible || wordFits)
                        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                            if isHeaderVisible || wordFits { itemWidths.addWord = width }
                        }
                }
            }
        }

        /// A toolbar proposes no width to an item, and an item does not learn where the bar puts it. The bar
        /// compares widths: the inline title, the trailing items with the word of Add, and the space that the
        /// system puts around them.
        private var wordFits: Bool { itemWidths.wordFits(titleWidth: titleWidth, barWidth: barWidth) }
    }

    struct RootBarItemWidths: Equatable {
        /// The space of the system bar on an iPhone, from measured frames: the leading margin (16), the padding
        /// of the context item and of More in their shared glass (14 each), the gaps between the trailing items
        /// (16 and 20), the trailing margin (20), and the least gap after the title (16).
        private static let systemSpace: CGFloat = 116

        func wordFits(titleWidth: CGFloat, barWidth: CGFloat) -> Bool {
            guard let context, let more, let addWord, barWidth > 0 else { return true }
            return titleWidth + context + more + addWord + Self.systemSpace <= barWidth
        }

        var context: CGFloat?
        var more: CGFloat?
        var addWord: CGFloat?
    }
#endif
