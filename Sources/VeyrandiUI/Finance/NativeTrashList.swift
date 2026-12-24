#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTrashList: View {
        enum NavigationContext { case root, settings }
        private struct Review: Identifiable {
            let id: UUID
            let failure: NativeLedgerSession.Failure?
        }
        private struct Cue: Equatable {
            let groups: [UUID]?
            let visible: Bool
        }

        let spaceID: UUID
        let context: NavigationContext
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var opened: UUID?
        @State private var review: Review?
        @State private var thread: NativeTrashThread?
        @State private var known: [LedgerTrashEntry] = []
        @State private var onScreen = false
        @State private var covered = false
        @State private var arriving = false
        @State private var restorations = 0
        @State private var height = 0.0

        private var book: LedgerBook? { ledger.spaceID.rawValue == spaceID ? ledger.book : nil }
        private var entries: [LedgerTrashEntry] {
            (book?.trash ?? []).sorted { $0.group.removedAt > $1.group.removedAt }
        }
        private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }

        var body: some View {
            let entries = entries
            let groups = entries.map(\.group.id.rawValue)
            LumenList {
                if let book {
                    Section { lead(entries).lumenOpenRows().listRowInsets(.bottom, 0) }
                    if !entries.isEmpty {
                        Section { ForEach(entries, id: \.group.id) { row($0, in: book).listRowInsets(.bottom, 0) } }
                    }
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .animation(still ? nil : Motion.settle(), value: groups)
            .onGeometryChange(for: Double.self) {
                $0.size.height
            } action: {
                height = $0
            }
            .nativeChangeHaptic(.success, on: restorations)
            .navigationTitle(Text.shell("Trash"))
            .navigationDestination(item: $opened) { NativeTrashDetail(spaceID: spaceID, groupID: $0) }
            .sheet(item: $review) { choice in
                NativeRecordReviewSheet(
                    action: .restore(.init(spaceID: .init(spaceID), id: .init(choice.id))), earlier: choice.failure
                ) {
                    review = nil
                    restorations += 1
                    NativeTrashRestore.announce(locale)
                }
            }
            .onAppear { onScreen = true }
            .onDisappear {
                onScreen = false; covered = true
            }
            .task(id: Cue(groups: book == nil ? nil : groups, visible: onScreen && review == nil)) {
                await settle(entries)
            }
        }

        private func lead(_ entries: [LedgerTrashEntry]) -> some View {
            let empty = entries.isEmpty && known.isEmpty
            return VStack(spacing: 20) {
                NativeTrashThreadMark(thread: thread ?? NativeTrashThread(loops(entries)), still: still)
                if empty {
                    VStack(spacing: 4) {
                        Text.shell("Trash is empty").font(Font.allo(.body, weight: .medium))
                        Text.shell("Deleted records stay here for 30 days.")
                            .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    }
                    .multilineTextAlignment(.center)
                    .opacity(arriving ? 0 : 1)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.trash.empty")
                }
            }
            .frame(maxWidth: .infinity, minHeight: empty ? height * 0.7 : nil, alignment: arriving ? .top : .center)
        }

        private func row(_ entry: LedgerTrashEntry, in book: LedgerBook) -> some View {
            let group = entry.group.id.rawValue
            let line =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
            return VStack(alignment: .leading, spacing: 4) {
                Button {
                    open(group)
                } label: {
                    NativeTrashRecords(entry: entry).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.trash.group.\(group.uuidString)")
                line {
                    NativeTrashTimeLeft(entry: entry).frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        Task { await restore(entry) }
                    } label: {
                        Text.shell("Restore").frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(.borderless)
                    .disabled(ledger.isSaving || ledger.isLoading)
                    .accessibilityLabel(Text(verbatim: restoreLabel(entry, in: book)))
                    .accessibilityInputLabels([Text.shell("Restore")])
                    .accessibilityIdentifier("native.trash.restore.\(group.uuidString)")
                    .nativeWriteControl()
                }
            }
        }

        private func restoreLabel(_ entry: LedgerTrashEntry, in book: LedgerBook) -> String {
            let localizer = Localizer(locale: locale)
            let date = entry.snapshots.first.flatMap { NativeFinancialDay.display($0.date) }?
                .formatted(.dateTime.day().month().year().shown(in: locale))
            let title = entry.priorEvents.first.flatMap {
                NativeTransactionRowNames(event: $0, book: book, hidden: hidden).title
            }
            let name = entry.count == 1 ? title ?? date : localizer("\(entry.count) records")
            return [localizer("Restore"), name].compactMap(\.self).listed(in: locale)
        }

        private func open(_ group: UUID) {
            switch context {
            case .settings: opened = group
            case .root: shell.open(.trashedRecord(root: .transactions, spaceID: spaceID, groupID: group))
            }
        }

        private func restore(_ entry: LedgerTrashEntry) async {
            switch await NativeTrashRestore.atOnce(entry, at: ledger.now(), ledger: ledger) {
            case .restored:
                restorations += 1
                NativeTrashRestore.announce(locale)
            case .needsReview(let failure):
                covered = true
                review = Review(id: entry.group.id.rawValue, failure: failure)
            }
        }

        private func loops(_ entries: [LedgerTrashEntry]) -> [NativeTrashThread.Loop] {
            entries.map {
                let left = $0.group.purgeAfter.timeIntervalSince(ledger.now())
                return .init(id: $0.group.id.rawValue, timeLeft: left / LifecycleState.recoveryWindow)
            }
        }

        private func settle(_ entries: [LedgerTrashEntry]) async {
            guard onScreen, review == nil, let book else { return }
            let loops = loops(entries)
            let before = thread ?? NativeTrashThread(loops)
            var next = before
            next.update(loops, restored: Set(known.filter { $0.returned(to: book) }.map(\.group.id.rawValue)))
            let event = next.returned.count > before.returned.count
            let leaves = event && loops.isEmpty && !still
            if loops.isEmpty, !leaves { next = .init([]) }
            if event, covered { guard (try? await Task.sleep(for: Motion.long)) != nil else { return } }
            covered = false
            let motion = still ? Motion.settle(Motion.reduced) : Motion.lumen
            withAnimation(event && (leaves || !loops.isEmpty) ? motion : nil) { thread = next }
            if leaves { guard (try? await Task.sleep(for: Motion.long)) != nil else { return } }
            known = entries
            guard leaves else { return }
            arriving = true
            defer { arriving = false }
            guard (try? await Task.sleep(for: Motion.stagger)) != nil else { return }
            withAnimation(Motion.settle()) { arriving = false }
            guard (try? await Task.sleep(for: Motion.lumenDuration - Motion.long)) != nil else { return }
            withAnimation(Motion.fade) { thread = .init([]) }
        }
    }

    extension LedgerTrashEntry {
        var count: Int { priorEvents.count + snapshots.count }

        func returned(to book: LedgerBook) -> Bool {
            let events = Set(book.events.filter(\.metadata.state.hasFinancialEffect).map(\.id))
            let kept = Set(book.capital.snapshots.filter(\.metadata.state.hasFinancialEffect).map(\.id))
            return priorEvents.allSatisfy { events.contains($0.id) } && snapshots.allSatisfy { kept.contains($0.id) }
        }

        func daysLeft(at instant: Date) -> Int {
            max(1, Int((group.purgeAfter.timeIntervalSince(instant) / 86_400).rounded(.up)))
        }
    }

    @MainActor enum NativeTrashRestore {
        enum Outcome { case restored, needsReview(NativeLedgerSession.Failure?) }

        static func atOnce(_ entry: LedgerTrashEntry, at instant: Date, ledger: NativeLedgerSession) async -> Outcome {
            guard entry.count == 1, !ledger.isSaving, !ledger.isLoading, let read = ledger.financialRead
            else { return .needsReview(nil) }
            guard
                let command = NativeRecordActions.restoreIfAvailable(
                    .init(spaceID: ledger.spaceID, id: entry.group.id), book: read.ledger, deviceID: ledger.deviceID,
                    operationID: UUID(), at: instant)
            else { return .needsReview(nil) }
            let saved = await ledger.commitOnce(command, expectedBasis: read.basis, at: instant)
            return saved ? .restored : .needsReview(ledger.failure)
        }

        static func announce(_ locale: Locale) {
            AccessibilityNotification.Announcement(Localizer(locale: locale)("Restored")).post()
        }
    }

    private struct NativeTrashRecords: View {
        let entry: LedgerTrashEntry

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(entry.priorEvents, id: \.id) { NativeTransactionRow(event: $0) }
                NativeTrashSnapshots(values: entry.snapshots)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private struct NativeTrashTimeLeft: View {
        let entry: LedgerTrashEntry
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            Text.shell("\(entry.daysLeft(at: ledger.now())) days left")
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }
    }

    struct NativeTrashDetail: View {
        let spaceID: UUID
        let groupID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var reviewing = false
        @State private var departing: LedgerTrashEntry?
        @State private var restored = false
        @State private var failure: NativeLedgerSession.Failure?

        private var entry: LedgerTrashEntry? {
            guard ledger.spaceID.rawValue == spaceID else { return nil }
            return ledger.book?.trash.first { $0.group.id.rawValue == groupID }
        }

        var body: some View {
            LumenList {
                if let shown = entry ?? departing {
                    Section {
                        NativeTrashRecords(entry: shown)
                    } footer: {
                        NativeTrashTimeLeft(entry: shown)
                    }
                    Button {
                        Task { await restore(shown) }
                    } label: {
                        Text.shell(shown.count == 1 ? "Restore" : "Restore records")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(entry == nil || ledger.isSaving || ledger.isLoading)
                    .accessibilityIdentifier("native.trash.restore").nativeWriteControl()
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .nativeResultHaptic(.success, when: restored)
            .navigationTitle(Text.shell("Trash"))
            .sheet(isPresented: $reviewing, onDismiss: keepAvailable) {
                NativeRecordReviewSheet(
                    action: .restore(.init(spaceID: .init(spaceID), id: .init(groupID))), earlier: failure
                ) {
                    reviewing = false
                    finish()
                }
            }
        }

        private func keepAvailable() {
            if entry != nil { departing = nil }
        }

        private func restore(_ shown: LedgerTrashEntry) async {
            departing = shown
            switch await NativeTrashRestore.atOnce(shown, at: ledger.now(), ledger: ledger) {
            case .restored: finish()
            case .needsReview(let failure):
                self.failure = failure
                reviewing = true
            }
        }

        private func finish() {
            restored = true
            NativeTrashRestore.announce(locale)
            dismiss()
        }
    }
#endif
