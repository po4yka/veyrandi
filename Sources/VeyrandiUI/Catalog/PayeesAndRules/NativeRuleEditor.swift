#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRuleEditor: View {
        let value: ClassificationRule?
        let id: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeRuleEditorValues
        @State private var source: FinancialEngineRead?
        @State private var submission: NativeCorrectionSubmission?
        @State private var operationID = UUID()
        @State private var invalid = false
        @State private var discard = false
        @FocusState private var focused: Bool
        init(value: ClassificationRule?, id: UUID) {
            self.value = value; self.id = id; _input = State(initialValue: .init(value))
        }
        var body: some View {
            NavigationStack {
                LumenForm {
                    if submission?.saved == true {
                        Text.shell("Saved").accessibilityIdentifier("native.rules.saved")
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }.buttonStyle(.actionCapsule).accessibilityIdentifier("native.rules.done")
                    } else if hidden {
                        Text.shell("Show details to edit this item.")
                        Button {
                            shell.setAmountsHidden(false)
                        } label: {
                            Text.shell("Show amounts")
                        }
                        .buttonStyle(.actionCapsule)
                    } else if let review = submission?.pending {
                        NativeReviewedCommandContent(review: review)
                        NativeCatalogReviewActions(
                            submission: submission,
                            now: ledger.now,
                            onEdit: {
                                operationID = UUID(); source = ledger.financialRead
                            })
                    } else if let source {
                        fields(source.ledger)
                    } else if submission != nil {
                        NativeCatalogSourceRecovery(source: $source)
                    } else {
                        LumenWaitRows()
                    }
                    if invalid || submission?.failure != nil {
                        failureMessage
                    }
                }
                .safeAreaBar(edge: .bottom) { reviewFooter }
                .lumenSheetTitle("Rule")
                .toolbar { controls }
            }
            .interactiveDismissDisabled(submission?.saved != true)
            .onDisappear { Task { await submission?.close() } }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await submission?.reviewAgain() == true { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
            .task { if submission == nil { submission = .init(ledger: ledger); source = ledger.financialRead } }
            .onChange(of: hidden) { focused = false }
        }
        private var failureMessage: some View {
            Text.shell("Changes were not saved. Check the conditions, priority and source. Your input is kept.")
                .accessibilityIdentifier("native.rules.failure")
        }
        private func fields(_ book: LedgerBook) -> some View {
            Group {
                Section {
                    ForEach($input.conditions) { $condition in
                        NativeRuleConditionFields(input: $condition, book: book, focused: $focused)
                    }
                    .onDelete { input.conditions.remove(atOffsets: $0) }
                    Button {
                        input.conditions.append(.init())
                    } label: {
                        Text.shell("Add a condition")
                    }
                    .buttonStyle(.actionCapsule)
                    if input.conditions.isEmpty {
                        Text.shell("With no conditions, this rule matches every new record.")
                    }
                } header: {
                    Text.shell("When all conditions match").foregroundStyle(Color.primary)
                }
                NativeRuleActionFields(input: $input, book: book)
                Section {
                    LabeledContent {
                        TextField(text: $input.rank) { Text.shell("Priority").foregroundStyle(Lumen.secondaryInk) }
                            .fieldKeyboard(.numbersAndPunctuation).focused($focused)
                            .accessibilityIdentifier("native.rules.rank")
                    } label: {
                        Text.shell("Priority")
                    }
                    Text.shell("If several rules match, use the one with the lowest number.")
                    if value != nil {
                        Text.shell(input.archived ? "Archived" : "Active")
                        Button {
                            input.archived.toggle()
                        } label: {
                            Text.shell(input.archived ? "Restore" : "Archive")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.rules.archive")
                    }
                    Text.shell("A rule changes new drafts. Saved records keep their classification.")
                }
            }
        }
        @ViewBuilder private var reviewFooter: some View {
            if !hidden, submission?.saved != true, submission?.pending == nil {
                Button {
                    Task { await prepare() }
                } label: {
                    Text.shell("Review").font(Font.allo(.body, weight: .medium)).shellTintInk()
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction().disabled(!input.canReview || source == nil)
                .accessibilityIdentifier("native.rules.review").padding()
            }
        }
        @ToolbarContentBuilder private var controls: some ToolbarContent {
            if submission?.saved != true {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        focused = false; discard = true
                    } label: {
                        Text.shell("Cancel")
                    }.disabled(submission?.canClose == false)
                }
            }
            if focused {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        focused = false
                    } label: {
                        Text.shell("Done").fixedSize(horizontal: true, vertical: false)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.rules.inputDone")
                }
            }
        }
        private func prepare() async {
            focused = false
            guard let source, let submission else { return }
            do {
                let instant = ledger.now()
                let rule = try input.rule(id: value?.id ?? .init(id), in: source.ledger, at: instant)
                let command = try NativeRulePreparation.prepare(
                    rule, read: source, deviceID: ledger.deviceID, at: instant, operationID: operationID)
                invalid = false
                _ = await submission.prepare(command, source: source, at: instant)
            } catch { invalid = true }
        }
    }
#endif
