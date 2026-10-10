#if os(iOS)
    import SwiftUI

    /// The body of the Add sheet. It states that adding records is not available yet. It offers no Save and
    /// creates no record, so it is `refusal-only`.
    ///
    /// The sheet has no entry, so it shows no space. The entry feature must show the target space before Save.
    ///
    /// At accessibility text sizes the message does not fit the medium detent. Then the sheet opens at the large
    /// detent only, so the person reads the whole message without a scroll.
    struct AddSheet: View {
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize

        var body: some View {
            ContentUnavailableView {
                Label {
                    Text.shell("Adding records is not available yet")
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("shell.add.unavailable")
                } icon: {
                    Image(systemName: "plus.circle")
                }
            } description: {
                Text.shell("Nothing is stored or shown here yet.")
            }
            .navigationTitle(Text.shell("Add"))
            .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        }
    }
#endif
