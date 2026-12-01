#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeRecordOriginRow: View {
        let origin: LedgerEventOrigin?

        var body: some View {
            if let origin {
                LabeledContent {
                    Text(verbatim: origin.agent).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Added by agent")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.origin")
            }
        }
    }
#endif
