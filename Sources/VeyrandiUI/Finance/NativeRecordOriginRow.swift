#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRecordOriginRow: View {
        let origin: LedgerEventOrigin?
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.amountsHidden) private var hidden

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
                if let imported = origin.imported { importRows(imported) }
            }
        }

        @ViewBuilder
        private func importRows(_ imported: LedgerEventImport) -> some View {
            LabeledContent {
                Text(verbatim: imported.sourceLabel).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Self.kindText(imported.sourceKind)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.transaction.origin.source")
            if let quote = imported.quote, !hidden {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Source text").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    Text(verbatim: quote)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.origin.quote")
            }
            if !imported.inferred.isEmpty {
                LabeledContent {
                    VStack(alignment: .trailing) {
                        ForEach(LedgerEventImport.Field.allCases.filter(imported.inferred.contains), id: \.self) {
                            Self.fieldText($0).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                } label: {
                    Text.shell("Inferred by agent")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.origin.inferred")
            }
        }

        private static func kindText(_ kind: LedgerEventImport.SourceKind) -> Text {
            switch kind {
            case .statement: Text.shell("Bank statement")
            case .message: Text.shell("Bank message")
            case .receipt: Text.shell("Receipt")
            case .other: Text.shell("Other source")
            }
        }

        private static func fieldText(_ field: LedgerEventImport.Field) -> Text {
            switch field {
            case .category: Text.shell("Category")
            case .counterparty: Text.shell("Payee")
            case .kind: Text.shell("Record type")
            case .date: Text.shell("Date")
            }
        }
    }
#endif
