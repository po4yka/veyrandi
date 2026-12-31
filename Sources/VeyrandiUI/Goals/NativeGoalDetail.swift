#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeGoalDetail: View {
        let goalID: EntityID<SavingsGoal>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var editor: GoalEditorRoute?
        @State private var assignment: GoalAssignmentRoute?
        @State private var before: ExactDecimal?
        @State private var pending = false
        @State private var release: NativeGoalReleaseRoute?
        @Figures private var figures
        private var source: NativeGoalSource? {
            guard let goal = ledger.book?.planning.goals.first(where: { $0.id == goalID }),
                let target = ledger.book?.planning.targets.first(where: { $0.id == goal.target.id })
            else { return nil }
            return NativeGoalSource.ifValid(goal: goal, target: target)
        }

        var body: some View {
            ScrollViewReader { proxy in
                LumenList {
                    if let source {
                        let times = lifeTimes(source)
                        let open = source.goal.metadata.state.isActive && source.target.metadata.state.isActive
                        lead(source)
                        if open {
                            Section {
                                Button {
                                    self.open(source)
                                } label: {
                                    Label {
                                        Text.shell("Set aside")
                                    } icon: {
                                        Image(systemName: "plus.circle.fill")
                                    }
                                }
                                .accessibilityIdentifier("native.goal.assign").nativeWriteControl()
                            }
                        }
                        progress(times)
                        if open {
                            NativeGoalContributionSection(source: source, release: $release) { amount, month in
                                self.open(source, amount: amount, month: month)
                            }
                        }
                        terms(source, times: times)
                        if source.goal.metadata.state.isActive {
                            NativeOwnerImageSection(owner: .goal(source.goal.id), image: source.goal.image)
                        }
                    } else {
                        Text.shell("Unavailable").foregroundStyle(Color.primary)
                    }
                }
                .onChange(of: assignment == nil) { _, closed in
                    if closed { funded(proxy) }
                }
            }
            .accessibilityIdentifier("native.goal.detail")
            .navigationTitle(
                Text(
                    verbatim: NativePlanningOwnerLabel.text(
                        source?.target.name ?? "", kind: .goal, hidden: hidden, locale: locale))
            )
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let source, let input = NativeGoalInput.editingIfAvailable(source) {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            editor = .init(input: input)
                        } label: {
                            Text.shell("Edit")
                        }
                        .accessibilityIdentifier("native.goal.edit").nativeWriteControl()
                    }
                }
            }
            .sheet(item: $release) { route in NativeGoalReleaseForm(route: route) }
            .sheet(item: $editor) { route in
                NativeGoalForm(input: route.input, locale: locale, draft: nil, now: ledger.now())
            }
            .sheet(item: $assignment) { route in
                NativeGoalAssignmentForm(input: route.input, locale: locale, draft: nil, amount: route.amount)
            }
        }

        private func open(_ source: NativeGoalSource, amount: Money? = nil, month: FinancialDateRange? = nil) {
            guard let day = ledger.financialDay(referenceDate) else { return }
            var input = NativeGoalAssignmentInput(
                goal: source, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
            input.source = source.goal.account.map { .accountUnit($0) } ?? .pool
            input.period = month
            before = percent
            assignment = .init(input: input, amount: amount.map { NativeGoalForm.text($0, locale: locale) })
        }

        private func terms(_ source: NativeGoalSource, times: [String: FigureText]) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: source.target.definition.target?.currency.code ?? "").foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Currency")
                }
                money("Target amount", source.target.definition.target, identifier: "native.goal.target", times: times)
                if let date = deadlineDate(source) {
                    LabeledContent {
                        Text(verbatim: date.formatted(.dateTime.shown(in: locale).year().month().day()))
                            .foregroundStyle(
                                Color.primary)
                    } label: {
                        Text.shell("Goal deadline")
                    }
                }
                if let account = source.goal.account, let book = ledger.book,
                    let name = NativeAccountUnitLabel.textIfInBook(
                        for: account, in: book, hidden: hidden, locale: locale)
                {
                    LabeledContent {
                        Text(verbatim: name).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Savings account")
                    }
                    .accessibilityIdentifier("native.goal.account")
                }
                if let amount = Self.monthly(source) {
                    money("Set aside each month", amount, identifier: "native.goal.monthly", times: times)
                }
                if let reserve = source.target.definition.minimumReserve {
                    money("Keep at least", reserve, identifier: "native.goal.reserve", times: times)
                }
            }
        }

        @ViewBuilder private func progress(_ times: [String: FigureText]) -> some View {
            if let value = completeProgress?.value {
                Section {
                    quantity("Money set aside", value.funded, identifier: "native.goal.funded", times: times)
                    quantity("Still needed", value.needed, identifier: "native.goal.needed", times: times)
                    if value.overfunded?.value.isPositive == true {
                        quantity(
                            "Set aside above target", value.overfunded, identifier: "native.goal.overfunded",
                            times: times)
                    }
                    let pool = evaluation?.funding.unassigned
                    money(
                        "Not set aside", pool, identifier: "native.goal.unassigned",
                        rounded: evaluation?.poolIsEstimated == true,
                        time: pool.flatMap {
                            figures.text($0, on: cutoff, as: .level, estimated: evaluation?.poolIsEstimated == true)
                        })
                }
            } else {
                Text.shell("Goal source inputs are incomplete.").foregroundStyle(Color.primary)
            }
        }

        private var cutoff: FinancialDate? { ledger.financialDay(referenceDate) }

        private var evaluation: NativeGoalEvaluation? {
            guard let read = ledger.financialRead, let cutoff else { return nil }
            return NativeGoalAnalysis.evaluateIfAvailable(
                goalID: goalID, read: read, cutoff: cutoff, rates: currency?.value?.activeRates ?? [])
        }

        private var completeProgress: GoalProgress.Result? {
            guard let result = evaluation?.progress, result.coverage == .complete else { return nil }
            return result
        }

        private func deadlineDate(_ source: NativeGoalSource) -> Date? {
            guard case .amountByDate(let day) = source.target.definition.policy else { return nil }
            return NativeFinancialDay.display(day)
        }

        private func projection(_ value: ExactQuantity) -> QuantizedMoney? {
            NativeMoneyDisplay.displayAmountIfAvailable(value)
        }

        private func quantity(
            _ title: LocalizedStringKey, _ value: ExactQuantity?, identifier: String, times: [String: FigureText]
        ) -> some View {
            let projected = value.flatMap(projection)
            return money(
                title, projected?.money, identifier: identifier,
                rounded: projected?.quantization.wasRounded == true || evaluation?.isEstimated == true,
                times: times)
        }
    }

    extension NativeGoalDetail {
        private func money(
            _ title: LocalizedStringKey, _ value: Money?, identifier: String, rounded: Bool = false,
            times: [String: FigureText]
        ) -> some View {
            money(title, value, identifier: identifier, rounded: rounded, time: times[identifier])
        }

        private func money(
            _ title: LocalizedStringKey, _ value: Money?, identifier: String, rounded: Bool, time: FigureText?
        ) -> some View {
            Group {
                if textSize.isAccessibilitySize {
                    stackedMoney(title, value, rounded: rounded, time: time)
                } else {
                    ViewThatFits(in: .horizontal) {
                        LabeledContent {
                            moneyValue(value, rounded: rounded, time: time).fixedSize(horizontal: true, vertical: true)
                        } label: {
                            Text.shell(title)
                        }
                        stackedMoney(title, value, rounded: rounded, time: time)
                    }
                }
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }

        private func stackedMoney(_ title: LocalizedStringKey, _ value: Money?, rounded: Bool, time: FigureText?)
            -> some View
        {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell(title)
                moneyValue(value, rounded: rounded, time: time).fittedFigure()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        @ViewBuilder private func moneyValue(_ value: Money?, rounded: Bool, time: FigureText?) -> some View {
            if hidden {
                Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
            } else if let time {
                Text(verbatim: time.shown).monospacedDigit()
                    .foregroundStyle(Color.primary)
                    .accessibilityLabel(Text(verbatim: time.spoken))
            } else if let value {
                Text(verbatim: (rounded ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(value)).monospacedDigit()
                    .foregroundStyle(Color.primary)
                    .accessibilityLabel(
                        Text(verbatim: OverviewPresentation.spoken(value, estimated: rounded, locale: locale)))
            } else {
                Text.shell("Unavailable").foregroundStyle(Color.primary)
            }
        }
    }

    extension NativeGoalDetail {
        static let leadRow = "native.goal.lead"

        typealias FigureText = (shown: String, spoken: String)

        fileprivate static func monthly(_ source: NativeGoalSource) -> Money? {
            guard case .recurringContribution(let amount, 1) = source.target.definition.policy else { return nil }
            return amount
        }

        fileprivate func lifeTimes(_ source: NativeGoalSource) -> [String: FigureText] {
            guard let cutoff else { return [:] }
            let progress = completeProgress?.value
            let rounded = { (value: ExactQuantity?) in
                value.flatMap(projection)?.quantization.wasRounded == true || evaluation?.isEstimated == true
            }
            let amounts: [(String, Money?, Bool)] = [
                ("native.goal.target", source.target.definition.target, false),
                ("native.goal.monthly", Self.monthly(source), false),
                ("native.goal.reserve", source.target.definition.minimumReserve, false),
                ("native.goal.funded", progress.flatMap { projection($0.funded)?.money }, rounded(progress?.funded)),
                (
                    "native.goal.needed", progress.flatMap { $0.needed.flatMap(projection)?.money },
                    rounded(progress.flatMap(\.needed))
                ),
                (
                    "native.goal.overfunded", progress.flatMap { $0.overfunded.flatMap(projection)?.money },
                    rounded(progress.flatMap(\.overfunded))
                ),
            ]
            let present = amounts.compactMap { id, money, rounded in money.map { (id, $0, rounded) } }
            guard
                let texts = figures.texts(
                    present.map { FigureEntry($0.1, on: cutoff, as: .level, estimated: $0.2) })
            else { return [:] }
            return Dictionary(uniqueKeysWithValues: zip(present.map(\.0), texts))
        }

        fileprivate var percent: ExactDecimal? {
            evaluation?.compactPercentIfAvailable()
        }

        fileprivate func funded(_ proxy: ScrollViewProxy) {
            guard !hidden, let before, NativeChartValue.fraction(percent: before) < 1, let percent,
                NativeChartValue.fraction(percent: percent) >= 1
            else {
                before = nil
                return
            }
            pending = true
            withAnimation(reduceMotion ? nil : Motion.settle()) { proxy.scrollTo(Self.leadRow, anchor: .top) }
        }

        @ViewBuilder fileprivate func lead(_ source: NativeGoalSource) -> some View {
            if let percent {
                Section {
                    NativeGoalLead(
                        name: NativePlanningOwnerLabel.text(
                            source.target.name, kind: .goal, hidden: hidden, locale: locale),
                        percent: percent, frozen: assignment != nil || before != nil || pending, start: before,
                        pending: pending
                    ) {
                        pending = false
                        before = nil
                    }
                    .lumenRowID(Self.leadRow).lumenOpenRows()
                    .listRowInsets(.init(top: 8, leading: 0, bottom: 8, trailing: 0))
                }
            }
        }
    }
#endif
