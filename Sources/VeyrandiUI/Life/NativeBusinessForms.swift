#if os(iOS)
    import Foundation
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    /// Adds one client to a business.
    struct NativeBusinessClientForm: View {
        let session: NativeLifeSession
        let businessID: UUID
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var error: LocalizedStringKey?

        var body: some View {
            NativeLifeFormFrame(
                title: "Add client", session: session, error: error, identifier: "native.life.client.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Client name") }
                    .accessibilityIdentifier("native.life.client.name")
            }
        }

        private func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            let saved = await session.update { book in
                book.businesses[try book.businessPosition(businessID)].clients.append(.init(name: valid))
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    /// Allocates a share of a recent actual record of this space to the business, with a client, a
    /// classification, and a label. The allocation never changes the record.
    struct NativeBusinessAllocationForm: View {
        let session: NativeLifeSession
        let business: NativeBusiness
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var purpose = BusinessPurpose.income
        @State private var source: EntityID<EventComponent>?
        @State private var amount = ""
        @State private var client: UUID?
        @State private var classification = NativeBusinessAllocation.Classification.unclassified
        @State private var label = ""
        @State private var error: LocalizedStringKey?

        private var sources: [NativeBusinessRecords.Source] {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return [] }
            return NativeBusinessRecords.sources(in: book, currency: business.currency, purpose: purpose, today: today)
        }

        var body: some View {
            NativeLifeFormFrame(
                title: "Allocate source record", session: session, error: error,
                identifier: "native.life.allocation.save", save: save
            ) {
                Picker(selection: $purpose) {
                    ForEach([BusinessPurpose.income, .expense, .assetPurchase, .reimbursement], id: \.self) {
                        Text.shell(NativeBusinessText.purpose($0)).tag($0)
                    }
                } label: {
                    Text.shell("Allocation type")
                }
                Picker(selection: $source) {
                    Text.shell("None").tag(EntityID<EventComponent>?.none)
                    ForEach(sources) { Text(verbatim: title($0)).tag(Optional($0.id)) }
                } label: {
                    Text.shell("Source record")
                }
                .accessibilityIdentifier("native.life.allocation.source")
                TextField(text: $amount) { Text.shell("Allocated amount \u{00B7} \(business.currency.code)") }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.life.allocation.amount")
                Picker(selection: $client) {
                    Text.shell("None").tag(UUID?.none)
                    ForEach(business.clients) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                } label: {
                    Text.shell("Client")
                }
                Picker(selection: $classification) {
                    ForEach(NativeBusinessAllocation.Classification.allCases, id: \.self) {
                        Text.shell(NativeBusinessText.classification($0)).tag($0)
                    }
                } label: {
                    Text.shell("Classification")
                }
                TextField(text: $label) { Text.shell("Label") }
            }
            .onChange(of: purpose) { _, _ in source = nil }
            .onChange(of: source) { _, new in
                if let chosen = sources.first(where: { $0.id == new }), !hidden {
                    amount = NativeLifeFormat.input(chosen.component.amount, locale: locale)
                }
            }
        }

        private func title(_ source: NativeBusinessRecords.Source) -> String {
            guard let book = ledger.book else { return "" }
            let parts = [
                NativeLifeFormat.day(source.event.dates.financialDate),
                NativeBusinessRecords.title(of: source.event, in: book),
                hidden ? "" : Localizer(locale: locale).money(source.component.amount),
            ]
            return parts.filter { !$0.isEmpty }.joined(separator: " \u{00B7} ")
        }

        private func save() async {
            guard let book = ledger.book, let chosen = sources.first(where: { $0.id == source }) else {
                error = "Choose an eligible actual record."
                return
            }
            guard let money = try? LocalizedMoneyInput.parse(amount, currency: business.currency, locale: locale) else {
                error = "Enter a valid amount."
                return
            }
            let allocation = NativeBusinessAllocation(
                event: chosen.event.id, component: chosen.component.id, client: client, purpose: purpose,
                amount: money, classification: classification, label: NativeLifeFormat.optionalText(label))
            let current = session.book?.businesses.first { $0.id == business.id } ?? business
            do throws(NativeBusinessRecords.AllocationError) {
                try NativeBusinessRecords.check(allocation, business: current, in: session.book ?? .init(), book: book)
            } catch {
                self.error = Self.message(error)
                return
            }
            // The check runs again on the book that is saved, so two quick saves cannot pass on a stale copy.
            let saved = await session.update { life in
                let index = try life.businessPosition(business.id)
                try NativeBusinessRecords.check(allocation, business: life.businesses[index], in: life, book: book)
                life.businesses[index].allocations.append(allocation)
            }
            if saved { dismiss() } else { error = "Could not save" }
        }

        private static func message(_ failure: NativeBusinessRecords.AllocationError) -> LocalizedStringKey {
            switch failure {
            case .chooseRecord: "Choose an eligible actual record."
            case .amount: "Enter a valid amount."
            case .exceedsRecord: "Allocation exceeds actual coverage"
            case .chooseClient: "Choose a client in this business."
            }
        }
    }

    /// The local CSV export of the allocations. Hidden mode offers no export. Nothing is filed or sent.
    struct NativeBusinessExportSheet: View {
        @Environment(\.nativeSharingSession) private var sharing
        let session: NativeLifeSession
        let business: NativeBusiness
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var bytes: Data?
        @State private var exporting = false
        @State private var outcome: LocalizedStringKey?
        @AccessibilityFocusState private var outcomeFocused: Bool

        var body: some View {
            NavigationStack {
                Form {
                    if hidden {
                        Text.shell("Amounts are hidden").accessibilityIdentifier("native.life.export.hidden")
                    } else if let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) {
                        content(book: book, today: today)
                    }
                    if let outcome {
                        Text.shell(outcome).accessibilityFocused($outcomeFocused)
                            .accessibilityIdentifier("native.life.export.outcome")
                    }
                }
                .navigationTitle(Text.shell("Export business records"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Close")
                        }
                    }
                }
                .fileExporter(
                    isPresented: $exporting, document: NativeDataFileDocument(bytes: bytes ?? Data()),
                    contentTypes: [.commaSeparatedText], defaultFilename: NativeBusinessCSVEncoder.filename
                ) { result in
                    outcome = (try? result.get()) == nil ? "The file was not saved." : "Saved"
                } onCancellation: {
                }
                .onChange(of: outcome) { _, _ in outcomeFocused = true }
            }
        }

        /// The row count and Save CSV. The rows are the included allocations, checked against every business.
        @ViewBuilder private func content(book: LedgerBook, today: FinancialDate) -> some View {
            let life = session.book ?? .init(businesses: [business])
            let count = NativeBusinessCSVEncoder.rowCount(business, in: life, book: book, today: today)
            Section {
                Text.shell("\(count) business rows")
                    .accessibilityIdentifier("native.life.export.count")
                Text.shell("The CSV is readable. It contains record names, clients, and labels.")
            }
            Section {
                if sharing?.access?.allows(.export, at: Date()) == false {
                    Text.shell("Your role does not allow this.")
                        .accessibilityIdentifier("native.life.export.denied")
                } else {
                    NativeLifePrimaryButton(title: "Save CSV", identifier: "native.life.export.save") {
                        bytes = NativeBusinessCSVEncoder.encode(business, in: life, book: book, today: today)
                        exporting = true
                    }
                }
            }
        }
    }
#endif
