#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDebtReading: Equatable {
        let position: DebtPosition
        let timeline: NativeDebtPaymentTimeline?
        let course: NativeDebtCourse?

        init?(_ source: DebtPlan, read: FinancialEngineRead, cutoff: FinancialDate) {
            guard let position = NativeDebtPositionRead.value(for: source, read: read, cutoff: cutoff) else {
                return nil
            }
            self.position = position
            timeline = NativeDebtPaymentTimeline.value(source, read: read, cutoff: cutoff)
            course = NativeDebtCourse.value(source, position: position, timeline: timeline, cutoff: cutoff)
        }

        var stairs: NativeDebtStairs? { course.map(NativeDebtStairs.init) }
    }

    struct NativeDebtLead: View {
        let direction: DebtDirection
        let reading: NativeDebtReading?
        let old: NativeDebtStairs?
        let turn: Double
        let today: FinancialDate?
        @State private var selection: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                figure
                if !hidden, let course = reading?.course {
                    if let repaid = words(course.repaid, as: .cost), let borrowed = words(course.borrowed, as: .level) {
                        Text("Repaid \(repaid.shown) of \(borrowed.shown)", bundle: Bundle.veyrandiUI)
                            .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                            .contentTransition(.numericText())
                            .accessibilityLabel(
                                Text("Repaid \(repaid.spoken) of \(borrowed.spoken)", bundle: Bundle.veyrandiUI)
                            )
                            .accessibilityIdentifier("native.debt.repaid")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        NativeDebtStairsChart(
                            old: old, stairs: NativeDebtStairs(course), turn: turn, selection: $selection)
                        captions(course)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(title).accessibilityValue(Text(verbatim: spoken(course)))
                    .accessibilityAdjustableAction { step($0 == .increment ? 1 : -1, in: course) }
                    .accessibilityIdentifier("native.debt.course")
                    .onChange(of: course) { selection = nil }
                }
            }
            .fixedSize(horizontal: false, vertical: true).padding(.vertical, 4)
        }

        private var title: Text {
            Text.shell(hidden || direction == .owed ? "Left to repay" : "Owed to me")
        }

        private var figure: some View {
            let value = reading?.position.principal.quantizedMoney
            let estimated = value?.quantization.wasRounded == true
            return VStack(alignment: .leading, spacing: 4) {
                title.font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(
                    money: value?.money, size: .hero, estimated: estimated,
                    time: value.flatMap { figures.text($0.money, on: today, as: .level, estimated: estimated) })
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier("native.debt.remaining")
        }

        @ViewBuilder private func captions(_ course: NativeDebtCourse) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            layout {
                if let selection, let level = level(selection, of: course) {
                    if let day = NativeFinancialDay.display(level.date) { Text(day, style: .date) }
                    if selection >= course.recorded.count { Text.shell("Planned") }
                    if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                    if let left = words(level.left, as: .level) {
                        Text("\(left.shown) left", bundle: Bundle.veyrandiUI).monospacedDigit()
                            .accessibilityLabel(Text("\(left.spoken) left", bundle: Bundle.veyrandiUI))
                    }
                } else {
                    Text(verbatim: month(course.opened))
                    if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                    end(course)
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        @ViewBuilder private func end(_ course: NativeDebtCourse) -> some View {
            if let last = course.planned.last {
                VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing, spacing: 4) {
                    Text("Debt-free in \(month(last.date))", bundle: Bundle.veyrandiUI)
                    Text(verbatim: basis)
                }
                .multilineTextAlignment(textSize.isAccessibilitySize ? .leading : .trailing)
            } else if let day = NativeFinancialDay.display(course.today) {
                Text(day, style: .date)
            }
        }

        private var basis: String {
            let localizer = Localizer(locale: locale)
            return localizer("Planned") + " · " + localizer("Minimum payment")
        }

        private func step(_ change: Int, in course: NativeDebtCourse) {
            let past = course.recorded.count
            let next = selection.map { $0 + change } ?? (change > 0 && !course.planned.isEmpty ? past : past - 1)
            if (0..<past + course.planned.count).contains(next) { selection = next }
        }

        private func spoken(_ course: NativeDebtCourse) -> String {
            let localizer = Localizer(locale: locale)
            guard let selection, let level = level(selection, of: course) else {
                let end = course.planned.last.map { [localizer("Debt-free in \(month($0.date))"), basis] }
                return ([month(course.opened)] + (end ?? [day(course.today)])).joined(separator: ", ")
            }
            return [
                day(level.date), selection >= course.recorded.count ? localizer("Planned") : nil,
                words(level.left, as: .level).map { localizer("\($0.spoken) left") },
            ]
            .compactMap(\.self).joined(separator: ", ")
        }

        private func day(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(
                Date.FormatStyle(date: .long, time: .omitted).shown(in: locale)) ?? ""
        }

        private func level(_ index: Int, of course: NativeDebtCourse) -> NativeDebtCourse.Level? {
            let levels = course.recorded + course.planned
            return levels.indices.contains(index) ? levels[index] : nil
        }

        private func words(_ value: ExactQuantity, as meaning: NativeFigure.Meaning) -> (
            shown: String, spoken: String
        )? {
            guard let value = value.quantizedMoney else { return nil }
            let estimated = value.quantization.wasRounded
            let localizer = Localizer(locale: locale)
            return figures.text(value.money, on: today, as: meaning, estimated: estimated) ?? (
                (estimated ? "≈\u{00A0}" : "") + localizer.money(value.money),
                localizer.spokenMoney(value.money, estimated: estimated)
            )
        }

        private func month(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(.dateTime.month(.wide).year().shown(in: locale)) ?? ""
        }
    }
#endif
