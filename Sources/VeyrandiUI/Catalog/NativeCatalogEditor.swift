#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCatalogEditor: View {
        let route: NativeCatalogEditorRoute
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeCatalogEditorValues
        @State private var source: FinancialEngineRead?
        @State private var submission: NativeCorrectionSubmission?
        @State private var operationID = UUID()
        @State private var invalid = false
        @State private var discard = false
        @FocusState private var focused: Bool

        init(route: NativeCatalogEditorRoute) {
            self.route = route
            _input = State(initialValue: .init(route: route))
        }

        var body: some View {
            NavigationStack {
                Form {
                    if submission?.saved == true {
                        Text.shell("Saved").accessibilityIdentifier("native.catalog.saved")
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.catalog.done")
                    } else if hidden {
                        Text.shell("Show details to edit this item.")
                        Button {
                            shell.setAmountsHidden(false)
                        } label: {
                            Text.shell("Show amounts")
                        }
                    } else if let review = submission?.pending {
                        NativeReviewedCommandContent(review: review)
                        NativeCatalogReviewActions(
                            submission: submission,
                            onEdit: {
                                operationID = UUID(); source = ledger.financialRead
                            })
                    } else {
                        fields
                        if source == nil { NativeCatalogSourceRecovery(source: $source) }
                    }
                    if invalid || submission?.failure != nil {
                        Text.shell(
                            "Changes were not saved. Check the name, hierarchy and current source. Your input is kept."
                        )
                        .accessibilityIdentifier("native.catalog.failure")
                    }
                }
                .safeAreaInset(edge: .bottom) { reviewFooter }
                .navigationTitle(Text.shell(route.title))
                .toolbarTitleDisplayMode(.inline)
                .toolbar { controls }
            }
            .interactiveDismissDisabled(submission?.saved != true)
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await submission?.reviewAgain() == true { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
                .accessibilityIdentifier("native.catalog.discard")
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
            .task {
                if submission == nil { submission = .init(ledger: ledger); source = ledger.financialRead }
            }
            .onChange(of: hidden) { focused = false }
        }

        private var fields: some View {
            Group {
                TextField(text: $input.name) { Text.shell("Name") }
                    .focused($focused).accessibilityIdentifier("native.catalog.name")
                if route.isCategory { categoryFields }
                if route.kind == .payee { NativePayeeRoleFields(roles: $input.roles) }
                if route.metadata != nil {
                    Text.shell(input.archived ? "Archived" : "Active")
                        .accessibilityIdentifier("native.catalog.archiveState")
                    Button {
                        input.archived.toggle()
                    } label: {
                        Text.shell(input.archived ? "Restore" : "Archive")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.catalog.archiveAction")
                    Text.shell("Archived items keep their history and are not offered for new records.")
                        .font(.footnote).foregroundStyle(Color.primary)
                }

            }
        }

        @ViewBuilder private var reviewFooter: some View {
            if !hidden, submission?.saved != true, submission?.pending == nil {
                reviewButton.padding().background(.background)
            }
        }

        private var reviewButton: some View {
            Button {
                Task { await prepare() }
            } label: {
                Text.shell("Review changes").frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.actionCapsule)
            .disabled(input.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || source == nil)
            .accessibilityIdentifier("native.catalog.review")
        }

        private var categoryFields: some View {
            Group {
                Picker(selection: $input.applicability) {
                    Text.shell("Expense").tag(CategoryApplicability.expense)
                    Text.shell("Income").tag(CategoryApplicability.income)
                    Text.shell("Income and expense").tag(CategoryApplicability.both)
                } label: {
                    Text.shell("Applies to")
                }
                .accessibilityIdentifier("native.catalog.applicability")
                Picker(selection: $input.parent) {
                    Text.shell("No parent").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                    ForEach(
                        source?.ledger.catalog.categories.filter {
                            $0.id != route.category?.id && ($0.metadata.state.isActive || $0.id == input.parent?.id)
                        } ?? [], id: \.id
                    ) { value in
                        Text(verbatim: value.name).tag(
                            Optional(ScopedReference(spaceID: value.metadata.spaceID, id: value.id)))
                    }
                } label: {
                    Text.shell("Parent category")
                }
                .accessibilityIdentifier("native.catalog.parent")
            }
        }
    }

    extension NativeCatalogEditor {
        @ToolbarContentBuilder private var controls: some ToolbarContent {
            if submission?.saved != true {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        focused = false; discard = true
                    } label: {
                        Text.shell("Cancel")
                    }
                    .accessibilityIdentifier("native.catalog.cancel")
                    .disabled(submission?.canClose == false)
                }
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    focused = false
                } label: {
                    Text.shell("Done")
                }
            }
        }

        private func prepare() async {
            focused = false
            guard let source, let submission else { return }
            do {
                let instant = Date()
                let change = try input.change(route: route, source: source, at: instant)
                let command = try NativeCatalogPreparation.prepare(
                    change, read: source, deviceID: ledger.deviceID, at: instant, operationID: operationID)
                invalid = false
                _ = await submission.prepare(command, source: source, at: instant)
            } catch { invalid = true }
        }
    }
#endif
