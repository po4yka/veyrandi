#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOwnedItemThread: View {
        private static let steps = 60

        let time: NativeOwnedItemTime
        @Environment(\.locale) private var locale
        @Figures private var figures
        @State private var step: Int?

        private var text: Localizer { Localizer(locale: locale) }

        var body: some View {
            if let thread = ThingThread(time), let today = figures.workTime(ofDay: time.days, time) {
                VStack(alignment: .leading, spacing: 20) {
                    readout(thread, today)
                    VStack(spacing: 8) {
                        ThreadMark(
                            drawing: ThingMark(thread: thread, place: step.map(Self.place)), height: ThingMark.height
                        )
                        .threadScrub($step) { place in
                            let step = min(Int(place * Double(Self.steps)), Self.steps - 1)
                            return thread.day(at: Self.place(step)) == time.days ? nil : step
                        }
                        ThreadAxis(labels: labels(thread, today))
                    }
                }
                .padding(.vertical, 8)
                .accessibilityIdentifier("native.life.item.thread")
            }
        }

        private static func place(_ step: Int) -> Double { (Double(step) + 0.5) / Double(steps) }

        private func readout(
            _ thread: ThingThread, _ today: (shown: String, spoken: String)
        ) -> some View {
            let day = step.map { thread.day(at: Self.place($0)) }
            let detail = day.map { text("Day \($0)") } ?? text("\(time.days) days with you")
            return ThreadReadout(
                label: text("Work time a day"), figure: day.flatMap { figures.workTime(ofDay: $0, time) } ?? today,
                details: [.init(shown: detail, spoken: detail)], lines: 1)
        }

        private func labels(
            _ thread: ThingThread, _ today: (shown: String, spoken: String)
        ) -> [ThreadAxisLabel] {
            var labels = [
                ThreadAxisLabel(
                    place: thread.place(of: Double(time.days)), text: text(time.ended ? "Last day" : "Today"),
                    value: today)
            ]
            let marks = [(1, text("\(1) days")), (365, text("\(1) years")), (30, text("\(1) months"))]
            for (day, name) in marks where Double(day) <= thread.end {
                let place = thread.place(of: Double(day))
                guard labels.allSatisfy({ abs($0.place - place) > 0.2 }) else { continue }
                labels.append(.init(place: place, text: name, value: figures.workTime(ofDay: day, time)))
            }
            return labels.sorted { $0.place < $1.place }
        }
    }

    struct NativeOwnedItemStrand: View {
        let time: NativeOwnedItemTime
        let most: Double

        var body: some View {
            if let thread = ThingThread(time) {
                ThreadMark(
                    drawing: StrandMark(thickness: thread.thickness(on: Double(thread.days), against: most)),
                    height: StrandMark.size.height
                )
                .frame(width: StrandMark.size.width)
            }
        }
    }

    extension ThingThread {
        init?(_ time: NativeOwnedItemTime) {
            guard let hours = OverviewChartGeometry.number(time.hours) else { return nil }
            self.init(minutes: hours * 60, days: time.days, ended: time.ended)
        }
    }

    extension FigureRenderer {
        func workTime(ofDay day: Int, _ time: NativeOwnedItemTime) -> (shown: String, spoken: String)? {
            workTime(time.hours(onDay: day))
        }

        func workTime(_ hours: ExactRational?, estimated: Bool = false) -> (shown: String, spoken: String)? {
            guard inTime.showsTime, let hours else { return nil }
            if NativeLifeTime.difference(hours, NativeLifeTime.share(.one, of: 60))?.isNegative == true {
                return (shown: localizer("< 1 min"), spoken: localizer("Less than 1 minute"))
            }
            return inTime.text(FigureEntry(hours: hours, money: .one, as: .level, estimated: estimated))
        }
    }
#endif
