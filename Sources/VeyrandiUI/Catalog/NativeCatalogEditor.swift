#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCatalogEditor: View {
        let route: NativeCatalogEditorRoute
        let onSave: () -> Void
        @Environment(\.nativePalette) private var palette
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeCatalogEditorValues
        @State private var source: FinancialEngineRead?
        @State private var submission: NativeCorrectionSubmission?
        @State private var operationID = UUID()
        @State private var invalid = false
        @State private var saving = false
        @State private var discard = false
        @State private var previousFocus: NativeCatalogInputField?
        @State private var initial: NativeCatalogEditorValues?
        @FocusState private var focused: NativeCatalogInputField?

        init(route: NativeCatalogEditorRoute, onSave: @escaping () -> Void = {}) {
            self.route = route
            self.onSave = onSave
            _input = State(initialValue: .init(route: route))
        }

        private var edited: Bool { submission?.pending != nil || initial.map { input != $0 } == true }

        var body: some View {
            NavigationStack {
                ScrollViewReader { proxy in
                    LumenForm { formContent }
                        .safeAreaBar(edge: .bottom) { reviewFooter }
                        .onChange(of: focused) { _, field in
                            if field == .amount { proxy.scrollTo(NativeCatalogInputField.amount, anchor: .center) }
                        }
                        .onGeometryChange(for: CGRect.self) { geometry in
                            let insets = geometry.safeAreaInsets, size = geometry.size
                            return CGRect(
                                x: insets.leading, y: insets.top,
                                width: max(0, size.width - insets.leading - insets.trailing),
                                height: max(0, size.height - insets.top - insets.bottom))
                        } action: { _ in
                            if focused == .amount { proxy.scrollTo(NativeCatalogInputField.amount, anchor: .center) }
                        }
                        .lumenSheetTitle(route.title)
                        .toolbar { controls }
                }
            }
            .interactiveDismissDisabled(submission?.saved != true && (edited || submission?.canClose == false))
            .onChange(of: submission?.saved == true) { _, saved in if saved { onSave() } }
            .onDisappear { Task { await submission?.close() } }
            .alert(Text.shell("Discard these changes?"), isPresented: $discard) {
                Button(role: .destructive) {
                    Task { if await submission?.reviewAgain() == true { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
                .accessibilityIdentifier("native.catalog.discard")
                Button(role: .cancel) {
                    if previousFocus != .amount || !hidden { focused = previousFocus }
                } label: {
                    Text.shell("Keep editing")
                }
            }
            .task {
                if submission == nil { submission = .init(ledger: ledger); source = ledger.financialRead }
                if route.isCategory, input.color == nil { input.color = source?.ledger.catalog.nextCategoryColor }
                if route.kind == .template, input.template.currency == nil, let book = source?.ledger,
                    let unit = NativeEntryStartAccount.unit(in: book)
                {
                    input.template.selectCurrency(unit.currency)
                }
                if initial == nil { initial = input }
            }
            .onChange(of: hidden) { focused = nil }
        }

        @ViewBuilder private var formContent: some View {
            if hidden {
                Text.shell("Show details to edit this item.")
                Button {
                    shell.setAmountsHidden(false)
                } label: {
                    Text.shell("Show amounts")
                }
            } else if !saving, let review = submission?.pending {
                NativeReviewedCommandContent(review: review)
                NativeCatalogReviewActions(
                    submission: submission,
                    now: ledger.now,
                    onEdit: {
                        operationID = UUID(); source = ledger.financialRead
                    })
            } else {
                fields.disabled(saving)
                if source == nil { NativeCatalogSourceRecovery(source: $source) }
            }
            if invalid || submission?.failure != nil {
                Text.shell(
                    "Changes were not saved. Check the fields and the current data. Your input is kept."
                )
                .accessibilityIdentifier("native.catalog.failure")
            }
        }

        private var fields: some View {
            Group {
                TextField(text: $input.name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .focused($focused, equals: .name).accessibilityIdentifier("native.catalog.name")
                if route.isCategory { categoryFields }
                if route.kind == .template, let book = source?.ledger {
                    NativeTemplateFields(input: $input.template, book: book, focused: $focused)
                }
                if route.kind == .payee { NativePayeeRoleFields(roles: $input.roles, collapsible: route.forIncome) }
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
                        .font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                }

            }
        }

        private var editingTemplateInput: Bool { route.kind == .template && focused != nil }

        @ViewBuilder private var reviewFooter: some View {
            if !hidden, !editingTemplateInput, saving || (submission?.saved != true && submission?.pending == nil) {
                VStack(alignment: .leading) {
                    if let hint = templateHint {
                        Text.shell(hint).font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                    }
                    reviewButton
                }.padding()
            }
        }

        private var templateHint: LocalizedStringKey? {
            guard route.kind == .template else { return nil }
            if input.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter a name to continue." }
            let name = input.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if name.count > 40 { return "Use 40 characters or fewer." }
            if source?.ledger.catalog.templates.contains(where: {
                $0.id != route.template?.id
                    && $0.name.caseKey == name.caseKey
            }) == true {
                return "The name is already used in this space."
            }
            if input.template.currency == nil { return "Choose currency" }
            if !input.template.canReview { return "Check the amount for the selected currency." }
            return nil
        }

        private var reviewButton: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell("Save").font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction()
            .disabled(
                input.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || source == nil
                    || templateHint != nil || saving
            )
            .accessibilityIdentifier("native.catalog.save")
        }

        private var categoryFields: some View {
            Group {
                NativeCategoryIdentityPickers(icon: $input.icon, color: $input.color)
                LumenPicker(selection: $input.applicability) {
                    Text.shell("Expense").tag(CategoryApplicability.expense)
                    Text.shell("Income").tag(CategoryApplicability.income)
                    Text.shell("Income and expense").tag(CategoryApplicability.both)
                } label: {
                    Text.shell("Applies to")
                }
                .accessibilityIdentifier("native.catalog.applicability")
                LumenPicker(selection: $input.parent) {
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
            if saving || submission?.saved != true {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        if edited {
                            previousFocus = focused
                            focused = nil
                            discard = true
                        } else {
                            dismiss()
                        }
                    } label: {
                        Text.shell("Cancel")
                    }
                    .accessibilityIdentifier("native.catalog.cancel")
                    .disabled(saving || submission?.canClose == false)
                }
            }
            if focused != nil {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        focused = nil
                    } label: {
                        Text.shell("Done").fixedSize(horizontal: true, vertical: false)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.catalog.inputDone")
                }
            }
        }

        private func save() async {
            focused = nil
            guard !saving, let source, let submission else { return }
            saving = true
            defer { saving = submission.saved }
            do {
                let instant = ledger.now()
                let command = try input.command(
                    route: route, source: source, deviceID: ledger.deviceID, at: instant, operationID: operationID)
                invalid = false
                guard await submission.prepare(command, source: source, at: instant), submission.isRetained else {
                    return
                }
                await submission.submit(at: ledger.now())
                if submission.saved { dismiss() }
            } catch { invalid = true }
        }
    }
#endif
