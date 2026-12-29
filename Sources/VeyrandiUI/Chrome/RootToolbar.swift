#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        @Entry var nativeRootActionsInPane = false
    }

    struct RootToolbar: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativeRootActionsInPane) private var actionsInPane
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>
        let isRegularWidth: Bool
        let isHeaderVisible: Bool
        let showsAddWord: Bool
        @Binding var itemWidths: RootBarItemWidths

        var body: some ToolbarContent {
            if isHeaderVisible {
                ToolbarItem(placement: .topBarLeading) {
                    SpaceAvatarButton(destination: destination)
                }
            }
            if !actionsInPane {
                ToolbarItem(placement: .topBarTrailing) {
                    ContextItem(command: destination.contextCommand, isSearchPresented: isSearchPresented)
                        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                            itemWidths.context = width
                        }
                }
            }
            ToolbarItem(placement: isRegularWidth ? .topBarLeading : .topBarTrailing) {
                MoreMenu()
                    .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                        itemWidths.more = width
                    }
            }
            if writable && !actionsInPane {
                ToolbarItem(placement: .topBarTrailing) {
                    AddButton(destination: destination, showsWord: showsAddWord)
                        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                            if showsAddWord { itemWidths.addWord = width }
                        }
                }
            }
        }
    }

    struct RootPaneActions: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        let destination: RootDestination
        let isSearchPresented: Binding<Bool>

        var body: some ToolbarContent {
            if !isSearchPresented.wrappedValue {
                ToolbarItem(placement: .topBarTrailing) {
                    ContextItem(command: destination.contextCommand, isSearchPresented: isSearchPresented)
                }
                if writable {
                    ToolbarItem(placement: .topBarTrailing) {
                        AddButton(destination: destination, showsWord: false)
                    }
                }
            }
        }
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
