#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOwnedItemThread: View {
        let time: NativeOwnedItemTime
        @Environment(\.locale) private var locale
        @Figures private var figures
        @State private var step: Int?

        private var text: Localizer { Localizer(locale: locale) }

        var body: some View {
            if let thread = ThingThread(time), let today = figures.workTime(ofDay: time.days, time) {
                VStack(alignment: .leading, spacing: 20) {
                    readout(thread, today).accessibilityIdentifier("native.life.item.thread.value")
                    VStack(spacing: 8) {
                        ThreadMark(
                            drawing: ThingMark(thread: thread, place: step.map(ThingThread.place)),
                            height: ThingMark.height
                        )
                        .threadScrub($step) { thread.selection(at: $0.x) }
                        ThreadAxis(labels: labels(thread))
                    }
                }
                .padding(.vertical, 8)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("native.life.item.thread")
            }
        }

        private func readout(
            _ thread: ThingThread, _ today: (shown: String, spoken: String)
        ) -> some View {
            let day = step.map { thread.day(at: ThingThread.place(of: $0)) }
            let whole = time.ended ? text("It was with you for \(time.days) days") : text("\(time.days) days with you")
            let detail = day.map { text("Day \($0)") } ?? whole
            return ThreadReadout(
                label: text("Work time a day"), figure: day.flatMap { figures.workTime(ofDay: $0, time) } ?? today,
                details: [.init(shown: detail, spoken: detail)], lines: 1
            ) { direction in
                step = thread.selection(after: step, later: direction == .increment)
            }
        }

        private func labels(_ thread: ThingThread) -> [ThreadAxisLabel] {
            let today = ThreadAxisLabel(
                place: thread.place(of: Double(time.days)), text: text(time.ended ? "Last day" : "Today"))
            let end = Int(thread.end)
            let last = !time.ended && end > time.days ? [end] : []
            let days = [1, 365, 30].filter { $0 < time.days || (!time.ended && $0 < end) }
            return last.map { label($0, thread) } + [today] + days.map { label($0, thread) }
        }

        private func label(_ day: Int, _ thread: ThingThread) -> ThreadAxisLabel {
            .init(
                place: thread.place(of: Double(day)), text: text("Day \(day)"),
                value: figures.workTime(ofDay: day, time)?.shown)
        }
    }

    struct NativeOwnedItemTimeSection: View {
        let item: NativeOwnedItem
        let today: FinancialDate
        let edit: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden, let ledger = ledger.book {
                if NativeOwnedItems.endsBeforePurchase(item, ledger: ledger) {
                    Section {
                        Text.shell("The last day is before the purchase date.").foregroundStyle(Lumen.secondaryInk)
                        Button(action: edit) { Text.shell("Edit item").frame(minHeight: 44) }.nativeWriteControl()
                    }
                } else if let lifeTime,
                    let time = NativeOwnedItemTime.makeIfAvailable(
                        item, ledger: ledger, today: today, lifeTime: lifeTime)
                {
                    Section {
                        if time.hours == nil {
                            Text.shell("Unavailable").foregroundStyle(Lumen.secondaryInk)
                        } else {
                            NativeOwnedItemThread(time: time)
                        }
                    }
                }
            }
        }
    }

    struct NativeOwnedItemRateSection: View {
        let item: NativeOwnedItem
        let today: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden, lifeTime == nil, let ledger = ledger.book,
                NativeOwnedItemTime.makeIfAvailable(item, ledger: ledger, today: today, lifeTime: nil) != nil
            {
                Section { ThreadRateRow() }
            }
        }
    }

    struct NativeOwnedItemStrand: View {
        let count: Int

        var body: some View {
            ThreadMark(drawing: StrandMark(count: count), height: StrandMark.size.height)
                .frame(width: StrandMark.size.width)
        }
    }

    extension ThingThread {
        init?(_ time: NativeOwnedItemTime) {
            guard let hours = time.hours.flatMap(OverviewChartGeometry.number) else { return nil }
            self.init(minutes: hours * 60, days: time.days, ended: time.ended)
        }

        static func strands(_ times: [EntityID<OwnedItem>: NativeOwnedItemTime]) -> [EntityID<OwnedItem>: Int] {
            let threads = times.compactMapValues(ThingThread.init)
            let most = threads.values.map(\.today).max()
            let counts = threads.mapValues { StrandMark.count($0.thickness(on: Double($0.days), against: most)) }
            return Set(counts.values).count > 1 ? counts : [:]
        }
    }
#endif
