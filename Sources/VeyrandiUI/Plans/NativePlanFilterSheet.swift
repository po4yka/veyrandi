#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Plan filters are a sheet-local draft until Apply. Apply stays off while the end is before the start, and the
    /// results do not change until Apply.
    struct NativePlanFilterSheet: View {
        @Binding private var filters: NativePlanDiscovery.Filters
        @State private var draft: NativePlanDiscovery.Filters
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss

        init(filters: Binding<NativePlanDiscovery.Filters>) {
            _filters = filters
            _draft = State(initialValue: filters.wrappedValue)
        }

        var body: some View {
            NavigationStack {
                Form {
                    typeSection
                    dateSection
                    archiveSection
                    clearSection
                }
                .navigationTitle(Text.shell("Plan filters"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            filters = draft
                            dismiss()
                        } label: {
                            Text.shell("Apply filters")
                        }
                        .disabled(invalid)
                        .accessibilityIdentifier("native.plans.filters.apply")
                    }
                }
            }
        }

        private var typeSection: some View {
            Section {
                Picker(selection: single(\.kinds)) {
                    Text.shell("Any value").tag(PlanKind?.none)
                    ForEach(NativePlanText.kinds, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.kind($0))).tag(Optional($0))
                    }
                } label: {
                    Text.shell("Plan type")
                }
                Picker(selection: single(\.statuses)) {
                    Text.shell("Any value").tag(NativePlanStatus?.none)
                    ForEach(NativePlanText.statuses, id: \.self) {
                        Text.shell(LocalizedStringKey(NativePlanText.status($0))).tag(Optional($0))
                    }
                } label: {
                    Text.shell("Plan status")
                }
                Picker(selection: $draft.category) {
                    Text.shell("Any value").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: $0.name).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
                }
            }
        }

        private var dateSection: some View {
            Section {
                Toggle(isOn: dated(\.from)) { Text.shell("Date from") }
                if draft.from != nil {
                    DatePicker(selection: day(\.from), displayedComponents: .date) { Text.shell("Date from") }
                        .labelsHidden()
                }
                Toggle(isOn: dated(\.through)) { Text.shell("Date through") }
                if draft.through != nil {
                    DatePicker(selection: day(\.through), displayedComponents: .date) {
                        Text.shell("Date through")
                    }
                    .labelsHidden()
                }
            } footer: {
                if invalid {
                    Text.shell("The end is before the start.")
                        .accessibilityIdentifier("native.plans.filters.error")
                } else {
                    Text.shell("Dates match the target date of a plan.")
                }
            }
        }

        private var archiveSection: some View {
            Section {
                Picker(selection: $draft.archive) {
                    Text.shell("Current plans").tag(NativePlanDiscovery.ArchiveVisibility.current)
                    Text.shell("Include archived").tag(NativePlanDiscovery.ArchiveVisibility.includeArchived)
                    Text.shell("Archived plans").tag(NativePlanDiscovery.ArchiveVisibility.archivedOnly)
                } label: {
                    Text.shell("Archive visibility")
                }
            }
        }

        private var clearSection: some View {
            Section {
                Button {
                    draft = .init()
                } label: {
                    Text.shell("Clear filters")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plans.filters.clear")
            }
        }

        private var invalid: Bool { (try? draft.validate()) == nil }

        /// The pickers choose one value or every value; the filter keeps a set.
        private func single<Value: Hashable>(
            _ path: WritableKeyPath<NativePlanDiscovery.Filters, Set<Value>?>
        ) -> Binding<Value?> {
            Binding(
                get: { draft[keyPath: path]?.first },
                set: { draft[keyPath: path] = $0.map { [$0] } })
        }

        private func dated(_ path: WritableKeyPath<NativePlanDiscovery.Filters, FinancialDate?>) -> Binding<Bool> {
            Binding(
                get: { draft[keyPath: path] != nil },
                set: { draft[keyPath: path] = $0 ? NativeFinancialDay.current(referenceDate) : nil })
        }

        private func day(_ path: WritableKeyPath<NativePlanDiscovery.Filters, FinancialDate?>) -> Binding<Date> {
            Binding(
                get: { draft[keyPath: path].flatMap(NativeFinancialDay.display) ?? Date() },
                set: { draft[keyPath: path] = NativeFinancialDay.from($0) })
        }
    }
#endif
