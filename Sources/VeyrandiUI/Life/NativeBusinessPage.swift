#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One business: its summary, clients, and source allocations, with the local CSV export.
    struct NativeBusinessPage: View {
        let businessID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var sheet: NativeBusinessSheet?
        @State private var retry: NativeLifeRetry?

        private var business: NativeBusiness? { life?.book?.businesses.first { $0.id == businessID } }
        private var saving: Bool { life?.isSaving ?? true }
        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }

        var body: some View {
            List {
                if let business, let book = ledger.book, let lifeBook = life?.book, let today {
                    let read = NativeBusinessRecords.read(business, in: lifeBook, book: book, today: today)
                    summarySection(business, read: read, summary: summary(business, life: lifeBook, today: today))
                    clientsSection(business)
                    allocationsSection(business, book: book, read: read)
                    actionsSection(business)
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text(verbatim: business?.name ?? ""))
            .accessibilityIdentifier("native.life.business")
            .sheet(item: $sheet) { kind in
                if let life, let business {
                    switch kind {
                    case .client: NativeBusinessClientForm(session: life, businessID: business.id)
                    case .allocation: NativeBusinessAllocationForm(session: life, business: business)
                    case .export: NativeBusinessExportSheet(session: life, business: business)
                    case .edit: NativeBusinessForm(session: life, existing: business)
                    }
                }
            }
            .nativeLifeWriteFailure($retry, session: life)
        }

        private func summary(
            _ business: NativeBusiness, life: NativeLifeBook, today: FinancialDate
        ) -> NativeBusinessRecords.Summary? {
            guard let book = ledger.book else { return nil }
            return (try? NativeBusinessRecords.summary(business, in: life, book: book, today: today)) ?? nil
        }

        /// The totals show Unavailable while an allocation has a gap; each gap is named once.
        private func summarySection(
            _ business: NativeBusiness, read: NativeBusinessRecords.Read, summary: NativeBusinessRecords.Summary?
        ) -> some View {
            Section {
                NativeLifeMoneyRow(title: "Income", value: summary?.income, identifier: "native.life.business.income")
                NativeLifeMoneyRow(
                    title: "Expenses", value: summary?.expenses, identifier: "native.life.business.expenses")
                NativeLifeMoneyRow(title: "Profit", value: summary?.profit, identifier: "native.life.business.profit")
                ForEach(read.kinds, id: \.self) { gap in
                    Text.shell(NativeBusinessText.gap(gap))
                        .accessibilityIdentifier("native.life.business.gap")
                }
            } header: {
                Text.shell("Business summary")
            } footer: {
                Text.shell("From source allocations only. Nothing is filed or sent.")
            }
        }

        private func clientsSection(_ business: NativeBusiness) -> some View {
            Section {
                ForEach(business.clients) { client in
                    Text(verbatim: client.name)
                        .accessibilityIdentifier("native.life.client.\(client.id.uuidString)")
                }
                Button {
                    sheet = .client
                } label: {
                    Text.shell("Add client").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.client.add").nativeWriteControl()
            } header: {
                Text.shell("Clients")
            }
        }

        private func allocationsSection(
            _ business: NativeBusiness, book: LedgerBook, read: NativeBusinessRecords.Read
        ) -> some View {
            Section {
                ForEach(business.allocations) { allocation in
                    NativeBusinessAllocationRow(
                        business: business, allocation: allocation, book: book, gap: read.gaps[allocation.id]
                    ) {
                        Task { retry = await life?.write { try $0.unlink(allocation.id, businessID: businessID) } }
                    }
                    .disabled(saving)
                }
                Button {
                    sheet = .allocation
                } label: {
                    Text.shell("Allocate source record").frame(minHeight: 44)
                }
                .disabled(ledger.book == nil)
                .accessibilityIdentifier("native.life.allocation.add").nativeWriteControl()
            } header: {
                Text.shell("Source allocations")
            }
        }

        private func actionsSection(_ business: NativeBusiness) -> some View {
            Section {
                Button {
                    sheet = .export
                } label: {
                    Text.shell("Export business records").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.business.export")
                Button {
                    sheet = .edit
                } label: {
                    Text.shell("Edit business context").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.business.edit").nativeWriteControl()
                Button {
                    Task { retry = await life?.write { try $0.toggleArchive(businessID: businessID) } }
                } label: {
                    Text.shell(business.archived ? "Restore" : "Archive").frame(minHeight: 44)
                }
                .disabled(saving)
                .accessibilityIdentifier("native.life.business.archive").nativeWriteControl()
            }
        }
    }

    enum NativeBusinessSheet: String, Identifiable {
        case client, allocation, export, edit
        var id: String { rawValue }
    }

    /// One allocation: the source record, its type, client, classification, and amount, with Unlink allocation.
    struct NativeBusinessAllocationRow: View {
        let business: NativeBusiness
        let allocation: NativeBusinessAllocation
        let book: LedgerBook
        /// Why the allocation is not in the summary and the CSV, or nil when it is included or dated later.
        let gap: NativeBusinessRecords.Gap?
        let unlink: () -> Void

        var body: some View {
            let event = book.events.first { $0.id == allocation.event }
            VStack(alignment: .leading, spacing: 4) {
                if let event {
                    Text(
                        verbatim: NativeLifeFormat.day(event.dates.financialDate) + " \u{00B7} "
                            + NativeBusinessRecords.title(of: event, in: book))
                } else {
                    Text.shell("Source record unavailable")
                }
                if let gap, event != nil {
                    Text.shell(NativeBusinessText.gap(gap)).font(.footnote).foregroundStyle(.secondary)
                }
                Text.shell(NativeBusinessText.purpose(allocation.purpose)).font(.footnote).foregroundStyle(.secondary)
                if let client = business.clients.first(where: { $0.id == allocation.client }) {
                    Text(verbatim: client.name).font(.footnote).foregroundStyle(.secondary)
                }
                Text.shell(NativeBusinessText.classification(allocation.classification))
                    .font(.footnote).foregroundStyle(.secondary)
                NativeLifeMoneyRow(title: "Allocated amount", value: allocation.amount)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAction(named: Text.shell("Unlink allocation"), unlink)
            .swipeActions {
                Button(role: .destructive, action: unlink) { Text.shell("Unlink allocation") }
            }
            .contextMenu {
                Button(role: .destructive, action: unlink) { Text.shell("Unlink allocation") }
            }
            .accessibilityIdentifier("native.life.allocation.\(allocation.id.uuidString)")
        }
    }

    enum NativeBusinessText {
        static func gap(_ gap: NativeBusinessRecords.Gap) -> LocalizedStringKey {
            switch gap {
            case .sourceUnavailable: "Source record unavailable"
            case .exceedsCoverage: "Allocation exceeds actual coverage"
            }
        }

        static func purpose(_ purpose: BusinessPurpose) -> LocalizedStringKey {
            switch purpose {
            case .income: "Income"
            case .expense: "Expense"
            case .assetPurchase: "Asset purchase"
            case .reimbursement: "Reimbursement"
            }
        }

        static func classification(_ value: NativeBusinessAllocation.Classification) -> LocalizedStringKey {
            switch value {
            case .taxable: "Taxable"
            case .excluded: "Excluded"
            case .unclassified: "Unclassified"
            }
        }
    }

    extension NativeLifeBook {
        mutating func unlink(_ allocationID: UUID, businessID: UUID) throws {
            businesses[try businessPosition(businessID)].allocations.removeAll { $0.id == allocationID }
        }

        mutating func toggleArchive(businessID: UUID) throws {
            businesses[try businessPosition(businessID)].archived.toggle()
        }

        func businessPosition(_ businessID: UUID) throws -> Int {
            guard let index = businesses.firstIndex(where: { $0.id == businessID }) else {
                throw DomainValidationError.missingReference("business")
            }
            return index
        }
    }
#endif
