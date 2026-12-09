#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBookTransferForm: View {
        let transfers: any NativeBookTransfers
        let device: UUID
        let now: @Sendable () -> Date
        let refresh: () async -> Void
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var books: [NativeTransferBook] = []
        @State private var source: ScopedReference<AccountUnit>?
        @State private var destination: ScopedReference<AccountUnit>?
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
                            Text(verbatim: Localizer(locale: locale).money(reviewed.correlation.source.amount))
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text(verbatim: label(source))
                        }
                        LabeledContent {
                            Text(verbatim: Localizer(locale: locale).money(reviewed.correlation.destination.amount))
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text(verbatim: label(destination))
                        }
                        Button {
                            Task { await post(reviewed) }
                        } label: {
                            Text.shell("Confirm transfer")
                        }
                        Button {
                            self.reviewed = nil
                        } label: {
                            Text.shell("Edit")
                        }
                    } else {
                        inputs
                    }
                    if failed { Text.shell("The change could not be saved. Try again.") }
                }
            }
            .onChange(of: source) {
                if source?.spaceID == destination?.spaceID { destination = nil }
            }
            .disabled(busy)
            .task { do { books = try await transfers.transferBooks(at: now()) } catch { failed = true } }
            .navigationTitle(Text.shell("Transfer between books"))
        }

        @ViewBuilder private var inputs: some View {
            picker("Source", selection: $source, choices: choices)
            picker(
                "Destination account", selection: $destination,
                choices: choices.filter { $0.id.spaceID != source?.spaceID })
            TextField(text: $amount) { Text.shell("Amount").foregroundStyle(Lumen.secondaryInk) }.keyboardType(
                .decimalPad)
            if let source = chosen(source), let destination = chosen(destination),
                source.unit.currency != destination.unit.currency
            {
                TextField(text: $credited) { Text.shell("Credited to the account").foregroundStyle(Lumen.secondaryInk) }
                    .keyboardType(
                        .decimalPad)
            }
            DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Date") }
            Button {
                review()
            } label: {
                Text.shell("Review transfer")
            }
            .disabled(source == nil || destination == nil || amount.isEmpty)
        }

        private func picker(
            _ title: LocalizedStringKey, selection: Binding<ScopedReference<AccountUnit>?>,
            choices: [Choice]
        ) -> some View {
            Picker(selection: selection) {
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
            } catch { failed = true }
        }

        private func post(_ review: NativeBookTransfer) async {
            guard !busy else { return }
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
#endif
