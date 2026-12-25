#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBookTransferForm: View {
        let transfers: any NativeBookTransfers
        let device: UUID
        let now: @Sendable () -> Date
        let refresh: () async -> Void
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduced
        @State private var books: [NativeTransferBook] = []
        @State private var source: ScopedReference<AccountUnit>?
        @State private var destination: ScopedReference<AccountUnit>?
        @State private var debits = NativeCurrencyDraft<String>()
        @State private var credits = NativeCurrencyDraft<String>()
        @State private var invalid = false
        @State private var amount = ""
        @State private var credited = ""
        @State private var date: Date
        @State private var reviewed: NativeBookTransfer?
        @State private var busy = false
        @State private var failed = false

        init(
            transfers: any NativeBookTransfers, device: UUID, now: @escaping @Sendable () -> Date,
            refresh: @escaping () async -> Void
        ) {
            self.transfers = transfers
            self.device = device
            self.now = now
            self.refresh = refresh
            _date = State(initialValue: now())
        }

        private struct Choice: Identifiable {
            let account: NativeBookTransfer.Account
            let label: String
            var id: ScopedReference<AccountUnit> { .init(spaceID: account.read.ledger.spaceID, id: account.unit.id) }
        }

        private var choices: [Choice] {
            books.flatMap { item in
                item.read.ledger.units.compactMap { unit -> Choice? in
                    guard let owner = item.read.ledger.accounts.first(where: { $0.id == unit.account.id }),
                        let account = NativeBookTransfer.Account.ifActive(
                            read: item.read, unit: unit, authority: item.authority)
                    else { return nil }
                    return .init(account: account, label: "\(item.book.name) · \(owner.name) · \(unit.currency.code)")
                }
            }
        }

        var body: some View {
            LumenForm {
                if !hidden {
                    if let reviewed {
                        LabeledContent {
                            Text(date, style: .date)
                        } label: {
                            Text.shell("Date")
                        }
                        reviewSummary(reviewed)
                        Button {
                            Task { await post(reviewed) }
                        } label: {
                            Text.shell("Confirm transfer")
                        }
                        .buttonStyle(.actionCapsule)
                        Button {
                            self.reviewed = nil
                        } label: {
                            Text.shell("Edit")
                        }
                        .buttonStyle(.actionCapsule)
                    } else {
                        inputs
                    }
                    if failed { Text.shell("The change could not be saved. Try again.") }
                } else {
                    Text.shell("Amounts are hidden")
                }
            }
            .onChange(of: hidden) { if hidden { reviewed = nil } }
            .disabled(busy)
            .task { do { books = try await transfers.transferBooks(at: now()) } catch { failed = true } }
            .navigationTitle(Text.shell("Transfer between books"))
        }

        @ViewBuilder private var inputs: some View {
            picker("Source", selection: sourceBinding, choices: choices)
            picker(
                "Destination account", selection: destinationBinding,
                choices: choices.filter { $0.id.spaceID != source?.spaceID })
            if let fromCurrency, let toCurrency {
                Button {
                    swapAccounts()
                } label: {
                    HStack {
                        Text.shell("Swap accounts")
                        Spacer()
                        NativeEntryTransferThread(from: fromCurrency.code, to: toCurrency.code)
                    }
                }
                .accessibilityIdentifier("native.bookTransfer.swap")
            }
            if let fromCurrency {
                moneyField("Amount", text: $amount, currency: fromCurrency)
                if let toCurrency, fromCurrency != toCurrency {
                    moneyField("Credited to the account", text: $credited, currency: toCurrency)
                }
            }
            if invalid { Text.shell("Check the transfer date and accounts.") }
            DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Date") }
            Button {
                review()
            } label: {
                Text.shell("Review transfer")
            }
            .buttonStyle(.actionCapsule)
            .disabled(!ready)
        }

        private var fromCurrency: Currency? { chosen(source)?.unit.currency }
        private var toCurrency: Currency? { chosen(destination)?.unit.currency }
        private var ready: Bool {
            guard let fromCurrency, let toCurrency, positive(amount, fromCurrency) else { return false }
            return fromCurrency == toCurrency || positive(credited, toCurrency)
        }
        private func positive(_ text: String, _ currency: Currency) -> Bool {
            LocalizedMoneyInput.money(text, currency: currency, locale: locale)?.isPositive == true
        }
        @ViewBuilder private func moneyField(_ label: LocalizedStringKey, text: Binding<String>, currency: Currency)
            -> some View
        {
            LabeledContent {
                HStack(spacing: 8) {
                    TextField(text: text) { Text(verbatim: "0").foregroundStyle(Lumen.secondaryInk) }
                        .keyboardType(.numbersAndPunctuation).multilineTextAlignment(.trailing)
                        .accessibilityLabel(Text.shell(label))
                    Text(verbatim: currency.code)
                }
            } label: {
                Text.shell(label)
            }
            if !positive(text.wrappedValue, currency) {
                Text.shell("Enter a positive amount.").font(Font.allo(.footnote))
            }
        }

        private func picker(
            _ title: LocalizedStringKey, selection: Binding<ScopedReference<AccountUnit>?>,
            choices: [Choice]
        ) -> some View {
            LumenPicker(selection: selection) {
                Text.shell("Select").tag(Optional<ScopedReference<AccountUnit>>.none)
                ForEach(choices) { item in Text(verbatim: item.label).tag(Optional(item.id)) }
            } label: {
                Text.shell(title)
            }
        }

        private func chosen(_ reference: ScopedReference<AccountUnit>?) -> NativeBookTransfer.Account? {
            choices.first { $0.id == reference }?.account
        }

        private func label(_ reference: ScopedReference<AccountUnit>?) -> String {
            choices.first { $0.id == reference }?.label ?? ""
        }

        private func review() {
            do {
                guard let from = chosen(source), let target = chosen(destination),
                    let day = NativeFinancialDay.from(date)
                else {
                    throw DomainValidationError.missingReference("transfer selection")
                }
                let money = try LocalizedMoneyInput.parse(amount, currency: from.unit.currency, locale: locale)
                let received =
                    try from.unit.currency == target.unit.currency
                    ? money : LocalizedMoneyInput.parse(credited, currency: target.unit.currency, locale: locale)
                reviewed = try .init(
                    source: from, destination: target, amount: money, received: received, date: day,
                    device: device, at: now())
                failed = false
            } catch { invalid = true }
        }

        private func post(_ review: NativeBookTransfer) async {
            guard !busy, !hidden else { return }
            busy = true
            defer { busy = false }
            do {
                try await transfers.commitTransfer(review, at: now())
                await refresh()
                dismiss()
            } catch {
                failed = true
                do { books = try await transfers.transferBooks(at: now()) } catch { failed = true }
            }
        }
    }

    extension NativeBookTransferForm {
        private var sourceBinding: Binding<ScopedReference<AccountUnit>?> {
            Binding(
                get: { source },
                set: { value in
                    let old = fromCurrency
                    source = value
                    if source?.spaceID == destination?.spaceID { destinationBinding.wrappedValue = nil }
                    if fromCurrency != old {
                        amount = debits.change(from: old, to: fromCurrency, current: amount, empty: "")
                        credited = ""
                        credits = .init()
                    }
                    invalid = false
                })
        }

        private var destinationBinding: Binding<ScopedReference<AccountUnit>?> {
            Binding(
                get: { destination },
                set: { value in
                    let old = toCurrency
                    destination = value
                    credited = credits.change(from: old, to: toCurrency, current: credited, empty: "")
                    invalid = false
                })
        }

        private func swapAccounts() {
            guard !hidden, !busy, source != nil, destination != nil else { return }
            withAnimation(reduced ? nil : Motion.fade) {
                if fromCurrency != toCurrency { swap(&amount, &credited) }
                swap(&source, &destination)
                debits = .init()
                credits = .init()
                invalid = false
            }
        }

        private func reviewSummary(_ transfer: NativeBookTransfer) -> some View {
            let debit = transfer.correlation.source.amount
            let credit = transfer.correlation.destination.amount
            return VStack(alignment: .leading, spacing: 8) {
                Text.shell("Source").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: label(source))
                Text(verbatim: Localizer(locale: locale).money(debit))
                    .font(Lumen.figureFont(22, weight: .semibold, relativeTo: .body))
                if let basis = transfer.correlation.terms.conversionBasis {
                    let rate = basis.rate.canonicalString.replacingOccurrences(
                        of: ".", with: locale.decimalSeparator ?? ".")
                    Text(verbatim: "1 \(basis.pair.source.code) ≈\u{00A0}\(rate) \(basis.pair.destination.code)")
                        .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                }
                NativeEntryTransferThread(from: debit.currency.code, to: credit.currency.code)
                    .padding(.vertical, 4)
                Text.shell("Destination account").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: label(destination))
                Text(verbatim: Localizer(locale: locale).money(credit))
                    .font(Lumen.figureFont(22, weight: .semibold, relativeTo: .body))
            }
            .fixedSize(horizontal: false, vertical: true)
        }

    }
#endif
