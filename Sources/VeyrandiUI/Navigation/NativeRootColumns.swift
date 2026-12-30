#if os(iOS)
    import SwiftUI

    struct NativeRootColumns<Primary: View, Secondary: View>: View {
        let identifier: String
        @ViewBuilder let primary: Primary
        @ViewBuilder let secondary: Secondary
        @Environment(\.nativeRootColumns) private var split

        var body: some View {
            HStack(alignment: .top, spacing: 0) {
                List {
                    primary
                    if !split { secondary }
                }
                .accessibilityIdentifier(identifier)
                if split {
                    List { secondary }
                        .accessibilityIdentifier("\(identifier).secondary")
                }
            }
        }
    }
#endif
