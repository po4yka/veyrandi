#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRepeatingPaymentLead: View {
        let row: NativeRepeatingPaymentRow
        let text: NativeRepeatingPaymentText
        let today: FinancialDate?
        let held: Bool
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        var body: some View {
            let course = NativeChargeCourse.courses(in: ledger.book, on: today)[row.id]
            let amount = row.next?.amount ?? row.current.amount
            let isEstimate = row.next?.isEstimate ?? row.current.isEstimate
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    if !textSize.isAccessibilitySize {
                        NativeCycleMark(identity: row.identity(in: ledger.book), course: course, stopped: row.isStopped)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: text.name(row.name)).font(Font.allo(.body, weight: .medium))
                        if !row.isOnce {
                            Text(verbatim: text.schedule(row.current.recurrence.terms.settings.schedule))
                                .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                }
                LumenMoneyText(
                    money: amount, size: .hero, signed: row.isIncome, estimated: isEstimate,
                    time: figures.text(
                        amount, on: today, as: row.isIncome ? .income : .cost, estimated: isEstimate))
                if !row.isOnce {
                    Text(verbatim: text.state(row.state)).font(Font.allo(.subheadline))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityIdentifier("native.repeating.state")
                }
                if let course, !row.isOnce, !(course.past + course.planned).isEmpty {
                    NativeChargeCourseView(course: course, income: row.isIncome, held: held)
                }
            }
            .padding(.vertical, 4)
        }
    }
#endif
