#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePromisedTimeLink: View {
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let planning = ledger.book?.planning,
                !planning.repeatingPayments.isEmpty || !planning.subscriptions.isEmpty
            {
                NavigationLink(value: ShellRoute.promisedTime(root: .planning, spaceID: ledger.spaceID.rawValue)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Promised time")
                        Text.shell("Next 12 months").font(Font.allo(.footnote))
                            .foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
                .accessibilityIdentifier("native.planning.promisedTime")
            }
        }
    }

    struct NativePromisedTimePage: View {
        private struct Key: Hashable {
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let lifeTime: NativeLifeTime?
        }

        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures
        @State private var loaded: (key: Key, time: NativePromisedTime?)?
        @State private var released: NativePromise.ID?
        @State private var payment: NativeRepeatingPaymentRoute?
        @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

        private var text: Localizer { Localizer(locale: locale) }
        private var key: Key {
            .init(basis: ledger.financialRead?.basis, today: ledger.financialDay(referenceDate), lifeTime: lifeTime)
        }

        var body: some View {
            LumenList {
                Section {
                    if hidden {
                        Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                    } else if lifeTime == nil {
                        ThreadRateRow()
                    } else if let loaded, loaded.key == key {
                        if let time = loaded.time {
                            content(time)
                        } else {
                            Text.shell("Unavailable").foregroundStyle(Lumen.secondaryInk)
                        }
                    } else {
                        ProgressView()
                    }
                }
            }
            .accessibilityIdentifier("native.planning.promisedTime.page")
            .navigationTitle(Text.shell("Promised time")).toolbarTitleDisplayMode(.inline)
            .sheet(item: $payment) { NativeRepeatingPaymentSheet(id: $0.id) }
            .task(id: key) { await load() }
        }

        private func load() async {
            let key = key
            guard let read = ledger.financialRead, let today = key.today, let lifeTime else { return }
            do {
                let time = try await offMainActor {
                    try NativePromisedTime.make(in: read.ledger, today: today, lifeTime: lifeTime)
                }
                guard !Task.isCancelled else { return }
                loaded = (key, time)
            } catch {
                guard !Task.isCancelled else { return }
                loaded = (key, nil)
            }
        }

        @ViewBuilder private func content(_ time: NativePromisedTime) -> some View {
            if time.promises.isEmpty {
                Text.shell("No planned costs in the next 12 months.").foregroundStyle(Lumen.secondaryInk)
            } else {
                let chosen = time.promises.first { $0.id == released }
                readout(time, chosen).padding(.vertical, 8).listRowSeparator(.hidden)
                let unit = PromiseThread.unit(most: time.promises.flatMap(days).max() ?? 0)
                ThreadAxis(labels: labels(time.months)).listRowSeparator(.hidden)
                ForEach(time.promises) { promise in
                    lane(promise, months: time.months, unit: unit)
                        .listRowSeparator(.hidden)
                    if promise.id == released { opening(promise) }
                }
            }
        }

        private func readout(_ time: NativePromisedTime, _ chosen: NativePromise?) -> some View {
            let estimated = time.promises.contains { $0.isEstimate && $0.id != chosen?.id }
            let total = figure(time.hours(without: chosen?.id), estimated: estimated)
            let excluded = chosen.map { text("Excluded: \($0.name)") }
            var details = excluded.map { [FigureWords(shown: $0, spoken: $0)] } ?? []
            if let total, let load = time.load(without: chosen?.id) {
                let average = NativeLifeTime.share(total.hours, of: load.count)
                if let average = figure(average, estimated: estimated) {
                    details.append(words(average.phrase) { text("Average a month: \($0)") })
                }
                if chosen == nil, let most = largest(load, estimated: estimated) {
                    let month = month(time.months[most.index], .wide)
                    details.append(words(most.time.phrase) { text("Largest in \(month): \($0)") })
                }
            }
            return ThreadReadout(
                label: text("Next 12 months"),
                figure: total?.text ?? (shown: text("Unavailable"), spoken: text("Unavailable")), details: details)
        }

        private func largest(_ load: [ExactRational], estimated: Bool) -> (index: Int, time: FigureTime)? {
            let days = load.map { OverviewChartGeometry.number($0) ?? 0 }
            guard let most = days.max(), let index = days.firstIndex(of: most),
                load.count(where: { $0 == load[index] }) == 1
            else { return nil }
            return figure(load[index], estimated: estimated).map { (index, $0) }
        }

        private func lane(_ promise: NativePromise, months: [FinancialDate], unit: Double) -> some View {
            let mark = PromiseMark(
                thread: .init(months: days(promise).map { $0 / unit }, end: end(promise, months: months)),
                released: promise.id == released, scale: scale)
            let value =
                figures.workTime(promise.hours, estimated: promise.isEstimate)
                ?? (shown: text("Unavailable"), spoken: text("Unavailable"))
            return ThreadRow(
                name: promise.name, note: promise.id == released ? text("Not counted") : note(promise), value: value,
                dim: promise.id == released, selected: false
            ) {
                released = released == promise.id ? nil : promise.id
            } below: {
                if promise.months != nil { ThreadMark(drawing: mark, height: mark.height) }
            }
            .accessibilityIdentifier("native.promisedTime.promise.\(promise.id.uuid.uuidString)")
        }

        @ViewBuilder private func opening(_ promise: NativePromise) -> some View {
            Group {
                switch promise.id {
                case .payment(let id):
                    Button {
                        payment = .init(id: id)
                    } label: {
                        Text.shell("Open \(promise.name)")
                    }
                case .subscription(let id):
                    NavigationLink(
                        value: ShellRoute.subscription(
                            root: root, spaceID: ledger.spaceID.rawValue, ownerID: id.rawValue)
                    ) {
                        Text.shell("Open \(promise.name)")
                    }
                }
            }
            .accessibilityIdentifier("native.promisedTime.open")
        }

        private func figure(_ hours: ExactRational?, estimated: Bool) -> FigureTime? {
            hours.flatMap {
                figures.inTime.times([
                    FigureEntry(hours: $0, money: $0.isZero ? .zero : .one, as: .level, estimated: estimated)
                ])?.first
            }
        }

        private func days(_ promise: NativePromise) -> [Double] {
            (promise.months ?? []).map { (OverviewChartGeometry.number($0) ?? 0) / 8 }
        }

        private func end(_ promise: NativePromise, months: [FinancialDate]) -> Double? {
            guard case .last(let last) = promise.end, let index = months.lastIndex(where: { $0 <= last }),
                let paid = promise.months?.lastIndex(where: { !$0.isZero })
            else { return nil }
            let length = index + 1 < months.count ? months[index].days(to: months[index + 1]) : 31
            return min(Double(index) + min(Double(last.day) / Double(length), 1), Double(paid + 1))
        }

        private func note(_ promise: NativePromise) -> String? {
            if let only = promise.onlyDate { return day(only) }
            return switch promise.end {
            case .last(let last): text("Until \(day(last))")
            case .planned(let last): text("Planned until \(day(last))")
            case nil: nil
            }
        }

        private func labels(_ months: [FinancialDate]) -> [ThreadAxisLabel] {
            stride(from: 0, to: months.count, by: 3).map {
                .init(place: (Double($0) + 0.5) / Double(months.count), text: month(months[$0], .abbreviated))
            }
        }

        private func month(_ day: FinancialDate, _ width: Date.FormatStyle.Symbol.Month) -> String {
            guard let date = NativeFinancialDay.display(day) else { return "" }
            return date.formatted(
                Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian)).month(width))
        }

        private func day(_ day: FinancialDate) -> String {
            NativeFinancialDay.display(day)?.formatted(
                .dateTime.day().month(.abbreviated).year().locale(locale)) ?? ""
        }

        private func words(_ words: FigureWords, in sentence: (String) -> String) -> FigureWords {
            .init(shown: sentence(words.shown), spoken: sentence(words.spoken))
        }
    }
#endif
