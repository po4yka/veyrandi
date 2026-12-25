#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRecordMetadataForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeRecordMetadataInput
        @State private var source: FinancialEngineRead
        private var showsPayer: Bool {
            !hidden && input.original.components.first { $0.id == input.component.id }?.purpose == .income
        }
        @State private var payeeChoice = "keep"
        @State private var payeeName = ""
        @State private var chosenRole: CounterpartyRole?
        private var role: CounterpartyRole { chosenRole ?? (showsPayer ? .person : .merchant) }
        @State private var submission: NativeCorrectionSubmission?
        private var pending: NativeReviewedLedgerCommand? { submission?.pending }
        private var busy: Bool { submission?.isSubmitting == true }
        private var saved: Bool { submission?.saved == true }
        @Environment(NativeRecordUndoNotice.self) private var undoNotice: NativeRecordUndoNotice?
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        @State private var invalid = false
        @State private var discard = false
        @FocusState private var focused: String?

        init(event: LedgerEvent, read: FinancialEngineRead, component: EventComponent) {
            _input = State(
                initialValue: .init(
                    original: event, component: .init(spaceID: read.ledger.spaceID, id: component.id)))
            _source = State(initialValue: read)
        }

        var body: some View {
            NavigationStack {
                LumenForm {
                    if saved { completion } else if pending != nil { review } else { fields }
                    if invalid || failure != nil { recovery }
                }
                .lumenSheetTitle(showsPayer ? "Payer and note" : "Payee and note")
                .toolbar { controls }
            }
            .interactiveDismissDisabled(!saved)
            .onDisappear { Task { await submission?.close() } }
            .onChange(of: saved) { _, value in
                if value { undoNotice?.postEdit(prior: input.original, ledger: ledger) }
            }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await abandonReview() { dismiss() } }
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
                        TextField(text: $payeeName) {
                            Text.shell(showsPayer ? "Payer name" : "Payee name").foregroundStyle(
                                Lumen.secondaryInk)
                        }
                        .focused($focused, equals: "payee").accessibilityIdentifier("native.recordMetadata.payee")
                        LumenPicker(selection: Binding(get: { role }, set: { chosenRole = $0 })) {
                            ForEach(CounterpartyRole.allCases, id: \.self) { value in
                                Text.shell(LocalizedStringKey(value.rawValue.capitalized)).tag(value)
                            }
                        } label: {
                            Text.shell(showsPayer ? "Payer role" : "Payee role")
                        }
                    }
                    if hidden {
                        LabeledContent {
                            Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Note")
                        }
                    } else {
                        TextField(text: $input.note, axis: .vertical) {
                            Text.shell("Note").foregroundStyle(Lumen.secondaryInk)
                        }
                        .focused($focused, equals: "note").accessibilityIdentifier("native.recordMetadata.note")
                    }
                    Toggle(isOn: $input.excludedFromReports) { Text.shell("Exclude from reports") }
                        .accessibilityIdentifier("native.recordMetadata.excluded")
                }.disabled(busy)
                Button {
                    Task { await prepare() }
                } label: {
                    Text.shell("Review changes")
                }
                .disabled(busy).accessibilityIdentifier("native.recordMetadata.review")
            }
        }

        private var componentPicker: some View {
            LumenPicker(selection: $input.component) {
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
                payeeChoice = "keep"; payeeName = ""; chosenRole = nil
            }
        }

        private var payeePicker: some View {
            LumenPicker(selection: $payeeChoice) {
                Text.shell(showsPayer ? "Keep current payer" : "Keep current payee").tag("keep")
                Text.shell(showsPayer ? "No payer" : "No payee").tag("none")
                Text.shell(showsPayer ? "New payer" : "New payee").tag("new")
                ForEach(source.ledger.catalog.counterparties.filter { $0.metadata.state.isActive }, id: \.id) { value in
                    Text(verbatim: NativeNameMask.name(value.name, hidden: hidden)).tag(value.id.rawValue.uuidString)
                }
            } label: {
                Text.shell(showsPayer ? "Payer" : "Payee")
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
                    Text.shell(
                        submission?.retentionFailed == true
                            ? "Retry review"
                            : failure == nil ? "Save reviewed changes" : "Retry original save")
                }
                .buttonStyle(.actionCapsule)
                .disabled(busy || failure == .conflict).accessibilityIdentifier("native.recordMetadata.save")
                if failure != .unknownOutcome {
                    Button {
                        Task { await returnToEditing() }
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
            case .none: Localizer(locale: locale)(showsPayer ? "No payer" : "No payee")
            case .new(let name, _): name
            case .existing(let ref): source.ledger.catalog.counterparties.first { $0.id == ref.id }?.name ?? ""
            case .unchanged:
                input.original.components.first { $0.id == input.component.id }?.counterparty.flatMap { ref in
                    source.ledger.catalog.counterparties.first { $0.id == ref.id }?.name
                } ?? Localizer(locale: locale)(showsPayer ? "No payer" : "No payee")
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
                        : (showsPayer
                            ? "Check the current record and payer. Your entries are kept."
                            : "Check the current record and payee. Your entries are kept."))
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
                    .disabled(submission?.canClose == false)
                }
                if focused != nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            focused = nil
                        } label: {
                            Text.shell("Done")
                        }
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityIdentifier("native.recordMetadata.inputDone")
                    }
                }
            }
        }

        private func prepare() async {
            guard !busy, pending == nil, let read = ledger.financialRead, read.basis == source.basis else {
                invalid = true; return
            }
            switch payeeChoice {
            case "keep": input.payee = .unchanged
            case "none": input.payee = .none
            case "new": input.payee = .new(payeeName, role)
            default:
                guard let id = UUID(uuidString: payeeChoice) else { invalid = true; return }
                input.payee = .existing(.init(spaceID: read.ledger.spaceID, id: .init(id)))
            }
            do {
                let instant = ledger.now()
                let command = try NativeRecordMetadataPreparation.prepare(
                    input, book: read.ledger, deviceID: ledger.deviceID, at: instant)
                let model = submission ?? NativeCorrectionSubmission(ledger: ledger)
                submission = model; focused = nil
                invalid = !(await model.prepare(command, source: read, at: instant))
            } catch { invalid = true }
        }

        private func submit() {
            guard let submission, let pending, !busy else { return }
            Task {
                if submission.retentionFailed {
                    _ = await submission.retryRetention()
                } else {
                    await submission.submit(at: pending.preparedAt)
                }
            }
        }

        private func abandonReview() async -> Bool {
            guard !busy else { return false }
            return await submission?.reviewAgain() ?? true
        }
        private func returnToEditing() async {
            guard await abandonReview() else { return }
            input = freshInput(original: input.original)
            invalid = false
        }
        private func freshInput(original: LedgerEvent) -> NativeRecordMetadataInput {
            var value = NativeRecordMetadataInput(original: original, component: input.component)
            value.payee = input.payee; value.note = input.note; value.excludedFromReports = input.excludedFromReports
            return value
        }

        private func reviewCurrentSource() async {
            guard !busy, failure != .unknownOutcome, await abandonReview() else { return }
            await ledger.load()
            guard ledger.failure == nil, let read = ledger.financialRead, read.basis.spaceID == source.basis.spaceID,
                read.basis.storeID == source.basis.storeID, read.basis.principal == source.basis.principal,
                read.basis.accessRevision == source.basis.accessRevision,
                let current = read.ledger.events.first(where: {
                    $0.id == input.original.id && $0.metadata.state.isActive
                }),
                current.components.contains(where: { $0.id == input.component.id })
            else { invalid = true; return }
            input = freshInput(original: current); source = read; invalid = false
        }
    }
#endif
