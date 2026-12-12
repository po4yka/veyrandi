#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeScheduleLine: View {
        let points: [NativeSchedulePoint]?
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if let points {
                    if points.isEmpty {
                        Text.shell("No planned charges").foregroundStyle(Lumen.secondaryInk)
                    } else {
                        Text.shell("Scheduled dates").foregroundStyle(Lumen.secondaryInk)
                        ViewThatFits(in: .horizontal) {
                            line(points)
                            rows(points)
                        }
                        .animation(reduceMotion ? nil : Motion.settle(), value: points.map(\.day))
                    }
                } else {
                    Text.shell("Schedule incomplete").foregroundStyle(Lumen.secondaryInk)
                }
            }
            .font(.footnote)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.schedule.preview")
        }

        private func line(_ points: [NativeSchedulePoint]) -> some View {
            HStack(alignment: .top, spacing: 0) {
                ForEach(points) { point in
                    VStack(spacing: 8) {
                        day(point, compact: true).fixedSize()
                        HStack(spacing: 0) {
                            Rectangle().frame(height: 1).opacity(point == points.first ? 0 : 1)
                            Circle().frame(width: 8, height: 8)
                            Rectangle().frame(height: 1).opacity(point == points.last ? 0 : 1)
                        }
                        .foregroundStyle(Lumen.tint(palette)).accessibilityHidden(true)
                        amount(point).fixedSize().padding(.horizontal, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                    .transition(.opacity)
                }
            }
        }

        private func rows(_ points: [NativeSchedulePoint]) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(points) { point in
                    LabeledContent {
                        amount(point)
                    } label: {
                        day(point, compact: false)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
                }
            }
        }

        private func day(_ point: NativeSchedulePoint, compact: Bool) -> some View {
            let full = NativeRepeatingPaymentText(locale: locale, hidden: false).date(point.day)
            let short = NativeFinancialDay.display(point.day)?.formatted(
                .dateTime.locale(locale).day().month(.twoDigits).year(.twoDigits))
            return Text(verbatim: compact ? short ?? full : full).accessibilityLabel(Text(verbatim: full))
        }

        @ViewBuilder private func amount(_ point: NativeSchedulePoint) -> some View {
            if let value = point.amount {
                let text = NativeSubscriptionCostText(locale: locale)
                Text(verbatim: text.amount(value, estimated: point.estimated))
                    .fontWeight(.medium).monospacedDigit()
                    .accessibilityLabel(Text(verbatim: text.spoken(value, estimated: point.estimated)))
            } else {
                Text.shell("Charge amount is unknown").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
    extension NativeScheduleLine {
        init(
            payment: () throws -> NativeRepeatingPaymentInput, editing: Bool, ledger: NativeLedgerSession, date: Date?
        ) {
            guard let today = ledger.financialDay(date), let book = ledger.book else {
                self.init(points: nil)
                return
            }
            do {
                let points = try NativeOccurrenceCommands.previewSchedule(
                    payment(), editing: editing, in: book, today: today, at: ledger.instant(date))
                self.init(points: points)
            } catch {
                self.init(points: nil)
            }
        }
    }
#endif
