#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// An editor owns its input until the scoped store acknowledges saving it.
    struct NativeOverviewTripEditor: View {
        private enum SaveFailure: Equatable { case validation, save }
        let original: NativeOverviewTrip?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var tripID: UUID
        @State private var name: String
        @State private var kind: ContextKind
        @State private var start: Date
        @State private var end: Date
        @State private var currencyCode: String
        @State private var budget: String
        @State private var links: Set<UUID>
        @State private var reviewedLinks: Set<UUID>
        @State private var failure: SaveFailure?
        @State private var initialized = false
        @State private var editRevision: Revision?
        @FocusState private var focused: String?

        init(original: NativeOverviewTrip?) {
            self.original = original
            _tripID = State(initialValue: original?.id ?? UUID())
            _name = State(initialValue: original?.definition.name ?? "")
            _kind = State(initialValue: original?.definition.kind ?? .trip)
            _start = State(
                initialValue: original.flatMap { NativeFinancialDay.display($0.definition.dates.start) } ?? Date())
            _end = State(
                initialValue: original.flatMap { NativeFinancialDay.display($0.definition.dates.end) } ?? Date())
            _currencyCode = State(initialValue: original?.definition.budget.currency.code ?? "EUR")
            _budget = State(initialValue: original?.definition.budget.amount.canonicalString ?? "")
            _links = State(initialValue: original?.linkedEventIDs ?? [])
            _reviewedLinks = State(initialValue: original?.linkedEventIDs ?? [])
        }

        var body: some View { NavigationStack { editor } }

        private var editor: some View {
            Form {
                if hidden {
                    Text.shell("Amounts are hidden")
                    Button {
                        shell.setAmountsHidden(false)
                    } label: {
                        Text.shell("Show amounts")
                    }
                }
                fields
                if failure == .validation {
                    Text.shell("Check the name, currency code, nonnegative budget, and date order.")
                        .accessibilityIdentifier("native.overview.trip.error")
                }
                if failure == .save {
                    Text.shell("The trip could not be saved. Your inputs are kept.")
                        .accessibilityIdentifier("native.overview.trip.error")
                    Button {
                        Task { await content?.load() }
                    } label: {
                        Text.shell("Reload saved Overview")
                    }
                    if let current = content?.value, current.revision != editRevision {
                        if current.trips.contains(where: { $0.id == tripID }) {
                            NavigationLink {
                                NativeOverviewTripDetail(tripID: tripID)
                            } label: {
                                Text.shell("Review saved trip or event")
                            }
                        }
                        Button {
                            // Keep links added since the last explicit review without restoring a user's unlink.
                            let currentLinks = current.trips.first { $0.id == tripID }?.linkedEventIDs ?? []
                            links.formUnion(currentLinks.subtracting(reviewedLinks))
                            reviewedLinks = currentLinks
                            editRevision = current.revision; failure = nil
                        } label: {
                            Text.shell("Use current version for these inputs")
                        }
                    }
                }
            }
            .accessibilityIdentifier("native.overview.trip.editor")
            .navigationTitle(Text.shell(original == nil ? "New trip or event" : "Edit trip or event"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Cancel")
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                ToolbarItemGroup(placement: .confirmationAction) {
                    if let identifier = focused {
                        Button {
                            focused = nil
                        } label: {
                            Text.shell("Done")
                        }
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityIdentifier(identifier + ".done")
                    }
                    Button {
                        Task { await save() }
                    } label: {
                        Text.shell("Save")
                    }
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    .disabled(content?.isSaving != false)
                    .accessibilityIdentifier("native.overview.trip.save")
                }
            }
            .interactiveDismissDisabled()
            .onAppear {
                guard !initialized else { return }
                initialized = true
                editRevision = content?.value?.revision
                if let original {
                    budget = NativeOverviewInputText.number(original.definition.budget.amount, locale: locale)
                }
            }
        }

        private var fields: some View {
            Group {
                Section {
                    NativeOverviewPrivateField(
                        title: "Name", text: $name, identifier: "native.overview.trip.name", focus: $focused)
                    Picker(selection: $kind) {
                        Text.shell("Trip").tag(ContextKind.trip)
                        Text.shell("Event").tag(ContextKind.event)
                        Text.shell("Relocation").tag(ContextKind.relocation)
                        Text.shell("Renovation").tag(ContextKind.renovation)
                        Text.shell("Other").tag(ContextKind.other)
                    } label: {
                        Text.shell("Context type")
                    }
                    DatePicker(selection: $start, displayedComponents: .date) { Text.shell("Start date") }
                    DatePicker(selection: $end, displayedComponents: .date) { Text.shell("End date") }
                    NativeInvestmentFieldLayout {
                        Text.shell("Currency code").fixedSize(horizontal: false, vertical: true)
                        TextField(text: $currencyCode) { Text.shell("Currency code") }
                            .textInputAutocapitalization(.characters).autocorrectionDisabled()
                            .accessibilityLabel(Text.shell("Currency code"))
                    }
                    NativeOverviewPrivateField(
                        title: "Planned budget", text: $budget, identifier: "native.overview.trip.budget",
                        focus: $focused,
                        decimal: true
                    )
                }
                Section {
                    NavigationLink {
                        NativeOverviewTripLinkPicker(selection: $links)
                    } label: {
                        Text.shell("Link existing records")
                    }
                    .accessibilityIdentifier("native.overview.trip.link")
                } footer: {
                    Text.shell(
                        "Linking a record changes no account balance. One record can belong to more than one trip.")
                }
            }
        }

        /// The saved extras. A plan by category in another currency than the new budget leaves the trip.
        static func extras(_ saved: NativeTripExtras?, currency: Currency) -> NativeTripExtras {
            guard let saved else { return .none }
            return .init(
                travelCurrency: saved.travelCurrency, sharing: saved.sharing,
                categoryPlan: saved.categoryPlan.filter { $0.planned.currency == currency })
        }

        private func save() async {
            failure = nil
            guard let content, let read = ledger.financialRead, let editRevision else { failure = .save; return }
            guard let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end) else {
                failure = .validation; return
            }
            do {
                let currency = try Currency(
                    code: currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())
                let amount = try LocalizedMoneyInput.parse(budget, currency: currency, locale: locale)
                let saved = content.value?.trips.first(where: { $0.id == tripID })
                let trip = try NativeOverviewTrip(
                    id: tripID,
                    definition: .init(name: name, kind: kind, dates: .init(start: first, end: last), budget: amount),
                    linkedEventIDs: links, isClosed: saved?.isClosed ?? false
                ).with(extras: Self.extras(saved?.extras, currency: currency))
                if await content.saveTrip(trip, read: read, expectedRevision: editRevision) {
                    dismiss()
                } else {
                    failure = .save
                }
            } catch { failure = .validation }
        }
    }

    struct NativeOverviewTripLinkPicker: View {
        @Binding var selection: Set<UUID>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dynamicTypeSize) private var textSize
        private var unavailable: [UUID] {
            selection.subtracting(
                ledger.book?.events.filter { $0.metadata.state.hasFinancialEffect }.map { $0.id.rawValue } ?? []
            )
            .sorted { $0.uuidString < $1.uuidString }
        }
        var body: some View {
            List {
                ForEach(ledger.book?.events.filter { $0.metadata.state.hasFinancialEffect } ?? [], id: \.id) { event in
                    if textSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 8) {
                            NativeTransactionRow(event: event)
                                .accessibilityHidden(true)
                            linkToggle(event)
                                .labelsHidden()
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .accessibilityElement(children: .contain)
                    } else {
                        linkToggle(event)
                    }
                }
                if ledger.book?.events.isEmpty == true { Text.shell("No matching records") }
                ForEach(unavailable, id: \.self) { id in
                    Button {
                        selection.remove(id)
                    } label: {
                        Text.shell("Unlink unavailable record")
                    }
                }
            }
            .navigationTitle(Text.shell("Link existing records"))
            .accessibilityIdentifier("native.overview.trip.links")
        }

        private func linkToggle(_ event: LedgerEvent) -> some View {
            Toggle(
                isOn: Binding(
                    get: { selection.contains(event.id.rawValue) },
                    set: { selected in
                        if selected {
                            selection.insert(event.id.rawValue)
                        } else {
                            selection.remove(event.id.rawValue)
                        }
                    })
            ) {
                NativeTransactionRow(event: event)
            }
            .accessibilityIdentifier("native.overview.trip.link.\(event.id.rawValue.uuidString)")
        }
    }
#endif
