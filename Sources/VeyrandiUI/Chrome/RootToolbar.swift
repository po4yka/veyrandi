#if os(iOS)
    import SwiftUI

    struct RootToolbar: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        let isRegularWidth: Bool
        let isHeaderVisible: Bool
        let periodName: String?
        let titleWidth: CGFloat
        let barWidth: CGFloat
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

        private var wordFits: Bool {
            guard let context = itemWidths.context, let more = itemWidths.more, let add = itemWidths.addWord,
                barWidth > 0
            else { return true }
            return titleWidth + context + more + add + Self.systemSpace <= barWidth
        }

        private static let systemSpace: CGFloat = 116
    }

    struct RootBarItemWidths: Equatable {
        var context: CGFloat?
        var more: CGFloat?
        var addWord: CGFloat?
    }
#endif
