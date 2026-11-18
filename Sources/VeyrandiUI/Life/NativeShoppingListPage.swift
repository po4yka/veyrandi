#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One shopping list: the basket estimate, the items, the checkout, and the checkout history. Check and edit
    /// change only the estimate; only a reviewed checkout records an expense.
    struct NativeShoppingListPage: View {
        let listID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(ShellState.self) private var shell
        @State private var itemEditor: NativeShoppingItemRoute?
        @State private var checkingOut = false
        @State private var reversing: NativeShoppingCheckout?
        @State private var editingList = false
        @State private var retry: NativeLifeRetry?
        @State private var resolving = false
        @AccessibilityFocusState private var pendingFocused: Bool

        private var list: NativeShoppingList? { life?.book?.shoppingLists.first { $0.id == listID } }

        var body: some View {
            List {
                if let list {
                    NativeShoppingEstimateSection(list: list)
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
            .navigationTitle(Text(verbatim: list?.name ?? ""))
            .accessibilityIdentifier("native.life.list")
            // The ledger read is part of the key: a checkout that the ledger accepted later is finished without a tap.
            .task(id: PendingKey(checkout: list?.pendingCheckout?.id, basis: ledger.financialRead?.basis)) {
                await resolvePending(retry: false)
            }
            .sheet(item: $itemEditor) { route in
                if let life, let list {
                    NativeShoppingItemForm(session: life, list: list, existing: route.item)
                }
            }
            .sheet(isPresented: $checkingOut) {
                if let life, let list { NativeShoppingCheckoutSheet(session: life, list: list) }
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

        /// The pending checkout. The status is unknown only when the ledger reports an unknown outcome or is not
        /// read; otherwise the ledger holds no expense of the checkout. Review again abandons the retained review.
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
                    Text.shell("Retry").frame(minHeight: 44)
                }
                .disabled(busy)
                .accessibilityIdentifier("native.life.checkout.retry")
                Button {
                    Task { await reviewAgain() }
                } label: {
                    Text.shell("Review again").frame(minHeight: 44)
                }
                .disabled(busy)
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
                    Text.shell("Add item").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.item.add").nativeWriteControl()
            } header: {
                Text.shell("Shopping items")
            }
        }

        @ViewBuilder private func actionsSection(_ list: NativeShoppingList) -> some View {
            Section {
                if let recorded = list.recordedCheckout {
                    Text.shell("Checkout is already recorded. Open the linked actual.")
                        .accessibilityIdentifier("native.life.checkout.recorded")
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: shell.selection, spaceID: ledger.spaceID.rawValue,
                            eventID: recorded.eventID.rawValue)
                    ) {
                        Text.shell("Source record")
                    }
                    .accessibilityIdentifier("native.life.checkout.source")
                } else {
                    Button {
                        checkingOut = true
                    } label: {
                        Text.shell("Review checkout").frame(minHeight: 44)
                    }
                    .disabled(list.pendingCheckout != nil || ledger.financialRead == nil)
                    .accessibilityIdentifier("native.life.checkout.review")
                }
                Button {
                    editingList = true
                } label: {
                    Text.shell("Edit shopping list").frame(minHeight: 44)
                }
                .accessibilityIdentifier("native.life.list.edit").nativeWriteControl()
                Button {
                    Task { await change { try $0.toggleArchive(listID: listID) } }
                } label: {
                    Text.shell(list.archived ? "Restore" : "Archive").frame(minHeight: 44)
                }
                .disabled(saving)
                .accessibilityIdentifier("native.life.list.archive")
            }
        }

        private func change(_ edit: @escaping (inout NativeLifeBook) throws -> Void) async {
            retry = await life?.write(edit)
        }

        /// Finishes a pending checkout whose expense the ledger holds. A retry commits the retained review again;
        /// without a retained review nothing was written, so the pending checkout is removed.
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
                if await ledger.commit(review.command, expectedBasis: review.basis, at: Date()) {
                    _ = await life.update { try $0.completeCheckout(listID: listID) }
                } else {
                    pendingFocused = true
                }
            } else if ledger.failure == nil, !ledger.reviewStorageUnavailable {
                // An unreadable review store can still hold the reviewed expense, so the checkout stays pending.
                _ = await life.update { try $0.discardPendingCheckout(listID: listID) }
            }
        }

        /// Abandons the retained review of the pending checkout, as the checkout sheet does. A review the ledger
        /// already accepted completes the checkout; a discarded one removes the pending checkout and opens the
        /// checkout sheet again. A blocked abandonment keeps the pending checkout.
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
