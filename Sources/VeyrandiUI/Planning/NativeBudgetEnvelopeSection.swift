#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The category envelopes of the budget editor. Removing an envelope changes the draft only; Save writes it.
    struct NativeBudgetEnvelopeSection: View {
        @Binding var envelopes: [NativeBudgetEnvelopeInput]
        @Binding var texts: [EntityID<BudgetRule>: String]
        var focused: FocusState<String?>.Binding
        @Binding var typedFields: Set<String>
        /// The Save reason of each envelope, shown below its limit.
        var reasons: [EntityID<BudgetRule>: String] = [:]
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var choosing = false
        @State private var removing: NativeBudgetEnvelopeInput?
        @AccessibilityFocusState private var spoken: String?

        static func rowID(_ category: EntityID<VeyrandiCore.Category>) -> String {
            "native.budget.envelope." + category.rawValue.uuidString
        }

        static func fieldID(_ category: EntityID<VeyrandiCore.Category>) -> String { rowID(category) + ".limit" }

        var body: some View {
            Section {
                ForEach(envelopes, id: \.ruleID) { envelope in row(envelope) }
                Button {
                    choosing = true
                } label: {
                    Label {
                        Text.shell("Add an envelope")
                    } icon: {
                        Image(systemName: "plus")
                    }
                }
                .accessibilityFocused($spoken, equals: "native.budget.envelope.add")
                .accessibilityIdentifier("native.budget.envelope.add").nativeWriteControl()
                // Presentations sit on the buttons: on a form section they do not present reliably.
                .sheet(isPresented: $choosing) {
                    NativeBudgetEnvelopeCategoryPicker(options: available, taken: takenNames) {
                        add($0)
                    } create: {
                        addTyped($0)
                    }
                }
            } header: {
                Text.shell("Envelopes")
            }
        }

        private func row(_ envelope: NativeBudgetEnvelopeInput) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                limitRow(envelope)
                if let reason = reasons[envelope.ruleID] {
                    Text(verbatim: reason).font(.footnote)
                        .foregroundStyle(Color("OverviewNegative", bundle: .module))
                        .accessibilityIdentifier(Self.rowID(envelope.categoryID) + ".reason")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityFocused($spoken, equals: Self.rowID(envelope.categoryID))
            .accessibilityIdentifier(Self.rowID(envelope.categoryID))
        }

        private func limitRow(_ envelope: NativeBudgetEnvelopeInput) -> some View {
            HStack {
                NativeBudgetMoneyField(
                    label: Text(verbatim: name(envelope.categoryID)),
                    text: Binding(
                        get: { texts[envelope.ruleID] ?? "" }, set: { texts[envelope.ruleID] = $0 }),
                    identifier: Self.fieldID(envelope.categoryID), focused: focused, typedFields: $typedFields)
                Button(role: .destructive) {
                    removing = envelope
                } label: {
                    Image(systemName: "minus.circle").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text.shell("Remove \(name(envelope.categoryID)) envelope"))
                .accessibilityIdentifier(Self.rowID(envelope.categoryID) + ".remove")
                .confirmationDialog(
                    Text.shell("Remove this envelope?"),
                    isPresented: Binding(
                        get: { removing == envelope }, set: { if !$0, removing == envelope { removing = nil } }),
                    titleVisibility: .visible
                ) {
                    Button(role: .destructive) {
                        remove(envelope)
                    } label: {
                        Text.shell("Remove envelope")
                    }
                    .accessibilityIdentifier("native.budget.envelope.remove.confirm")
                    Button(role: .cancel) {
                    } label: {
                        Text.shell("Cancel")
                    }
                } message: {
                    Text.shell("The limit is removed. Your records and categories stay.")
                }
            }
        }

        private var available: [NativeBudgetEnvelopeCategories.Option] {
            guard let read = ledger.financialRead else { return [] }
            return NativeBudgetEnvelopeCategories.available(read: read, excluding: Set(envelopes.map(\.categoryID)))
        }

        /// The names that a typed category cannot take, in lower case: each active category and each typed name
        /// of this draft. The save refuses them (`NativeBudgetPreparation`), so the picker does not offer them.
        private var takenNames: Set<String> {
            let saved = ledger.book?.catalog.categories.filter { $0.metadata.state.isActive }.map(\.name) ?? []
            return Set((saved + envelopes.compactMap(\.newCategoryName)).map { $0.lowercased() })
        }

        private func name(_ category: EntityID<VeyrandiCore.Category>) -> String {
            ledger.book?.catalog.categories.first { $0.id == category }?.name
                ?? envelopes.first { $0.categoryID == category }?.newCategoryName ?? ""
        }

        /// A typed category: the save creates it with the budget.
        private func addTyped(_ name: String) {
            let envelope = NativeBudgetEnvelopeInput(categoryID: .init(), newCategoryName: name)
            envelopes.append(envelope); texts[envelope.ruleID] = ""
            focused.wrappedValue = Self.fieldID(envelope.categoryID)
        }

        private func add(_ category: EntityID<VeyrandiCore.Category>) {
            guard !envelopes.contains(where: { $0.categoryID == category }) else { return }
            let envelope = NativeBudgetEnvelopeInput(categoryID: category)
            envelopes.append(envelope); texts[envelope.ruleID] = ""
            focused.wrappedValue = Self.fieldID(category)
        }

        /// Focus moves to the next envelope, else the previous one, else Add, so VoiceOver keeps its place.
        private func remove(_ envelope: NativeBudgetEnvelopeInput) {
            guard let index = envelopes.firstIndex(of: envelope) else { return }
            envelopes.remove(at: index); texts[envelope.ruleID] = nil
            typedFields.remove(Self.fieldID(envelope.categoryID))
            if focused.wrappedValue == Self.fieldID(envelope.categoryID) { focused.wrappedValue = nil }
            let next = index < envelopes.count ? envelopes[index] : envelopes.last
            spoken = next.map { Self.rowID($0.categoryID) } ?? "native.budget.envelope.add"
        }
    }

    /// The categories that can get a new envelope. Choosing one closes the list.
    struct NativeBudgetEnvelopeCategoryPicker: View {
        let options: [NativeBudgetEnvelopeCategories.Option]
        /// Lower-case names that a new category cannot take.
        var taken: Set<String> = []
        let choose: (EntityID<VeyrandiCore.Category>) -> Void
        /// Adds an envelope for a new category with the typed name.
        let create: (String) -> Void
        @Environment(\.dismiss) private var dismiss
        @State private var typed = ""

        private var typedName: String? {
            let name = typed.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, name.count <= 80, !taken.contains(name.lowercased()),
                !options.contains(where: { $0.name.lowercased() == name.lowercased() })
            else { return nil }
            return name
        }

        var body: some View {
            NavigationStack {
                List {
                    Section {
                        TextField(text: $typed) { Text.shell("New category") }
                            .accessibilityIdentifier("native.budget.envelope.category.new")
                        Button {
                            if let typedName { create(typedName); dismiss() }
                        } label: {
                            Text.shell("Add category")
                        }
                        .disabled(typedName == nil)
                        .accessibilityIdentifier("native.budget.envelope.category.create")
                    }
                    if options.isEmpty {
                        Text.shell("All categories have an envelope.")
                            .accessibilityIdentifier("native.budget.envelope.category.empty")
                    }
                    ForEach(options, id: \.id) { option in
                        Button {
                            choose(option.id); dismiss()
                        } label: {
                            Label {
                                Text(verbatim: option.name).foregroundStyle(Color.primary)
                            } icon: {
                                Image(systemName: "circle").foregroundStyle(.secondary).accessibilityHidden(true)
                            }
                        }
                        .accessibilityIdentifier("native.budget.envelope.category." + option.id.rawValue.uuidString)
                    }
                }
                .navigationTitle(Text.shell("Choose a category"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
        }
    }
#endif
