#if os(iOS)
    import SwiftUI

    struct RootToolbar: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        let isRegularWidth: Bool
        let isHeaderVisible: Bool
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
                            if isHeaderVisible || wordFits { itemWidths.addWord = width }
                        }
                }
            }
        }

        private var wordFits: Bool { itemWidths.wordFits(titleWidth: titleWidth, barWidth: barWidth) }
    }

    struct RootBarItemWidths: Equatable {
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
