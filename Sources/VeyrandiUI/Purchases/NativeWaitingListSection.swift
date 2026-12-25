#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWaitingListSection: View {
        let session: NativePurchaseSession
        let weave: NativeWaitThreads
        let still: Bool
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let waits = NativeWaitDecisions.open(session.book.waits)
            let next = NativeWaitThreads(waits: session.book.waits, now: ledger.now())
            let marked = !textSize.isAccessibilitySize && !(weave.threads.isEmpty && next.threads.isEmpty)
            Section {
                if marked {
                    NativeWaitThreadsMark(threads: weave.threads, still: still)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                }
                if waits.isEmpty {
                    Text.shell("Nothing is waiting.")
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.purchases.empty")
                }
                Button {
                    present(.check)
                } label: {
                    Text.shell("Check a purchase")
                }
                .buttonStyle(.actionCapsule)
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                .listRowInsets(.top, marked ? 12 : nil)
                .accessibilityIdentifier("native.purchases.check")
                ForEach(waits) { wait in
                    NativeWaitRow(wait: wait, now: ledger.now(), present: present)
                }
            } header: {
                Text.shell("Waiting list")
            }
        }
    }

    struct NativeWaitRow: View {
        let wait: NativePurchaseWait
        let now: Date
        let present: (NativePurchaseSheet) -> Void
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.amountsHidden) private var hidden
        @PurchaseText private var text

        var body: some View {
            Button {
                present(.decide(wait))
            } label: {
                LabeledContent {
                    let price = text.amount(wait.price)
                    Text(verbatim: price.shown).monospacedDigit().accessibilityLabel(Text(verbatim: price.spoken))
                } label: {
                    HStack(spacing: 12) {
                        if !textSize.isAccessibilitySize, let thread = NativeWaitThread(wait, now: now) {
                            NativeWaitThreadMark(thread: thread)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: NativeNameMask.name(wait.name, hidden: hidden))
                            status
                        }
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("native.purchases.wait.\(wait.id.uuidString)")
        }

        @ViewBuilder private var status: some View {
            let ready = wait.status(at: now) == .readyToDecide
            Group {
                switch wait.outcome {
                case .bought: Text.shell("Bought")
                case .skipped: Text.shell("Skipped")
                case .removed: Text.shell("Removed")
                case nil where ready: Text.shell("Ready to decide")
                case nil: Text.shell("\(wait.daysLeft(at: now)) days left")
                }
            }
            .font(Font.allo(.footnote, weight: ready ? .medium : .regular))
            .foregroundStyle(ready ? AnyShapeStyle(.primary) : AnyShapeStyle(Lumen.secondaryInk))
        }
    }
#endif
