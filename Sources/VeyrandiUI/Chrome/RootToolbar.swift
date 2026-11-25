#if os(iOS)
    import SwiftUI

    /// The toolbar of every root: the space avatar, the context item, the More menu, and Add. While the top of the
    /// root is out of view, the avatar leaves, so the inline title has its room, and the selected period shows as
    /// the subtitle. Add then shows its symbol only when its word leaves no room for the title and the period.
    struct RootToolbar: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        let destination: RootDestination
        /// The presentation state of the search field of the root. Only Transactions has a field.
        let isSearchPresented: Binding<Bool>
        let isRegularWidth: Bool
        let isHeaderVisible: Bool
        let periodName: String?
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
                        // At the top of the root Add always shows its word, so this is the width with the word.
                        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                            if isHeaderVisible { itemWidths.addWord = width }
                        }
                }
            }
            if !isHeaderVisible, let periodName {
                ToolbarItem(placement: .subtitle) {
                    Text(verbatim: periodName)
                }
            }
        }

        /// A toolbar proposes no width to an item, and an item does not learn where the bar puts it. The bar
        /// compares widths: the inline title, the trailing items with the word of Add, and the space that the
        /// system puts around them.
        private var wordFits: Bool {
            guard let context = itemWidths.context, let more = itemWidths.more, let add = itemWidths.addWord,
                barWidth > 0
            else { return true }
            return titleWidth + context + more + add + Self.systemSpace <= barWidth
        }

        /// The space of the system bar on an iPhone, from measured frames: the leading margin (16), the padding
        /// of the context item and of More in their shared glass (14 each), the gaps between the trailing items
        /// (16 and 20), the trailing margin (20), and the least gap after the title (16).
        private static let systemSpace: CGFloat = 116
    }

    /// The measured widths of the trailing items of the root bar.
    struct RootBarItemWidths: Equatable {
        var context: CGFloat?
        var more: CGFloat?
        var addWord: CGFloat?
    }
#endif
