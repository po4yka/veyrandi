#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordMetadataForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeRecordMetadataInput
        @State private var source: FinancialEngineRead
        @State private var payeeChoice = "keep"
        @State private var payeeName = ""
        @State private var role = CounterpartyRole.merchant
        @State private var pending: Review?
        @State private var busy = false
        @State private var saved = false
        @State private var invalid = false
        @State private var failure: NativeLedgerSession.Failure?
        @State private var discard = false
        @FocusState private var focused: String?

        private struct Review {
            let command: LedgerCommand
            let basis: CalculationReadBasis
            let instant: Date
        }

        init(event: LedgerEvent, read: FinancialEngineRead, component: EventComponent) {
            _input = State(
                initialValue: .init(
                    original: event, component: .init(spaceID: read.ledger.spaceID, id: component.id)))
            _source = State(initialValue: read)
        }

        var body: some View {
            NavigationStack {
                Form {
                    if saved { completion } else if pending != nil { review } else { fields }
                    if invalid || failure != nil { recovery }
                }
                .navigationTitle(Text.shell("Payee and note"))
                .toolbar { controls }
            }
            .interactiveDismissDisabled(!saved)
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $discard) {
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

        private var fields: some View {
            Group {
                Section {
                    componentPicker
                    payeePicker
                    if payeeChoice == "new" {
                        TextField(text: $payeeName) { Text.shell("Payee name") }
                            .focused($focused, equals: "payee").accessibilityIdentifier("native.recordMetadata.payee")
                        Picker(selection: $role) {
                            ForEach(CounterpartyRole.allCases, id: \.self) { value in
                                Text.shell(LocalizedStringKey(value.rawValue.capitalized)).tag(value)
                            }
                        } label: {
                            Text.shell("Payee role")
                        }
                    }
                    if hidden {
                        LabeledContent {
                            Text.shell("Amounts are hidden")
                        } label: {
                            Text.shell("Note")
                        }
                    } else {
                        TextField(text: $input.note, axis: .vertical) { Text.shell("Note") }
                            .focused($focused, equals: "note").accessibilityIdentifier("native.recordMetadata.note")
                    }
                    Toggle(isOn: $input.excludedFromReports) { Text.shell("Exclude from reports") }
                        .accessibilityIdentifier("native.recordMetadata.excluded")
                }.disabled(busy)
                Button {
                    prepare()
                } label: {
                    Text.shell("Review changes")
                }
                .disabled(busy).accessibilityIdentifier("native.recordMetadata.review")
            }
        }

        private var componentPicker: some View {
            Picker(selection: $input.component) {
                ForEach(input.original.components, id: \.id) { part in
                    HStack {
                        Text.shell(LocalizedStringKey(hidden ? "Record" : part.purpose.nativeTitle))
                        if !hidden { Text(verbatim: Localizer(locale: locale).money(part.amount)) }
                    }.tag(ScopedReference<EventComponent>(spaceID: source.ledger.spaceID, id: part.id))
                }
            } label: {
                Text.shell("Component")
            }
            .onChange(of: input.component) { _, _ in
                payeeChoice = "keep"; payeeName = ""
            }
        }

        private var payeePicker: some View {
            Picker(selection: $payeeChoice) {
                Text.shell("Keep current payee").tag("keep")
                Text.shell("No payee").tag("none")
                Text.shell("New payee").tag("new")
                ForEach(source.ledger.catalog.counterparties.filter { $0.metadata.state.isActive }, id: \.id) { value in
                    Text(verbatim: value.name).tag(value.id.rawValue.uuidString)
                }
            } label: {
                Text.shell("Payee")
            }
            .accessibilityIdentifier("native.recordMetadata.payeeChoice")
            .onChange(of: payeeChoice) { _, _ in focused = nil }
        }

        private var review: some View {
            Group {
                Section {
                    NativeTransactionRow(event: input.original)
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: reviewedPayee)
                        if !input.note.isEmpty { Text(verbatim: input.note) }
                    }
                    Text.shell(input.excludedFromReports ? "Excluded from reports" : "Included in reports")
                }.accessibilityIdentifier("native.recordMetadata.reviewed")
                Button {
                    submit()
                } label: {
                    Text.shell(failure == nil ? "Save reviewed changes" : "Retry original save")
                }
                .buttonStyle(.actionCapsule)
                .disabled(busy || failure == .conflict).accessibilityIdentifier("native.recordMetadata.save")
                if failure != .unknownOutcome {
                    Button {
                        pending = nil; failure = nil
                    } label: {
                        Text.shell("Keep editing")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(busy)
                }
            }
        }

        private var reviewedPayee: String {
            switch input.payee {
            case .none: Localizer(locale: locale)("No payee")
            case .new(let name, _): name
            case .existing(let ref): source.ledger.catalog.counterparties.first { $0.id == ref.id }?.name ?? ""
            case .unchanged:
                input.original.components.first { $0.id == input.component.id }?.counterparty.flatMap { ref in
                    source.ledger.catalog.counterparties.first { $0.id == ref.id }?.name
                } ?? Localizer(locale: locale)("No payee")
            }
        }

        private var completion: some View {
            Group {
                Text.shell("Record context saved").accessibilityIdentifier("native.recordMetadata.saved")
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.recordMetadata.done")
            }
        }

        private var recovery: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The outcome is unknown. Retry the original operation to check its receipt."
                        : "Check the current record and payee. Your entries are kept.")
                if failure != .unknownOutcome {
                    Button {
                        Task { await reviewCurrentSource() }
                    } label: {
                        Text.shell("Review current record")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(busy)
                }
            }
        }

    }

    extension NativeRecordMetadataForm {
        @ToolbarContentBuilder private var controls: some ToolbarContent {
            if !saved {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        discard = true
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
                    .accessibilityIdentifier("native.recordMetadata.inputDone")
                }
            }
        }

        private func prepare() {
            guard let read = ledger.financialRead, read.basis == source.basis else { invalid = true; return }
            switch payeeChoice {
            case "keep": input.payee = .unchanged
            case "none": input.payee = .none
            case "new": input.payee = .new(payeeName, role)
            default:
                guard let id = UUID(uuidString: payeeChoice) else { invalid = true; return }
                input.payee = .existing(.init(spaceID: read.ledger.spaceID, id: .init(id)))
            }
            do {
                let instant = Date()
                let command = try NativeRecordMetadataPreparation.prepare(
                    input, book: read.ledger, deviceID: ledger.deviceID, at: instant)
                pending = .init(command: command, basis: read.basis, instant: instant)
                invalid = false; failure = nil; focused = nil
            } catch { invalid = true }
        }

        private func submit() {
            guard let pending, !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true
            Task {
                saved = await ledger.commit(
                    pending.command, expectedBasis: pending.basis, at: pending.instant)
                failure = saved ? nil : ledger.failure
                busy = false
            }
        }

        private func reviewCurrentSource() async {
            guard !busy, failure != .unknownOutcome else { return }
            await ledger.load()
            guard let read = ledger.financialRead, read.basis.spaceID == source.basis.spaceID,
                read.basis.storeID == source.basis.storeID, read.basis.principal == source.basis.principal,
                read.basis.accessRevision == source.basis.accessRevision,
                let current = read.ledger.events.first(where: {
                    $0.id == input.original.id && $0.metadata.state.isActive
                }),
                current.components.contains(where: { $0.id == input.component.id })
            else { invalid = true; return }
            var refreshed = NativeRecordMetadataInput(original: current, component: input.component)
            refreshed.note = input.note; refreshed.excludedFromReports = input.excludedFromReports
            input = refreshed; source = read; pending = nil; failure = nil; invalid = false
        }
    }
#endif
