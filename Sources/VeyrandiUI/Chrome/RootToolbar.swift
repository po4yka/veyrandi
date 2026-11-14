#if os(iOS)
    import SwiftUI

    /// The toolbar of every root: the space avatar, the context item, the More menu, and Add. The space menu sits
    /// under the large title. While the menu is out of view, the avatar leaves, so the inline title has its room.
    struct RootToolbar: ToolbarContent {
        @Environment(ShellState.self) private var state
        @Environment(\.nativeBookWritable) private var writable
        let destination: RootDestination
        /// The presentation state of the search field of the root. Only Transactions has a field.
        let isSearchPresented: Binding<Bool>
        let isRegularWidth: Bool
        let isSpaceMenuVisible: Bool

        var body: some ToolbarContent {
            if isSpaceMenuVisible {
                ToolbarItem(placement: .topBarLeading) {
                    SpaceAvatarButton(destination: destination)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                ContextItem(command: destination.contextCommand, isSearchPresented: isSearchPresented)
            }
            ToolbarItem(placement: isRegularWidth ? .topBarLeading : .topBarTrailing) {
                MoreMenu()
            }
            if writable {
                ToolbarItem(placement: .topBarTrailing) {
                    AddButton(destination: destination)
                }
            }
            if !isSpaceMenuVisible {
                ToolbarItem(placement: .subtitle) {
                    Text(verbatim: state.space.name)
                }
            }
        }
    }
#endif
