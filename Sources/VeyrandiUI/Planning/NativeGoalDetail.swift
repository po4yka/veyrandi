#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeGoalDetail: View {
        let goalID: EntityID<SavingsGoal>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var editor: GoalEditorRoute?
        @State private var assignment: GoalAssignmentRoute?
        private var source: NativeGoalSource? {
            guard let goal = ledger.book?.planning.goals.first(where: { $0.id == goalID }),
                let target = ledger.book?.planning.targets.first(where: { $0.id == goal.target.id })
            else { return nil }
            return NativeRecordedRead.value("goal detail source") { try NativeGoalSource(goal: goal, target: target) }
        }

        var body: some View {
            LumenList {
                if let source {
                    terms(source)
                    progress
                    if source.goal.metadata.state.isActive {
                        NativeOwnerImageSection(owner: .goal(source.goal.id), image: source.goal.image)
                    }
                    if source.goal.metadata.state.isActive, source.target.metadata.state.isActive {
                        Section {
                            Button {
                                open(source)
                            } label: {
                                Text.shell("Assign cash")
                            }
                            .accessibilityIdentifier("native.goal.assign").nativeWriteControl()
                        }
                        NativeGoalContributionSection(source: source) { amount, month in
                            open(source, amount: amount, month: month)
                        }
                    }
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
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
                if let source, let input = editInput(source) {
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
            .sheet(item: $editor) { route in NativeGoalForm(input: route.input, locale: locale, draft: nil) }
            .sheet(item: $assignment) { route in
                NativeGoalAssignmentForm(input: route.input, locale: locale, draft: nil, amount: route.amount)
            }
        }

        private func editInput(_ source: NativeGoalSource) -> NativeGoalInput? {
            NativeRecordedRead.value("goal detail edit input") { try NativeGoalInput(editing: source) }
        }

        private func accountName(_ source: NativeGoalSource) -> String? {
            guard let account = source.goal.account, let book = ledger.book else { return nil }
            return NativeRecordedRead.value("goal detail account label") {
                try NativeAccountUnitLabel.text(for: account, in: book, hidden: hidden, locale: locale)
            }
        }

        private func terms(_ source: NativeGoalSource) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: source.target.definition.target?.currency.code ?? "").foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Currency")
                }
                money("Target amount", source.target.definition.target, identifier: "native.goal.target")
                if let date = deadlineDate(source) {
                    LabeledContent {
                        Text(verbatim: date.formatted(.dateTime.locale(locale).year().month().day())).foregroundStyle(
                            Color.primary)
                    } label: {
                        Text.shell("Goal deadline")
                    }
                }
                if let name = accountName(source) {
                    LabeledContent {
                        Text(verbatim: name).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Savings account")
                    }
                    .accessibilityIdentifier("native.goal.account")
                }
                if case .recurringContribution(let amount, 1) = source.target.definition.policy {
                    money("Monthly contribution", amount, identifier: "native.goal.monthly")
                }
                if let reserve = source.target.definition.minimumReserve {
                    money("Minimum reserve", reserve, identifier: "native.goal.reserve")
                }
                Text.shell("Saving a goal does not assign cash.").font(.footnote).foregroundStyle(
                    Color("ShellSecondaryLabel", bundle: .module))
            }
        }

        @ViewBuilder private var progress: some View {
            if let value = completeProgress?.value {
                Section {
                    quantity("Funded", value.funded, identifier: "native.goal.funded")
                    quantity("Still needed", value.needed, identifier: "native.goal.needed")
                    quantity("Overfunded", value.overfunded, identifier: "native.goal.overfunded")
                    money(
                        "Unassigned pool", evaluation?.funding.unassigned, identifier: "native.goal.unassigned",
                        rounded: evaluation?.poolIsEstimated == true)
                }
            } else {
                Text.shell("Goal source inputs are incomplete.").foregroundStyle(Color.primary)
            }
        }

        private var evaluation: NativeGoalEvaluation? {
            guard let read = ledger.financialRead, let cutoff = NativeFinancialDay.from(referenceDate ?? Date())
            else { return nil }
            return NativeRecordedRead.value("goal detail evaluation") {
                try NativeGoalAnalysis.evaluate(
                    goalID: goalID, read: read, cutoff: cutoff, rates: currency?.value?.activeRates ?? [])
            }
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
            guard case .money(let currency) = value.unit else { return nil }
            return NativeRecordedRead.value("goal detail projection") {
                try MoneyCalculations.quantize(value, using: DecimalQuantization(scale: currency.minorUnits))
            }
        }

        private func quantity(_ title: LocalizedStringKey, _ value: ExactQuantity?, identifier: String) -> some View {
            let projected = value.flatMap(projection)
            return money(
                title, projected?.money, identifier: identifier,
                rounded: projected?.quantization.wasRounded == true || evaluation?.isEstimated == true)
        }

        private func money(
            _ title: LocalizedStringKey, _ value: Money?, identifier: String, rounded: Bool = false
        ) -> some View {
            Group {
                if textSize.isAccessibilitySize {
                    stackedMoney(title, value, rounded: rounded)
                } else {
                    ViewThatFits(in: .horizontal) {
                        LabeledContent {
                            moneyValue(value, rounded: rounded).fixedSize(horizontal: true, vertical: true)
                        } label: {
                            Text.shell(title)
                        }
                        stackedMoney(title, value, rounded: rounded)
                    }
                }
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }

        private func stackedMoney(_ title: LocalizedStringKey, _ value: Money?, rounded: Bool) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell(title)
                ViewThatFits(in: .horizontal) {
                    moneyValue(value, rounded: rounded).fixedSize(horizontal: true, vertical: true)
                    ScrollView(.horizontal) {
                        moneyValue(value, rounded: rounded).fixedSize(horizontal: true, vertical: true)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        @ViewBuilder private func moneyValue(_ value: Money?, rounded: Bool) -> some View {
            if hidden {
                Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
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
        private func open(_ source: NativeGoalSource, amount: Money? = nil, month: FinancialDateRange? = nil) {
            guard let day = NativeFinancialDay.current(referenceDate) else { return }
            var input = NativeGoalAssignmentInput(
                goal: source, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
            input.source = source.goal.account.map { .accountUnit($0) }
            input.period = month
            assignment = .init(input: input, amount: amount.map { NativeGoalForm.text($0, locale: locale) })
        }
    }
#endif
