#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanPage: View {
        let planID: UUID
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.amountsHidden) private var hidden
        @State private var form: NativePlanFormRoute?
        @State private var undo: NativePlanUndo?
        @State private var structureSheet: NativePlanSheet?
        @State private var choosing = false
        @State private var retry: NativeLifeRetry?
        @State private var recording: NativePlanEntrySeed?
        @State private var decisionSheet: NativePlanDecisionSheet?
        @State private var savingTemplate = false
        @Environment(\.nativePurchases) private var purchases
        @AccessibilityFocusState private var editFocused: Bool
        @AccessibilityFocusState private var wishlistFocused: Bool

        private var plan: NativePlan? { life?.book?.plans.first { $0.id == planID } }

        private func figures(_ plan: NativePlan) -> NativePlanFigures? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let reporting = plan.currency ?? currencySession?.value?.reportingCurrency
            else { return nil }
            return NativePlanAnalysis.figures(
                plan, read: read, cutoff: today, rates: currencySession?.value?.activeRates ?? [],
                reporting: reporting)
        }

        var body: some View {
            LumenList {
                if let plan {
                    NativePlanUndoRow(undo: $undo)
                    facts(plan)
                    NativePlanStructureSections(
                        plan: plan, figures: figures(plan), sheet: $structureSheet, retry: $retry,
                        recording: $recording)
                    if plan.kind == .purchase { purchaseSections(plan) }
                    actions(plan)
                } else if life?.book != nil {
                    Text.shell("Unavailable")
                } else {
                    LumenWaitRows()
                }
            }
            .navigationTitle(
                plan.map { Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)) } ?? Text.shell("Plan")
            )
            .accessibilityIdentifier("native.plan")
            .sheet(item: $form, onDismiss: focusEdit) { route in
                NativePlanForm(route: withUndo(route), locale: locale)
            }
            .sheet(isPresented: $choosing, onDismiss: focusWishlist) { NativeWishlistBoughtSheet(planID: planID) }
            .sheet(isPresented: $savingTemplate) { if let plan { NativePlanTemplateNameSheet(plan: plan) } }
            .sheet(item: $structureSheet) { sheet in
                if let plan { NativePlanSheetView(sheet: sheet, plan: plan, figures: figures(plan)) }
            }
            .sheet(item: $decisionSheet) { sheet in
                if let purchases {
                    switch sheet {
                    case .check: NativePurchaseCheckForm(session: purchases, plan: plan)
                    case .decide(let wait): NativeWaitDecisionSheet(session: purchases, wait: wait)
                    }
                }
            }
            .nativeAddSheet(
                isPresented: Binding(get: { recording != nil }, set: { if !$0 { recording = nil } }),
                initial: recording.map { .planPayment($0) }
            )
            .nativeLifeWriteFailure($retry, session: life)
        }

        @ViewBuilder private func purchaseSections(_ plan: NativePlan) -> some View {
            let wait = purchases.flatMap { NativePurchasePlans.decision(for: plan.id, in: $0.book) }
            if purchases?.loaded == true {
                NativePlanDecisionSection(plan: plan, wait: wait, sheet: $decisionSheet)
            }
            if wait == nil { wishlist(plan) }
        }

        private func facts(_ plan: NativePlan) -> some View {
            Section {
                fact("Plan type", value: Text.shell(LocalizedStringKey(NativePlanText.kind(plan.kind))))
                fact("Plan status", value: Text.shell(LocalizedStringKey(NativePlanText.status(plan.status))))
                if let target = plan.targetDate {
                    fact("Target date", value: Text(verbatim: NativePlanText.day(target, locale: locale)))
                }
                if let name = NativePurchaseCatalog.categoryName(plan.category, in: ledger.book) {
                    fact("Category", value: Text(verbatim: NativeNameMask.name(name, hidden: hidden)))
                }
                if let note = NativeNameMask.note(plan.note, hidden: hidden) { Text(verbatim: note) }
                if plan.archived { Text.shell("Archived").accessibilityIdentifier("native.plan.archived") }
            }
        }

        private func fact(_ title: LocalizedStringKey, value: Text) -> some View {
            LabeledContent {
                value
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private func wishlist(_ plan: NativePlan) -> some View {
            let state = plan.wishlist ?? .wanted
            Section {
                fact("Wishlist", value: Text.shell(LocalizedStringKey(NativePlanText.wishlist(state))))
                    .accessibilityFocused($wishlistFocused)
                    .accessibilityIdentifier("native.plan.wishlist.state")
                if case .bought(let event) = state { confirmed(event) }
                if !plan.archived {
                    if state != .wanted { wishlistButton("Mark as wanted", .wanted, id: "wanted") }
                    if state != .postponed { wishlistButton("Postpone", .postponed, id: "postponed") }
                    if state != .removed { wishlistButton("Remove from wishlist", .removed, id: "removed") }
                    Button {
                        choosing = true
                    } label: {
                        Text.shell("Mark bought")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(life?.isSaving != false || ledger.book == nil)
                    .accessibilityIdentifier("native.plan.wishlist.bought")
                }
            } header: {
                Text.shell("Wishlist")
            } footer: {
                Text.shell("Bought links a confirmed purchase. A later estimate change does not change it.")
            }
        }

        @ViewBuilder private func confirmed(_ event: EntityID<LedgerEvent>) -> some View {
            if let record = confirmedRecord(event) {
                LabeledContent {
                    NativePlanAmount(value: record.amount)
                } label: {
                    Text.shell("Confirmed purchase")
                    let payee = record.payee.map { NativeNameMask.name($0, hidden: hidden) }
                    Text(
                        verbatim: [payee, NativePlanText.day(record.day, locale: locale)].compactMap { $0 }
                            .joined(separator: " · "))
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.plan.wishlist.record")
            } else {
                Text.shell("The confirmed purchase is no longer recorded.")
                    .accessibilityIdentifier("native.plan.wishlist.missing")
            }
        }

        private func confirmedRecord(_ event: EntityID<LedgerEvent>) -> NativeWaitCandidate? {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return nil }
            return NativeWishlist.confirmed(event, read: book, today: today)
        }

        private func wishlistButton(
            _ title: LocalizedStringKey, _ state: NativeWishlistState, id: String
        ) -> some View {
            Button {
                Task { await setWishlist(state) }
            } label: {
                Text.shell(title)
            }
            .buttonStyle(.actionCapsule)
            .disabled(life?.isSaving != false || ledger.book == nil)
            .accessibilityIdentifier("native.plan.wishlist.\(id)")
        }

        private func focusEdit() { editFocused = true }
        private func focusWishlist() { wishlistFocused = true }

        private func setWishlist(_ state: NativeWishlistState) async {
            guard let life, let read = ledger.book, let today = ledger.financialDay(referenceDate) else {
                return
            }
            let id = planID
            retry = await life.write {
                try NativeWishlist.set(state, plan: id, in: &$0, read: read, at: (today, ledger.now()))
            }
        }

        private func archive(_ archived: Bool) async {
            guard let life else { return }
            let id = planID
            retry = await life.write { book in
                guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                    throw DomainValidationError.missingReference("plan")
                }
                book.plans[index].archived = archived
                book.plans[index].updatedAt = max(ledger.now(), book.plans[index].createdAt)
            }
        }
    }

    extension NativePlanPage {
        private func actions(_ plan: NativePlan) -> some View {
            Section {
                Button {
                    form = .init(original: plan, purchase: plan.kind == .purchase)
                } label: {
                    Text.shell("Edit")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityFocused($editFocused)
                .accessibilityIdentifier("native.plan.edit").nativeWriteControl()
                Button {
                    duplicate(plan)
                } label: {
                    Text.shell("Duplicate")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.duplicate").nativeWriteControl()
                Button {
                    savingTemplate = true
                } label: {
                    Text.shell("Save as template")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.template").nativeWriteControl()
                Button {
                    Task { await archive(!plan.archived) }
                } label: {
                    Text.shell(plan.archived ? "Restore" : "Archive")
                }
                .buttonStyle(.actionCapsule)
                .disabled(life?.isSaving != false)
                .accessibilityIdentifier(plan.archived ? "native.plan.restore" : "native.plan.archive")
            }
        }

        private func duplicate(_ plan: NativePlan) {
            let localizer = Localizer(locale: locale)
            let name = String(localizer("Copy of \(plan.name)").prefix(80)).trimmingCharacters(in: .whitespaces)
            guard let copy = NativePlanTemplates.duplicated(plan, name: name, at: ledger.now()) else { return }
            form = .init(original: nil, purchase: plan.kind == .purchase, copy: copy)
        }
    }

    struct NativeWishlistBoughtSheet: View {
        let planID: UUID
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @State private var retry: NativeLifeRetry?

        var body: some View {
            NavigationStack {
                list
                    .lumenSheetTitle("Mark bought")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Cancel")
                            }
                        }
                    }
                    .nativeLifeWriteFailure($retry, session: life)
                    .onChange(of: life?.book?.plans.first { $0.id == planID }?.wishlist) { _, new in
                        if case .bought = new { dismiss() }
                    }
            }
        }

        private var list: some View {
            LumenList {
                if candidates.isEmpty {
                    Text.shell("A bought item needs a confirmed purchase.")
                        .accessibilityIdentifier("native.plan.bought.none")
                } else {
                    Section {
                        ForEach(candidates) { candidate in
                            Button {
                                Task { await choose(candidate.event) }
                            } label: {
                                LabeledContent {
                                    NativePlanAmount(value: candidate.amount)
                                } label: {
                                    let day = NativePlanText.day(candidate.day, locale: locale)
                                    Text(
                                        verbatim: candidate.payee.map { NativeNameMask.name($0, hidden: hidden) } ?? day
                                    )
                                    Text(verbatim: day)
                                }
                                .frame(minHeight: 44)
                            }
                            .disabled(life?.isSaving != false)
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("native.plan.bought.\(candidate.event.rawValue.uuidString)")
                        }
                    } header: {
                        Text.shell("Choose a confirmed purchase.")
                    }
                }
            }
        }

        private var candidates: [NativeWaitCandidate] {
            guard let book = life?.book, let read = ledger.book, let today = ledger.financialDay(referenceDate)
            else { return [] }
            return NativeWishlist.candidates(for: planID, in: book, read: read, today: today)
        }

        private func choose(_ event: EntityID<LedgerEvent>) async {
            guard let life, let read = ledger.book, let today = ledger.financialDay(referenceDate) else {
                return
            }
            let id = planID
            retry = await life.write {
                try NativeWishlist.set(.bought(event: event), plan: id, in: &$0, read: read, at: (today, ledger.now()))
            }
            if retry == nil { dismiss() }
        }
    }

    extension NativePlanPage {
        fileprivate func withUndo(_ route: NativePlanFormRoute) -> NativePlanFormRoute {
            var route = route
            route.saved = { undo = $0 }
            return route
        }
    }
#endif
