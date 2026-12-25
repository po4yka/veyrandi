#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeShoppingListPage: View {
        let listID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @State private var itemEditor: NativeShoppingItemRoute?
        @State private var checkingOut = false
        @State private var reversing: NativeShoppingCheckout?
        @State private var editingList = false
        @State private var retry: NativeLifeRetry?
        @State private var resolving = false
        @AccessibilityFocusState private var pendingFocused: Bool

        private var list: NativeShoppingList? { life?.book?.shoppingLists.first { $0.id == listID } }

        var body: some View {
            LumenList {
                if let list {
                    NativeShoppingEstimateSection(list: list, today: ledger.financialDay(referenceDate))
                    if let pending = list.pendingCheckout { pendingSection(pending) }
                    itemsSection(list)
                    actionsSection(list)
                    if !list.checkouts.isEmpty {
                        NativeShoppingHistorySection(list: list, root: shell.selection) { reversing = $0 }
                    }
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(list?.name ?? "", hidden: hidden)))
            .accessibilityIdentifier("native.life.list")
            .task(id: PendingKey(checkout: list?.pendingCheckout?.id, basis: ledger.financialRead?.basis)) {
                await resolvePending(retry: false)
            }
            .sheet(item: $itemEditor) { route in
                if let life, let list {
                    NativeShoppingItemForm(session: life, list: list, existing: route.item)
                }
            }
            .sheet(isPresented: $checkingOut) {
                if let life, let list { NativeShoppingCheckoutSheet(session: life, list: list, now: ledger.now()) }
            }
            .sheet(item: $reversing) { checkout in
                if let life, let list { NativeShoppingReverseSheet(session: life, list: list, checkout: checkout) }
            }
            .sheet(isPresented: $editingList) {
                if let life, let list { NativeShoppingListForm(session: life, existing: list) }
            }
            .nativeLifeWriteFailure($retry, session: life)
        }

        private var saving: Bool { life?.isSaving ?? true }

        private struct PendingKey<ID: Hashable>: Hashable {
            let checkout: ID?
            let basis: CalculationReadBasis?
        }

        private func pendingSection(_ pending: NativeShoppingCheckout) -> some View {
            let unknown = ledger.failure == .unknownOutcome || ledger.book == nil
            let busy = resolving || ledger.isSaving || ledger.isLoading || saving
            return Section {
                Text.shell(
                    unknown
                        ? "The checkout save status is unknown."
                        : "The checkout was not recorded. Retry it, or review it again."
                )
                .accessibilityFocused($pendingFocused)
                .accessibilityIdentifier("native.life.checkout.pending")
                Button {
                    Task { await resolvePending(retry: true) }
                } label: {
                    Text.shell("Retry")
                }
                .buttonStyle(.actionCapsule).disabled(busy)
                .accessibilityIdentifier("native.life.checkout.retry")
                Button {
                    Task { await reviewAgain() }
                } label: {
                    Text.shell("Review again")
                }
                .buttonStyle(.actionCapsule).disabled(busy)
                .accessibilityIdentifier("native.life.checkout.pending.again")
            }
        }

        private func itemsSection(_ list: NativeShoppingList) -> some View {
            Section {
                ForEach(list.items) { item in
                    NativeShoppingItemRow(item: item, disabled: saving) {
                        Task { await change { try $0.toggleBasket(itemID: item.id, listID: listID) } }
                    } edit: {
                        itemEditor = .init(item: item)
                    } remove: {
                        Task { await change { try $0.removeItem(item.id, listID: listID) } }
                    }
                }
                Button {
                    itemEditor = .init(item: nil)
                } label: {
                    Text.shell("Add item")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.life.item.add").nativeWriteControl()
            } header: {
                Text.shell("Shopping items")
            }
        }

        @ViewBuilder private func actionsSection(_ list: NativeShoppingList) -> some View {
            Section {
                if let recorded = list.recordedCheckout {
                    Text.shell("This purchase is already recorded. Open its expense.")
                        .accessibilityIdentifier("native.life.checkout.recorded")
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: shell.selection, spaceID: ledger.spaceID.rawValue,
                            eventID: recorded.eventID.rawValue)
                    ) {
                        Text.shell("Purchase record")
                    }
                    .accessibilityIdentifier("native.life.checkout.source")
                } else {
                    Button {
                        checkingOut = true
                    } label: {
                        Text.shell("Review checkout")
                    }
                    .buttonStyle(.actionCapsule).disabled(list.pendingCheckout != nil || ledger.financialRead == nil)
                    .accessibilityIdentifier("native.life.checkout.review")
                    if !list.archived {
                        NativeLifeActivityButton(
                            target: .init(kind: .shopping, id: listID), identifier: "native.life.list.activity")
                    }
                }
                Button {
                    editingList = true
                } label: {
                    Text.shell("Edit shopping list")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.life.list.edit").nativeWriteControl()
                Button {
                    Task { await change { try $0.toggleArchive(listID: listID) } }
                } label: {
                    LumenWords(list.archived ? "Restore" : "Archive")
                }
                .buttonStyle(.actionCapsule).disabled(saving)
                .accessibilityIdentifier("native.life.list.archive")
            }
        }

        private func change(_ edit: @escaping (inout NativeLifeBook) throws -> Void) async {
            retry = await life?.write(edit)
        }

        private func resolvePending(retry: Bool) async {
            guard let life, let pending = list?.pendingCheckout, !resolving else { return }
            resolving = true
            defer { resolving = false }
            if retry { await ledger.load() }
            if let book = ledger.book, NativeShoppingCheckoutFlow.resolution(of: pending, in: book) == .recorded {
                _ = await life.update { try $0.completeCheckout(listID: listID) }
                return
            }
            guard retry else { return }
            if let review = ledger.pendingReviews.first(where: { $0.operationID == pending.operationID }) {
                if await ledger.commit(review.command, expectedBasis: review.basis, at: ledger.now()) {
                    _ = await life.update { try $0.completeCheckout(listID: listID) }
                } else {
                    pendingFocused = true
                }
            } else if ledger.failure == nil, !ledger.reviewStorageUnavailable {
                _ = await life.update { try $0.discardPendingCheckout(listID: listID) }
            }
        }

        private func reviewAgain() async {
            guard let life, let pending = list?.pendingCheckout, !resolving else { return }
            resolving = true
            defer { resolving = false }
            if let review = ledger.pendingReviews.first(where: { $0.operationID == pending.operationID }) {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
                    expectedBasis: review.basis)
                switch outcome {
                case .saved:
                    _ = await life.update { try $0.completeCheckout(listID: listID) }
                    return
                case .blocked:
                    pendingFocused = true
                    return
                case .discarded: break
                }
            } else {
                await ledger.load()
                guard let book = ledger.book, ledger.failure == nil, !ledger.reviewStorageUnavailable else {
                    pendingFocused = true
                    return
                }
                if NativeShoppingCheckoutFlow.resolution(of: pending, in: book) == .recorded {
                    _ = await life.update { try $0.completeCheckout(listID: listID) }
                    return
                }
            }
            if await life.update({ try $0.discardPendingCheckout(listID: listID) }) {
                checkingOut = true
            } else {
                retry = NativeLifeRetry { try $0.discardPendingCheckout(listID: listID) }
            }
        }
    }

    struct NativeShoppingItemRoute: Identifiable {
        let id = UUID()
        let item: NativeShoppingItem?
    }

    extension NativeLifeBook {
        mutating func toggleBasket(itemID: UUID, listID: UUID) throws {
            let list = try shoppingPosition(listID)
            guard let item = shoppingLists[list].items.firstIndex(where: { $0.id == itemID }) else {
                throw DomainValidationError.missingReference("shopping item")
            }
            shoppingLists[list].items[item].inBasket.toggle()
        }

        mutating func removeItem(_ itemID: UUID, listID: UUID) throws {
            shoppingLists[try shoppingPosition(listID)].items.removeAll { $0.id == itemID }
        }

        mutating func toggleArchive(listID: UUID) throws {
            shoppingLists[try shoppingPosition(listID)].archived.toggle()
        }

        func shoppingPosition(_ listID: UUID) throws -> Int {
            guard let index = shoppingLists.firstIndex(where: { $0.id == listID }) else {
                throw DomainValidationError.missingReference("shopping list")
            }
            return index
        }
    }
#endif
