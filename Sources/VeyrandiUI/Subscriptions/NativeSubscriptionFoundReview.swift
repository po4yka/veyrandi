#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionFoundReview: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var chosen: Set<SubscriptionPattern> = []
        private var chosenCount: Int { found.filter { chosen.contains($0.id) }.count }
        @State private var dismissed: Set<SubscriptionPattern> = []
        @State private var saving = false
        @State private var failed = false
        @State private var added = 0
        @State private var found: [NativeSubscriptionFound] = []

        private struct Inputs: Equatable {
            let generation: Revision?
            let dismissed: Set<SubscriptionPattern>
        }

        var body: some View {
            LumenList {
                if found.isEmpty {
                    Text.shell("No repeating charges found. A charge needs at least three similar payments.")
                } else {
                    ForEach(found) { item in row(item) }
                }
                if added > 0 { Text.shell("Added \(added) subscriptions.") }
                if failed { Text.shell("Some subscriptions could not be saved. Try again.") }
            }
            .navigationTitle(Text.shell("Found in your records"))
            .task(id: Inputs(generation: ledger.book?.generation, dismissed: dismissed)) { refresh() }
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await add() }
                } label: {
                    Text.shell(chosenCount == 0 ? "Choose subscriptions to add" : "Add \(chosenCount) subscriptions")
                        .shellTintInk()
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(chosenCount == 0 || saving)
                .padding()
                .accessibilityIdentifier("native.subscription.found.add")
            }
        }

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        private func refresh() {
            guard let read = ledger.financialRead, let today else { found = []; return }
            found =
                NativeSubscriptionDiscoveryReview.foundIfAvailable(read: read, today: today, dismissed: dismissed) ?? []
        }

        private func row(_ item: NativeSubscriptionFound) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Toggle(
                    isOn: Binding(
                        get: { chosen.contains(item.id) },
                        set: { if $0 { chosen.insert(item.id) } else { chosen.remove(item.id) } })
                ) {
                    HStack(spacing: 12) {
                        NativeEntityMark(
                            identity: .subscription(nil, service: NativeServiceCatalog.named(item.name)))
                        facts(item)
                    }
                }
                .accessibilityIdentifier("native.subscription.found.\(item.name)")
                Button {
                    chosen.remove(item.id)
                    dismissed.insert(item.id)
                } label: {
                    Text.shell("Not a subscription")
                }
                .buttonStyle(.actionCapsule)
                .font(Font.allo(.footnote))
            }
        }

        private func facts(_ item: NativeSubscriptionFound) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: NativeNameMask.name(item.name, hidden: hidden))
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.footnote))
                } else {
                    Text(verbatim: Localizer(locale: locale).money(item.latest))
                        .font(Font.allo(.footnote)).monospacedDigit()
                }
                Text(
                    item.dates.compactMap(NativeFinancialDay.display).map {
                        $0.formatted(.dateTime.shown(in: locale).day().month())
                    }, format: .list(type: .and)
                )
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                if item.candidate.uncertain { Text.shell("The price varied.").font(Font.allo(.footnote)) }
            }
        }

        private func add() async {
            guard let today else { return }
            let instant = ledger.instant(referenceDate)
            saving = true
            defer { saving = false }
            failed = false
            for item in found where chosen.contains(item.id) {
                guard
                    let plan = NativeSubscriptionDiscoveryReview.planIfAvailable(
                        item, spaceID: ledger.spaceID, today: today, at: instant),
                    await NativeSubscriptionQuickSave.save(
                        plan, original: nil, ledger: ledger, today: today, at: instant)
                else {
                    failed = true
                    continue
                }
                chosen.remove(item.id)
                added += 1
            }
        }
    }
#endif
