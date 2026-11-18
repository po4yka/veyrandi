#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCurrencyRateEditor: View {
        let session: NativeCurrencySession
        let selection: NativeManualRateEditorSelection
        let inputLocale: Locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var sourceCode: String?
        @State private var destinationCode: String?
        @State private var date: Date
        @State private var originalDate: Date
        @State private var rate = ""
        @State private var failed = false
        @State private var discard = false
        @State private var typedWhileFocused = false
        @State private var observedAt = Date()
        @State private var basisID = EntityID<ExchangeRateBasis>()
        @FocusState private var focused: Bool
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        init(session: NativeCurrencySession, selection: NativeManualRateEditorSelection, inputLocale: Locale) {
            self.session = session
            self.selection = selection
            self.inputLocale = inputLocale
            _sourceCode = State(initialValue: selection.source)
            _destinationCode = State(initialValue: selection.destination)
            let initialDate = selection.day.flatMap { NativeFinancialDay.display($0) } ?? Date()
            _date = State(initialValue: initialDate)
            _originalDate = State(initialValue: initialDate)
        }

        var body: some View {
            NavigationStack {
                form
                    // A new rate starts on the day of the book: the example has its own today, and a rate dated
                    // after it would not apply there.
                    .onAppear {
                        guard selection.day == nil, date == originalDate, let referenceDate,
                            let today = NativeFinancialDay.current(referenceDate).flatMap(NativeFinancialDay.display)
                        else { return }
                        date = today
                        originalDate = today
                    }
                    .navigationTitle(
                        Text.shell(selection.previous == nil ? "Add a manual rate" : "Edit the manual rate")
                    )
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                if dirty { discard = true } else { dismiss() }
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(session.isSaving)
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                Task { await save() }
                            } label: {
                                Text.shell("Save")
                            }
                            .disabled(prepared == nil || session.isSaving || session.isLoading)
                            .accessibilityIdentifier("native.settings.manualRate.save")
                        }
                    }
                    .interactiveDismissDisabled(dirty || session.isSaving)
                    .confirmationDialog(Text.shell("Discard manual rate changes?"), isPresented: $discard) {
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
        }

        private var form: some View {
            Form {
                if let previous = selection.previous {
                    Section {
                        NativeManualRateSummary(basis: previous)
                    } header: {
                        Text.shell("Current rate")
                    }
                }
                Section {
                    currencyPicker("From currency", selection: $sourceCode, identifier: "source")
                    currencyPicker("To currency", selection: $destinationCode, identifier: "destination")
                    DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Rate date") }
                        .disabled(selection.previous != nil || session.isSaving)
                        .accessibilityIdentifier("native.settings.manualRate.date")
                    rateField
                } footer: {
                    Text.shell(
                        "The rate is destination units for one source unit. It applies from the chosen date.")
                }
                if failed || session.failed {
                    Section {
                        Text.shell("The manual rate could not be saved. Your entries are kept.")
                    }
                }
                if prepared == nil {
                    Section {
                        if sourceCode == nil || destinationCode == nil {
                            Text.shell("Select both currencies.")
                        } else if sourceCode == destinationCode {
                            Text.shell("Select two different currencies.")
                        } else {
                            Text.shell("Enter a positive rate.")
                        }
                    }
                }
                if session.isSaving { ProgressView() }
            }
        }

        private var dirty: Bool {
            !rate.isEmpty || sourceCode != selection.source || destinationCode != selection.destination
                || !Calendar(identifier: .gregorian).isDate(date, inSameDayAs: originalDate)
        }

        private var rateField: some View {
            TextField(
                text: Binding(
                    get: { hidden && !(focused && typedWhileFocused) ? "" : rate },
                    set: {
                        rate = $0; typedWhileFocused = true
                    })
            ) { Text.shell("Rate") }
            .keyboardType(.decimalPad)
            .focused($focused)
            .disabled(session.isSaving)
            .accessibilityIdentifier("native.settings.manualRate.value")
            .accessibilityValue(
                hidden && !(focused && typedWhileFocused) ? Text.shell("Amounts are hidden") : Text(verbatim: rate)
            )
            .onChange(of: focused) { _, active in if !active { typedWhileFocused = false } }
            .onChange(of: hidden) { _, _ in typedWhileFocused = false }
        }

        private func currencyPicker(
            _ title: String, selection value: Binding<String?>, identifier: String
        ) -> some View {
            Picker(selection: value) {
                Text.shell("Not selected").tag(Optional<String>.none)
                NativeCurrencyOptions(identifier: "native.settings.manualRate.\(identifier)")
            } label: {
                Text.shell(LocalizedStringKey(title))
            }
            .pickerStyle(.menu)
            .disabled(selection.previous != nil || session.isSaving)
            .accessibilityIdentifier("native.settings.manualRate.\(identifier)")
        }

        private var prepared: NativeManualRateFact? {
            guard let sourceCode, let destinationCode else { return nil }
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            let day = calendar.dateComponents([.year, .month, .day], from: date)
            guard let year = day.year, let month = day.month, let day = day.day else { return nil }
            do {
                let basis = try ExchangeRateBasis.manual(
                    pair: .init(source: Currency(code: sourceCode), destination: Currency(code: destinationCode)),
                    rate: NativeEntryRateInput.parse(rate, locale: inputLocale),
                    date: FinancialDate(year: year, month: month, day: day), observedAt: observedAt, id: basisID)
                return try NativeManualRateFact(basis: basis, replacesID: selection.previous?.id)
            } catch { return nil }
        }

        private func save() async {
            guard let prepared else { return }
            if await session.retainManualRate(prepared) { dismiss() } else { failed = true }
        }
    }
#endif
