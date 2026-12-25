#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBankImportRowView: View {
        let row: NativeImportRow
        let accountName: String
        let hidden: Bool
        let locale: Locale
        let included: Binding<Bool>?
        var keepBoth: (() -> Void)?

        var body: some View {
            if let included {
                Toggle(isOn: included) { details }
                    .accessibilityIdentifier("native.import.row.\(row.id)")
            } else {
                details
            }
        }

        private var details: some View {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    if let day = row.date, let date = NativeFinancialDay.display(day) {
                        Text(date, format: .dateTime.year().month().day())
                    }
                    Spacer(minLength: 8)
                    amount
                }
                if !accountName.isEmpty {
                    Text(verbatim: NativeNameMask.name(accountName, hidden: hidden)).font(Font.allo(.footnote))
                }
                if let note = NativeNameMask.note(row.note, hidden: hidden) {
                    Text(verbatim: note).font(Font.allo(.footnote)).lineLimit(2)
                }
                state.font(Font.allo(.footnote))
                if row.repeatNotRecognized { Text.shell("Repeat not recognised").font(Font.allo(.footnote)) }
            }
            .accessibilityElement(children: .combine)
        }

        private var signedAmount: Money? {
            guard let money = row.amount else { return nil }
            return row.isIncome ? money : money.negated()
        }

        @ViewBuilder private var amount: some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else if let signed = signedAmount {
                Text(verbatim: Localizer(locale: locale).money(signed, signed: true)).monospacedDigit()
            }
        }

        @ViewBuilder private var state: some View {
            switch row.state {
            case .ready: EmptyView()
            case .excluded: Text.shell("Not imported")
            case .skipped: Text.shell("Account skipped")
            case .duplicate: Text.shell("Already imported")
            case .possibleDuplicate(let match): possibleDuplicate(match)
            case .failed(let issues):
                ForEach(issues, id: \.self) { Text.shell(Self.sentence($0)) }
            }
        }

        private func possibleDuplicate(_ match: NativeRecordMatch) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                let record = NativeRecordLine.text(
                    match.name, match.date, match.amount, hidden: hidden, locale: locale)
                Text.shell("Possible duplicate: \(record)")
                if let keepBoth {
                    Button(action: keepBoth) { Text.shell("Keep both") }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.import.keep.\(row.id)")
                }
            }
        }

        static func sentence(_ issue: NativeImportIssue) -> LocalizedStringKey {
            switch issue {
            case .date: "Date does not match the date format."
            case .amount: "Amount is missing or not a number."
            case .splitTotal: "The split amounts must add up to the transaction total."
            case .splitIncomplete: "Review all parts of this transaction before import."
            case .precision: "Amount has more decimals than the currency allows."
            case .currency: "No account unit in this currency."
            case .account: "Choose an account for this row."
            case .category: "The category does not fit this record."
            case .transfer: "The second account of this transfer is not clear."
            case .opening: "The date is on or after the opening of the account."
            }
        }
    }
#endif
