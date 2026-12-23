#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePromisedTimeLink: View {
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let book = ledger.book, NativePromisedTime.hasSource(in: book) {
                NavigationLink(value: ShellRoute.promisedTime(root: .planning, spaceID: ledger.spaceID.rawValue)) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Promised time")
                        Text.shell("Next 12 months, planned").font(Font.allo(.footnote))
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

        private enum Load {
            case loading
            case ready(NativePromisedTime)
            case unavailable
        }

        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures
        @State private var state = Load.loading
        @State private var released: Set<NativePromise.ID> = []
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
                    } else {
                        switch state {
                        case .loading: ProgressView()
                        case .ready(let time): content(time)
                        case .unavailable: Text.shell("Unavailable").foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                }
            }
            .accessibilityIdentifier("native.planning.promisedTime.page")
            .navigationTitle(Text.shell("Promised time")).toolbarTitleDisplayMode(.inline)
            .sheet(item: $payment) { NativeRepeatingPaymentSheet(id: $0.id) }
            .task(id: key) { await load() }
        }

        private func load() async {
            guard let lifeTime else {
                state = .loading
                return
            }
            guard let read = ledger.financialRead, let today = key.today else {
                state = .unavailable
                return
            }
            do {
                let time = try await offMainActor {
                    try NativePromisedTime.make(in: read.ledger, today: today, lifeTime: lifeTime)
                }
                guard !Task.isCancelled else { return }
                state = .ready(time)
            } catch {
                guard !Task.isCancelled else { return }
                NativeFailureLog.record("promised time", error)
                state = .unavailable
            }
        }

        @ViewBuilder private func content(_ time: NativePromisedTime) -> some View {
            if time.promises.isEmpty {
                Text.shell("No planned costs in the next 12 months.").foregroundStyle(Lumen.secondaryInk)
            } else {
                let inWorkDays = NativeLifeTime.countsInWorkDays([time.hours()])
                let unit = PromiseThread.unit(most: time.promises.flatMap(days).max() ?? 0)
                readout(time, inWorkDays).padding(.vertical, 8).listRowSeparator(.hidden)
                VStack(alignment: .leading, spacing: 8) {
                    if let line = figures.line(of: unit) { ThreadLegend(text: line) }
                    ThreadAxis(labels: labels(time.months))
                }
                .listRowSeparator(.hidden)
                ForEach(time.promises) { promise in
                    lane(promise, months: time.months, unit: unit, inWorkDays).listRowSeparator(.hidden)
                }
            }
        }

        private func readout(_ time: NativePromisedTime, _ inWorkDays: Bool) -> some View {
            let kept = time.kept(released)
            let estimated = kept.contains(where: \.isEstimate)
            let total = time.hours(without: released)
            let out = time.promises.filter { released.contains($0.id) }.map(\.name)
            var details: [FigureWords] = []
            if !out.isEmpty {
                let names = text("life.notCounted \(out.formatted(.list(type: .and).locale(locale)))")
                details.append(.init(shown: names, spoken: names))
            }
            if let total, let load = time.load(without: released) {
                if let average = figures.workTime(
                    NativeLifeTime.share(total, of: load.count), estimated: estimated, inWorkDays: inWorkDays)
                {
                    details.append(average.phrase.mapped { text("Average a month: \($0)") })
                }
                if out.isEmpty, let most = largest(load, in: time.months, of: kept, inWorkDays) {
                    details.append(most)
                }
            }
            return ThreadReadout(
                label: text("Next 12 months, planned"), figure: shown(total, estimated: estimated, inWorkDays),
                details: details)
        }

        private func shown(
            _ hours: ExactRational?, estimated: Bool, _ inWorkDays: Bool
        ) -> (shown: String, spoken: String) {
            figures.workTime(hours, estimated: estimated, inWorkDays: inWorkDays)?.text
                ?? (shown: text("Unavailable"), spoken: text("Unavailable"))
        }

        private func largest(
            _ load: [ExactRational], in months: [FinancialDate], of promises: [NativePromise], _ inWorkDays: Bool
        ) -> FigureWords? {
            let days = load.map { OverviewChartGeometry.number($0) ?? 0 }
            guard let most = days.max(), let index = days.firstIndex(of: most),
                load.count(where: { $0 == load[index] }) == 1
            else { return nil }
            let estimated = promises.contains { $0.isEstimate && $0.months?[index].isZero == false }
            let month = month(months[index], .wide)
            return figures.workTime(load[index], estimated: estimated, inWorkDays: inWorkDays)?.phrase
                .mapped { text("Largest in \(month): \($0)") }
        }

        private func lane(
            _ promise: NativePromise, months: [FinancialDate], unit: Double, _ inWorkDays: Bool
        ) -> some View {
            let isReleased = released.contains(promise.id)
            let mark = PromiseMark(
                thread: .init(months: days(promise).map { $0 / unit }, end: end(promise, months: months)),
                released: isReleased, scale: scale)
            let counted = Binding {
                !isReleased
            } set: {
                if $0 { released.remove(promise.id) } else { released.insert(promise.id) }
            }
            return VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top, spacing: 0) {
                    ThreadCheck(label: text("Count \(promise.name) in the total"), isOn: counted)
                        .accessibilityIdentifier("native.promisedTime.count.\(promise.id.uuid.uuidString)")
                    ThreadRow(
                        name: promise.name, note: note(promise),
                        value: shown(promise.hours, estimated: promise.isEstimate, inWorkDays),
                        summary: summary(promise, months, inWorkDays), dim: isReleased
                    ) {
                        open(promise)
                    }
                    .accessibilityIdentifier("native.promisedTime.promise.\(promise.id.uuid.uuidString)")
                }
                if promise.months != nil { ThreadMark(drawing: mark, height: mark.height) }
            }
        }

        private func open(_ promise: NativePromise) {
            switch promise.id {
            case .payment(let id): payment = .init(id: id)
            case .subscription(let id):
                shell.open(.subscription(root: root, spaceID: ledger.spaceID.rawValue, ownerID: id.rawValue))
            }
        }

        private func summary(
            _ promise: NativePromise, _ months: [FinancialDate], _ inWorkDays: Bool
        ) -> String? {
            guard promise.onlyDate == nil, let load = promise.months else { return nil }
            let paid = months.indices.filter { !load[$0].isZero }
            var parts: [String] = []
            if paid.count < months.count {
                parts.append(paid.map { month(months[$0], .wide) }.formatted(.list(type: .and).locale(locale)))
            }
            if paid.count > 1, let most = largest(load, in: months, of: [promise], inWorkDays) {
                parts.append(most.spoken)
            }
            if promise.end == nil { parts.append(text("No end date")) }
            return parts.isEmpty ? nil : parts.joined(separator: ", ")
        }
    }

    extension NativePromisedTimePage {
        private func days(_ promise: NativePromise) -> [Double] {
            (promise.months ?? []).map { (OverviewChartGeometry.number($0) ?? 0) / 8 }
        }

        private func end(_ promise: NativePromise, months: [FinancialDate]) -> Double? {
            guard case .last(let last) = promise.end, let index = months.lastIndex(where: { $0 <= last }),
                let paid = promise.months?.lastIndex(where: { !$0.isZero })
            else { return nil }
            return min(Double(index) + Double(last.day) / Double(months[index].daysInMonth), Double(paid + 1))
        }

        private func note(_ promise: NativePromise) -> String? {
            if let only = promise.onlyDate { return NativePlanText.day(only, locale: locale) }
            return switch promise.end {
            case .last(let last): text("Until \(NativePlanText.day(last, locale: locale))")
            case .planned(let last): text("Planned until \(NativePlanText.day(last, locale: locale))")
            case nil: nil
            }
        }

        private func labels(_ months: [FinancialDate]) -> [ThreadAxisLabel] {
            let shown =
                textSize.isAccessibilitySize ? [0, months.count - 1] : Array(stride(from: 0, to: months.count, by: 3))
            return shown.map {
                .init(place: (Double($0) + 0.5) / Double(months.count), text: month(months[$0], .abbreviated))
            }
        }

        private func month(_ day: FinancialDate, _ width: Date.FormatStyle.Symbol.Month) -> String {
            guard let date = NativeFinancialDay.display(day) else { return "" }
            return date.formatted(
                Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian)).month(width))
        }
    }
#endif
