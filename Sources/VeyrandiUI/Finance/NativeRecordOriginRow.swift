#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeRecordOriginRow: View {
        let origin: LedgerEventOrigin?

        var body: some View {
            if let origin {
                LabeledContent {
                    Text(verbatim: origin.agent)
                } label: {
                    Text.shell("Added by agent")
                }
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.origin")
            }
        }
    }
#endif
