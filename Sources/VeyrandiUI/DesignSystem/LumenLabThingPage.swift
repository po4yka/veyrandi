#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiPresentation

    struct LumenLabThingPage: View {
        private struct Thing: Sendable {
            let name: String
            let since: String
            let price: String
            let time: LumenLabThingTime
        }

        private static let things = [
            Thing(
                name: "Winter coat", since: "22 Dec 2024", price: "€480.00",
                time: .init(minutes: 24 * 60, days: 732)),
            Thing(name: "Laptop", since: "4 Sep 2026", price: "€1,800.00", time: .init(minutes: 90 * 60, days: 111)),
            Thing(name: "Bicycle", since: "12 May 2023", price: "€900.00", time: .init(minutes: 45 * 60, days: 1322)),
            Thing(name: "Headphones", since: "Today", price: "€160.00", time: .init(minutes: 8 * 60, days: 1)),
            Thing(name: "Kettle", since: "2 Feb 2024", price: "€30.00", time: .init(minutes: 90, days: 1056)),
        ]
        private static let most = things.map(\.time.today).max() ?? 1
        private static let order = things.indices.sorted { things[$0].time.today > things[$1].time.today }
        private static let steps = 60

        @State private var selected = Int(LumenLabLaunch.state.prefix(1)) ?? 0
        @State private var step: Int? = LumenLabLaunch.state.split(separator: ".").last { $0.first == "s" }
            .flatMap { Int($0.dropFirst()) }

        private var thing: Thing { Self.things[selected] }

        var body: some View {
            VStack(alignment: .leading, spacing: Lumen.cardGap) {
                VStack(alignment: .leading, spacing: 18) {
                    readout
                    mark
                }
                .lumenCard()
                VStack(spacing: 0) {
                    fact("Price", thing.price)
                    fact("Work time", LumenLabDays.time(thing.time.minutes))
                    fact("Acquired", thing.since)
                }
                .lumenCard()
                VStack(spacing: 0) {
                    ForEach(Self.order, id: \.self) { row($0) }
                }
                .lumenCard()
            }
        }

        private var readout: some View {
            let time = thing.time
            guard let step else {
                return LumenLabReadout(
                    label: thing.name, figure: LumenLabDays.time(time.today), unit: "of work for each day",
                    detail: time.days == 1 ? "Today is the first day" : "\(time.days.formatted()) days with you")
            }
            let day = Int(time.day(at: (Double(step) + 0.5) / Double(Self.steps)).rounded())
            return LumenLabReadout(
                label: thing.name, figure: LumenLabDays.time(time.minutes(on: Double(day))),
                unit: "of work for each day",
                detail: day > time.days ? "After \(day.formatted()) days with you" : "Day \(day.formatted())")
        }

        private var mark: some View {
            VStack(spacing: 6) {
                LumenLabMark(
                    model: LumenLabThingMark(
                        time: thing.time, place: step.map { (Double($0) + 0.5) / Double(Self.steps) }), height: 132
                ) { $0.draw(in: $1, &$2, $3) }
                .lumenLabScrub(count: Self.steps, selection: $step)
                LumenLabAxis(labels: labels)
            }
        }

        private var labels: [LumenLabAxisLabel] {
            let time = thing.time
            func label(_ day: Double, _ text: String) -> LumenLabAxisLabel {
                LumenLabAxisLabel(
                    place: time.place(of: day), text: text, value: LumenLabDays.time(time.minutes(on: day)))
            }
            let today = label(Double(time.days), "Today")
            var labels = [today]
            let marks = [(1.0, "1 day"), (365, "1 year"), (30, "1 month")].filter { $0.0 <= time.end }
            for item in marks.map({ label($0.0, $0.1) })
            where labels.allSatisfy({ abs($0.place - item.place) > 0.2 }) {
                labels.append(item)
            }
            return labels.sorted { $0.place < $1.place }
        }

        private func fact(_ name: String, _ value: String) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(verbatim: name).foregroundStyle(Lumen.secondaryInk)
                    Spacer(minLength: 12)
                    Text(verbatim: value).monospacedDigit()
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: name).foregroundStyle(Lumen.secondaryInk)
                    Text(verbatim: value).monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(Font.allo(.body)).frame(minHeight: 44)
            .accessibilityElement(children: .combine)
        }

        private func row(_ index: Int) -> some View {
            let item = Self.things[index]
            let value = LumenLabDays.time(item.time.today)
            return Button {
                step = nil
                selected = index
            } label: {
                HStack(spacing: 12) {
                    Text(verbatim: item.name).font(Font.allo(.body, weight: selected == index ? .medium : .regular))
                    Spacer(minLength: 8)
                    LumenLabMark(
                        model: LumenLabStrandMark(
                            thickness: item.time.thickness(on: Double(item.time.days), against: Self.most)),
                        height: 30
                    ) { $0.draw(in: $1, &$2, $3) }
                    .frame(width: 72)
                    Text(verbatim: value).font(Font.allo(.body)).monospacedDigit()
                        .foregroundStyle(Lumen.secondaryInk).frame(minWidth: 64, alignment: .trailing)
                }
                .frame(minHeight: 48)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: "\(item.name), \(value) of work for each day"))
            .accessibilityAddTraits(selected == index ? .isSelected : [])
        }
    }

    struct LumenLabThingMark: Sendable {
        static let threads = 12

        let time: LumenLabThingTime
        let place: Double?

        func draw(in frame: LumenLabFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let edge = frame.weight * 2
            let width = size.width - edge * 2
            let middle = size.height / 2
            let today = time.place(of: Double(time.days))
            let least = frame.weight * 0.9
            func half(_ place: Double) -> CGFloat {
                least + (middle - edge - least) * CGFloat(time.thickness(on: time.day(at: place)))
            }
            for index in 0..<Self.threads {
                let share = CGFloat(index) / CGFloat(Self.threads - 1) * 2 - 1
                func strand(_ from: Double, _ end: Double) -> Path {
                    var path = Path()
                    path.addLines(
                        (0...48).map { step in
                            let place = from + (end - from) * Double(step) / 48
                            return CGPoint(x: edge + width * CGFloat(place), y: middle + share * half(place))
                        })
                    return path
                }
                if today > 0 {
                    frame.stroke(
                        strand(0, today), frame.ink, base: frame.plain ? 1 : 0.7, width: size.width, in: &context)
                }
                if today < 1 {
                    frame.stroke(
                        strand(today, 1), frame.ink, base: frame.plain ? 0.45 : 0.25, width: size.width, in: &context)
                }
            }
            if let place {
                let offset = edge + width * CGFloat(place)
                var rule = Path()
                rule.move(to: CGPoint(x: offset, y: 0))
                rule.addLine(to: CGPoint(x: offset, y: size.height))
                context.stroke(rule, with: .color(frame.ink.opacity(0.5)), lineWidth: 1)
            }
            frame.dot(at: CGPoint(x: edge + width * CGFloat(today), y: middle), color: frame.tint, in: &context)
        }
    }

    struct LumenLabStrandMark: Sendable {
        let thickness: Double

        func draw(in frame: LumenLabFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let count = max(Int((thickness * 8).rounded()), 1)
            let pitch: CGFloat = 3.2
            for index in 0..<count {
                let level = size.height / 2 + (CGFloat(index) - CGFloat(count - 1) / 2) * pitch
                var path = Path()
                path.move(to: CGPoint(x: 1, y: level))
                path.addLine(to: CGPoint(x: size.width - 1, y: level))
                frame.stroke(path, frame.ink, base: frame.plain ? 1 : 0.7, width: size.width, in: &context)
            }
        }
    }
#endif
