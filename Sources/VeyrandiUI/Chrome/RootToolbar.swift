#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        @Entry var nativeRootActionsInPane = false

        var sharesBarWithTabs: Bool {
            horizontalSizeClass == .regular && verticalSizeClass == .regular
        }
    }

    struct RootToolbar: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativeRootActionsInPane) private var actionsInPane
        @Environment(\.sharesBarWithTabs) private var sharesBarWithTabs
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
                        .dynamicTypeSize(...(sharesBarWithTabs ? .large : .accessibility5))
                        .onGeometryChange(for: CGRect.self) { proxy in
                            proxy.frame(in: .global)
                        } action: { frame in
                            itemWidths.avatar = frame
                        }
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
        private static let trailingSpace: CGFloat = 52
        private static let labelPadding: CGFloat = 40
        private static let headerLeading: CGFloat = 150

        func wordFits(titleWidth: CGFloat?, bar: CGRect, direction: LayoutDirection) -> Bool {
            let label = addLabel.map { $0 + Self.labelPadding }
            guard let context, let more, let word = [addWord, label].compactMap(\.self).max(), bar.width > 0
            else { return true }
            let items = context + more + word
            guard let titleWidth else {
                return leading(bar: bar, direction: direction) + items + Self.trailingSpace <= bar.width
            }
            return titleWidth + items + Self.systemSpace <= bar.width
        }

        private func leading(bar: CGRect, direction: LayoutDirection) -> CGFloat {
            guard let avatar, avatar.width > 0, avatar.midX > bar.minX, avatar.midX < bar.maxX else {
                return Self.headerLeading
            }
            return direction == .rightToLeft ? bar.maxX - avatar.minX : avatar.maxX - bar.minX
        }

        var context: CGFloat?
        var more: CGFloat?
        var addWord: CGFloat?
        var addLabel: CGFloat?
        var avatar: CGRect?
    }
#endif
