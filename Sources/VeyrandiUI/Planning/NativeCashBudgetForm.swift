#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCashBudgetForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @State private var input: NativeCashBudgetInput
        @State private var categoryKey: String?
        @State private var categoryName = ""
        @State private var anchorDate: Date
        @State private var horizonDate: Date
        @State private var cycleUnit: BudgetCycleUnit
        @State private var interval: Int
        @State private var submission: NativeCashBudgetSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @FocusState private var focused: String?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true }
        private var prepared: NativeCashBudgetPrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }

        init(input: NativeCashBudgetInput, locale: Locale) {
            _input = State(initialValue: input); inputLocale = locale
            _anchorDate = State(initialValue: NativeFinancialDay.display(input.anchor) ?? Date())
            _horizonDate = State(initialValue: NativeFinancialDay.display(input.horizonEnd) ?? Date())
            let cycle = BudgetCycleUnit.split(input.cycle)
            _cycleUnit = State(initialValue: cycle.0); _interval = State(initialValue: cycle.1)
            if case .existing(let category) = input.category {
                _categoryKey = State(initialValue: category.id.rawValue.uuidString)
            }
        }

        var body: some View {
            NavigationStack {
                Group { if saved { completion } else { editor } }
                    .navigationTitle(Text.shell(input.original == nil ? "New cash budget" : "Edit cash budget"))
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if !saved {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    askDiscard = true
                                } label: {
                                    Text.shell("Cancel")
                                }
                                .disabled(busy || failure == .unknownOutcome)
                            }
                            ToolbarItemGroup(placement: .keyboard) {
                                Spacer()
                                Button {
                                    focused = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.budget.cash.inputDone")
                            }
                        }
                    }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: input.currency) { _, _ in focused = nil }
            .onChange(of: categoryKey) { _, _ in focused = nil }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    dismiss()
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        private var editor: some View {
            Form {
                Section {
                    Text(verbatim: shell.space.name)
                    TextField(text: $input.name) { Text.shell("Name") }
                        .focused($focused, equals: "name").accessibilityIdentifier("native.budget.cash.name")
                    Picker(selection: currency) {
                        Text.shell("Choose currency").tag(Optional<String>.none)
                        NativeCurrencyOptions(identifier: "native.budget.cash.currency")
                    } label: {
                        Text.shell("Currency")
                    }
                    .disabled(input.original != nil).accessibilityIdentifier("native.budget.cash.currency")
                    categoryPicker
                    if categoryKey == "new" {
                        TextField(text: $categoryName) { Text.shell("Category name") }
                            .focused($focused, equals: "category").accessibilityIdentifier(
                                "native.budget.cash.categoryName")
                    }
                    scheduleFields
                }.disabled(busy || prepared != nil)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.budget.cash.form")
            .safeAreaInset(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(prepared == nil ? "Save" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && !hasFields))
                .accessibilityIdentifier("native.budget.cash.save").padding().background(.background)
            }
        }

        private var categoryPicker: some View {
            Picker(selection: $categoryKey) {
                Text.shell("Choose category").tag(Optional<String>.none)
                Text.shell("New category").tag(Optional("new"))
                    .accessibilityIdentifier("native.budget.cash.category.new")
                ForEach(categories, id: \.id) { category in
                    Text(verbatim: category.name).tag(Optional(category.id.rawValue.uuidString))
                }
            } label: {
                Text.shell("Category")
            }
            .accessibilityIdentifier("native.budget.cash.category")
        }

        private var scheduleFields: some View {
            Group {
                Picker(selection: $cycleUnit) {
                    ForEach(BudgetCycleUnit.allCases, id: \.self) { unit in
                        Text.shell(LocalizedStringKey(unit.rawValue)).tag(unit)
                    }
                } label: {
                    Text.shell("Repeat every")
                }
                Stepper(value: $interval, in: 1...1000) {
                    HStack {
                        Text.shell("Repeat every"); Text(interval, format: .number)
                    }
                }.accessibilityIdentifier("native.budget.cash.interval")
                DatePicker(selection: $anchorDate, displayedComponents: .date) { Text.shell("Anchor date") }
                    .accessibilityIdentifier("native.budget.cash.anchor")
                DatePicker(selection: $horizonDate, displayedComponents: .date) { Text.shell("Horizon end") }
                    .accessibilityIdentifier("native.budget.cash.horizon")
                Text.shell("Assignments reserve received cash without moving it.").font(.footnote).foregroundStyle(
                    .secondary)
            }
        }

        private var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the budget fields and current source. Your entries remain available.")
                if prepared != nil, failure != .unknownOutcome {
                    Button {
                        submission?.reviewAgain()
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }
        private var completion: some View {
            Form {
                Section { Text.shell("Cash budget saved").accessibilityIdentifier("native.budget.cash.saved") }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }.accessibilityIdentifier("native.budget.cash.done")
                }
            }
        }
    }

    extension NativeCashBudgetForm {
        private var currency: Binding<String?> {
            Binding(get: { input.currency?.code }, set: { input.currency = $0.flatMap { try? Currency(code: $0) } })
        }
        private var categories: [VeyrandiCore.Category] {
            ledger.book?.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income } ?? []
        }
        private var hasFields: Bool {
            input.currency != nil && !input.name.trimmingCharacters(in: .whitespaces).isEmpty
                && categoryKey != nil
                && (categoryKey != "new" || !categoryName.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        private func day(_ date: Date) -> FinancialDate? {
            let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return try? .init(year: year, month: month, day: day)
        }
        private func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativeCashBudgetSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let anchor = day(anchorDate), let end = day(horizonDate)
                    else { invalid = true; return }
                    input.anchor = anchor; input.horizonEnd = end; input.cycle = cycleUnit.cycle(interval)
                    if categoryKey == "new" {
                        input.category = .named(categoryName)
                    } else if let category = categories.first(where: { $0.id.rawValue.uuidString == categoryKey }) {
                        input.category = .existing(category)
                    } else {
                        input.category = nil
                    }
                    let review = try NativeCashBudgetPreparation.prepare(
                        input, read: read, deviceID: ledger.deviceID, at: Date())
                    guard model.prepare(review) else { invalid = true; return }
                }
                focused = nil; invalid = false
                Task { await model.submit(at: Date()) }
            } catch { invalid = true }
        }
    }

    struct CashBudgetEditorRoute: Identifiable {
        let input: NativeCashBudgetInput
        var id: UUID { input.operationID }
    }
#endif
