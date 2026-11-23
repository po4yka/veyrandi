#if os(iOS)
    import SwiftUI

    /// The toolbar of every root: the space avatar, the context item, the More menu, and Add. While the top of the
    /// root is out of view, the avatar leaves, so the inline title has its room, and the selected period shows as
    /// the subtitle.
    struct RootToolbar: ToolbarContent {
        @Environment(\.nativeBookWritable) private var writable
        let destination: RootDestination
        /// The presentation state of the search field of the root. Only Transactions has a field.
        let isSearchPresented: Binding<Bool>
        let isRegularWidth: Bool
        let isHeaderVisible: Bool
        let periodName: String?

        var body: some ToolbarContent {
            if isHeaderVisible {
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
            if !isHeaderVisible, let periodName {
                ToolbarItem(placement: .subtitle) {
                    Text(verbatim: periodName)
                }
            }
        }
    }
#endif
