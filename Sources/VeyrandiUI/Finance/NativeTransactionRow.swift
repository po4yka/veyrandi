#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A record that is saved on this device and waits for the shared book to confirm it.
    struct NativeSyncMarker: View {
        var body: some View {
            Label {
                Text.shell("Waiting to sync")
            } icon: {
                Image(systemName: "icloud.and.arrow.up")
            }
            .font(.caption)
            .foregroundStyle(Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
            .accessibilityIdentifier("native.transaction.waitingToSync")
        }
    }

    struct NativeTransactionRow: View {
        let event: LedgerEvent
        var markForm = NativeEntityMark.Form.tile
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

        var body: some View {
            HStack(alignment: .top, spacing: 12) {
                if let book = ledger?.book { NativeEntityMark(identity: .record(event, in: book), form: markForm) }
                content.frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        }

        private var content: some View {
            Group {
                if verticalSizeClass == .compact {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            rowContent
                        }
                        .labeledContentStyle(NativeTransactionInlineLabelStyle())
                        .fixedSize(horizontal: true, vertical: false)
                        stackedContent
                    }
                } else {
                    stackedContent
                }
            }
        }

        private var stackedContent: some View {
            VStack(alignment: .leading, spacing: 6) { rowContent }
                .labeledContentStyle(NativeTransactionLabeledContentStyle())
        }

        @ViewBuilder private var rowContent: some View {
            if ledger?.waitingToSync.contains(event.id) == true { NativeSyncMarker() }
            if !hidden, let note = event.content.note, !note.isEmpty { Text(verbatim: note) }
            ForEach(event.components, id: \.id) { component in
                LabeledContent {
                    if hidden {
                        Text(HeroFigure.parts(for: .hidden(component.amount.currency), locale: locale))
                            .accessibilityLabel(Text.shell("Amounts are hidden"))
                    } else {
                        Text(verbatim: Localizer(locale: locale).money(component.amount)).monospacedDigit()
                    }
                } label: {
                    Text.shell(LocalizedStringKey(hidden ? "Record" : component.purpose.nativeTitle))
                }
            }
            if let date = NativeFinancialDay.display(event.dates.financialDate) {
                Text(date, format: .dateTime.year().month().day()).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private struct NativeTransactionInlineLabelStyle: LabeledContentStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                configuration.label.fixedSize(horizontal: true, vertical: false)
                configuration.content.fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private struct NativeTransactionLabeledContentStyle: LabeledContentStyle {
        @Environment(\.dynamicTypeSize) private var textSize

        func makeBody(configuration: Configuration) -> some View {
            if textSize.isAccessibilitySize {
                stacked(configuration)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        configuration.label.fixedSize(horizontal: true, vertical: true)
                        Spacer(minLength: 8)
                        configuration.content.foregroundStyle(.secondary)
                            .fixedSize(horizontal: true, vertical: true)
                    }
                    stacked(configuration)
                }
            }
        }

        private func stacked(_ configuration: Configuration) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                configuration.label
                ViewThatFits(in: .horizontal) {
                    configuration.content.fixedSize(horizontal: true, vertical: true)
                    ScrollView(.horizontal) {
                        configuration.content.fixedSize(horizontal: true, vertical: true)
                    }
                    .scrollIndicators(.visible)
                    // A scroll view is its own accessibility container, so the row's combine would drop the amount.
                    .accessibilityRepresentation { configuration.content }
                }
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    extension ComponentPurpose {
        var nativeTitle: String {
            switch self {
            case .expense: "Expense"
            case .income: "Income"
            case .transferPrincipal: "Transfer"
            case .fee: "Fee"
            case .refund: "Refund"
            case .interest: "Interest"
            case .reconciliation: "Reconciliation"
            case .assetPrincipal: "Asset principal"
            case .debtPrincipal: "Debt principal"
            case .depositExposure: "Deposit"
            case .depositReturn: "Deposit return"
            case .retainedDeposit: "Retained deposit"
            }
        }
    }
#endif
