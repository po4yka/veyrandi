#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeChargeCourseView: View {
        let course: NativeChargeCourse
        let income: Bool
        let held: Bool
        @State private var shown: NativeChargeCourse?
        @State private var selection: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Figures private var figures

        private var text: NativeRepeatingPaymentText {
            .init(locale: locale, hidden: hidden, figures: figures, today: course.today)
        }

        var body: some View {
            let shown = shown ?? course
            VStack(alignment: .leading, spacing: 8) {
                NativeChargePinsChart(pins: .init(shown, hidden: hidden), selection: $selection)
                caption(shown)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Payments"))
            .accessibilityValue(Text(verbatim: spoken(shown)))
            .accessibilityAdjustableAction { step($0 == .increment ? 1 : -1, in: shown) }
            .onChange(of: course, initial: true) { if !held { show() } }
            .onChange(of: held) { if !held { show() } }
        }

        private func show() {
            guard shown != course else { return }
            selection = nil
            withAnimation(
                shown == nil || reduceMotion ? nil : Motion.settle(Motion.long).delay(Motion.seconds(Motion.short))
            ) { shown = course }
        }

        private func step(_ change: Int, in course: NativeChargeCourse) {
            let next = selection.map { $0 + change } ?? (course.planned.isEmpty ? -1 : 0)
            if (-course.past.count..<course.planned.count).contains(next) { selection = next }
        }

        private func charge(_ course: NativeChargeCourse) -> NativeChargeCourse.Charge? {
            let charges = course.past + course.planned
            return selection.map { $0 + course.past.count }.flatMap { charges.indices.contains($0) ? charges[$0] : nil }
        }

        private func spoken(_ course: NativeChargeCourse) -> String {
            guard let charge = charge(course) else {
                return month(course.period.start) + " – " + month(course.period.end)
            }
            let amount = charge.amount.map { text.spoken($0, estimated: charge.isEstimate, income: income) }
            return [
                NativePlanText.day(charge.date, locale: locale), word(charge),
                amount ?? Localizer(locale: locale)("Price not set"),
            ].joined(separator: ", ")
        }

        private func word(_ charge: NativeChargeCourse.Charge) -> String {
            if let status = charge.status { return text.status(status, income: income, estimated: charge.isEstimate) }
            let localizer = Localizer(locale: locale)
            return switch charge.kind {
            case .past: localizer("Paid")
            case .open: localizer("Not recorded")
            case .skipped: localizer("Skipped")
            case .planned: localizer("Planned")
            }
        }

        @ViewBuilder private func caption(_ course: NativeChargeCourse) -> some View {
            let ends = (month(course.period.start), month(course.period.end))
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            layout {
                if let charge = charge(course) {
                    Text(verbatim: NativePlanText.day(charge.date, locale: locale) + " · " + word(charge))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let amount = charge.amount {
                        Text(
                            verbatim: text.money(amount, on: course.today, estimated: charge.isEstimate, income: income)
                        )
                        .monospacedDigit()
                    } else {
                        Text.shell("Price not set")
                    }
                } else {
                    Text(verbatim: ends.0).frame(maxWidth: .infinity, alignment: .leading)
                    if ends.0 != ends.1 { Text(verbatim: ends.1) }
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private func month(_ date: FinancialDate) -> String {
            NativeFinancialDay.display(date)?.formatted(.dateTime.month(.abbreviated).year().shown(in: locale)) ?? ""
        }
    }

    private struct NativeChargePinsChart: View {
        let pins: NativeChargePins
        @Binding var selection: Int?
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        private let bead = NativeChartStyle.selectedDotDiameter / 2

        var body: some View {
            let ink = OverviewColors(palette: palette).ink
            GeometryReader { geometry in
                let slot = geometry.size.width / CGFloat(max(pins.pins.count, 4))
                let width = min(22, slot * 0.5)
                let span = geometry.size.width - width
                let plot = geometry.size.height - bead * 2 - 6
                ZStack(alignment: .topLeading) {
                    Capsule().fill(ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                        .frame(height: 4).offset(y: plot + 4 + bead)
                    if let last = pins.last {
                        Capsule().fill(ink).frame(width: max(4, span * (pins.today - last)), height: 4)
                            .offset(x: width / 2 + span * last, y: plot + 4 + bead)
                    }
                    ForEach(pins.pins.filter { $0.height > 0 }) { pin in
                        shape(pin, ink: ink).frame(width: width, height: max(8, plot * pin.height))
                            .opacity(
                                selection ?? pin.id == pin.id
                                    ? 1 : contrast == .increased ? 0.5 : NativeChartStyle.dimOpacity
                            )
                            .offset(x: span * pin.place, y: plot - max(8, plot * pin.height))
                            .transition(.opacity)
                    }
                    Circle().fill(Lumen.tint(palette)).overlay {
                        Circle().strokeBorder(Lumen.card, lineWidth: NativeChartStyle.segmentGap)
                    }
                    .frame(width: bead * 2, height: bead * 2)
                    .offset(x: width / 2 + span * pins.today - bead, y: plot + 6)
                }
                .contentShape(.rect)
                .gesture(SpatialTapGesture().onEnded { choose(at: $0.location.x, span: span, width: width) })
            }
            .frame(height: 112)
            .environment(\.layoutDirection, .leftToRight)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .animation(reduceMotion ? nil : Motion.settle(Motion.short), value: selection)
            .nativeScrubHaptic(selection)
        }

        @ViewBuilder private func shape(_ pin: NativeChargePins.Pin, ink: Color) -> some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.barRadius, style: .continuous)
            switch pin.kind {
            case _ where !pin.isKnown:
                shape.strokeBorder(
                    ink, style: .init(lineWidth: NativeChartStyle.earlierLineWidth, dash: NativeChartStyle.dash))
            case .past: shape.fill(ink)
            case .skipped: shape.fill(ink.opacity(0.5))
            case .open: shape.strokeBorder(ink, lineWidth: NativeChartStyle.earlierLineWidth)
            case .planned:
                NativePlannedStripes(color: ink.opacity(0.6)).clipShape(shape)
                    .overlay {
                        shape.strokeBorder(
                            ink.opacity(NativeChartStyle.outlineOpacity), lineWidth: NativeChartStyle.ruleWidth)
                    }
            }
        }

        private func choose(at offset: CGFloat, span: CGFloat, width: CGFloat) {
            guard span > 0 else { return }
            let place = Double((offset - width / 2) / span)
            let nearest = pins.pins.min { abs($0.place - place) < abs($1.place - place) }?.id
            selection = nearest == selection ? nil : nearest
        }
    }
#endif
