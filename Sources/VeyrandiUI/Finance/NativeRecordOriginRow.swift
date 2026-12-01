#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeRecordOriginRow: View {
        let origin: LedgerEventOrigin?
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if let origin {
                LabeledContent {
                    Text(verbatim: origin.agent).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    if textSize.isAccessibilitySize {
                        Text.shell("Added by agent")
                    } else {
                        Label {
                            Text.shell("Added by agent")
                        } icon: {
                            Image(systemName: "terminal").foregroundStyle(Lumen.secondaryInk)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.origin")
            }
        }
    }
#endif
