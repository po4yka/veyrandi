#if os(iOS)
    import SwiftUI

    /// Accepted accounts expose their source opening and checked correction commands.
    struct CapitalRoot: View {
        var body: some View {
            NativeAccountList(root: .capital)
                .rootChrome(for: .capital)
        }
    }
#endif
