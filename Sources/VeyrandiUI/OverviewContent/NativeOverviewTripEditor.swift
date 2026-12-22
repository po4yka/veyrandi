#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewTripEditor: View {
        private enum SaveFailure: Equatable { case name, currency, budget, validation, save }
        let original: NativeOverviewTrip?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette
        @State private var tripID: UUID
        @State private var name: String
        @State private var start: Date
        @State private var end: Date
        @State private var currencyCode: String?
        @State private var budget: String
        @State private var links: Set<UUID>
        @State private var reviewedLinks: Set<UUID>
        @State private var failure: SaveFailure?
        @State private var initialized = false
        @State private var editRevision: Revision?
        @FocusState private var focused: String?

        init(original: NativeOverviewTrip?, now: Date) {
            self.original = original
            _tripID = State(initialValue: original?.id ?? UUID())
            _name = State(initialValue: original?.definition.name ?? "")
            _start = State(
                initialValue: original.flatMap { NativeFinancialDay.display($0.definition.dates.start) } ?? now)
            _end = State(
                initialValue: original.flatMap { NativeFinancialDay.display($0.definition.dates.end) } ?? now)
            _currencyCode = State(initialValue: original?.definition.budget.currency.code)
            _budget = State(initialValue: original?.definition.budget.amount.canonicalString ?? "")
            _links = State(initialValue: original?.linkedEventIDs ?? [])
            _reviewedLinks = State(initialValue: original?.linkedEventIDs ?? [])
        }

        var body: some View { NavigationStack { editor } }

        private var editor: some View {
            LumenForm {
                if hidden {
                    Text.shell("Amounts are hidden")
                    Button {
                        shell.setAmountsHidden(false)
                    } label: {
                        Text.shell("Show amounts")
                    }
                }
                fields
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
                            let currentLinks = current.trips.first { $0.id == tripID }?.linkedEventIDs ?? []
                            links.formUnion(currentLinks.subtracting(reviewedLinks))
                            reviewedLinks = currentLinks
                            editRevision = current.revision; failure = nil
                        } label: {
                            Text.shell("Use current version for these inputs")
                        }
                    }
                }
                if textSize.isAccessibilitySize {
                    reason
                    saveButton
                }
            }
            .accessibilityIdentifier("native.overview.trip.editor")
            .navigationTitle(Text.shell(original == nil ? "New trip or event" : "Edit trip or event"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let identifier = focused {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            focused = nil
                        } label: {
                            Text.shell("Done")
                        }
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityIdentifier(identifier + ".done")
                    }
                }
            }
            .safeAreaBar(edge: .bottom) {
                if !textSize.isAccessibilitySize && focused == nil {
                    VStack(spacing: 0) {
                        reason.padding(.horizontal).padding(.top, 8)
                        saveButton
                    }
                }
            }
            .modifier(
                NativeDraftCancellation(
                    fields: { [name, start, end, currencyCode, budget, links] },
                    busy: content?.isSaving == true, dismiss: dismiss, prepare: prepare)
            )
            .onChange(of: start) { _, day in end = max(end, day) }
        }

        private func prepare() {
            guard !initialized else { return }
            initialized = true
            editRevision = content?.value?.revision
            currencyCode = currencyCode ?? currency?.value?.reportingCurrency?.code
            if let original {
                budget = NativeOverviewInputText.number(original.definition.budget.amount, locale: locale)
            }
        }

        private var fields: some View {
            Group {
                Section {
                    NativeOverviewPrivateField(
                        title: "Name", text: $name, identifier: "native.overview.trip.name", focus: $focused,
                        style: .bare)
                    DatePicker(selection: $start, displayedComponents: .date) { Text.shell("Starts") }
                    DatePicker(selection: $end, in: start..., displayedComponents: .date) { Text.shell("Ends") }
                    Picker(selection: $currencyCode) {
                        Text.shell("Choose").tag(Optional<String>.none)
                        NativeCurrencyOptions(identifier: "native.overview.trip.currency")
                    } label: {
                        Text.shell("Currency")
                    }
                    .accessibilityIdentifier("native.overview.trip.currency")
                    NativeOverviewPrivateField(
                        title: "Budget", text: $budget, identifier: "native.overview.trip.budget",
                        focus: $focused, decimal: true, style: .row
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
    }

    extension NativeOverviewTripEditor {
        @ViewBuilder private var reason: some View {
            if let text = reasonText {
                Text.shell(text)
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.overview.trip.error")
            }
        }

        private var reasonText: LocalizedStringKey? {
            switch failure {
            case .name: "Enter a name."
            case .currency: "Choose a currency."
            case .budget: "Enter a budget."
            case .validation: "Check the name, currency, budget and dates."
            case .save, nil: nil
            }
        }

        private var saveButton: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell("Save")
                    .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction()
            .disabled(content?.isSaving != false)
            .accessibilityIdentifier("native.overview.trip.save").padding()
        }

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
            guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { failure = .name; return }
            guard let currency = currencyCode.flatMap(Currency.init(supportedCode:)) else {
                failure = .currency; return
            }
            let amount: Money
            do {
                amount = try LocalizedMoneyInput.parse(budget, currency: currency, locale: locale)
            } catch {
                failure = .budget; return
            }
            do {
                let saved = content.value?.trips.first(where: { $0.id == tripID })
                let trip = try NativeOverviewTrip(
                    id: tripID,
                    definition: .init(
                        name: name, dates: .init(start: first, end: last),
                        budget: amount),
                    linkedEventIDs: links, isClosed: saved?.isClosed ?? false,
                    evenExpenseIDs: (saved?.evenExpenseIDs ?? []).intersection(links)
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
            LumenList {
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
