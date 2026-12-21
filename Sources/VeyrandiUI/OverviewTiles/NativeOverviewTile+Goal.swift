#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct GoalActionSurface: ViewModifier {
        let asRow: Bool
        @ViewBuilder func body(content: Content) -> some View {
            if asRow { content } else { content.lumenCard(padding: 16) }
        }
    }
    extension NativeOverviewTile {
        var firstGoalAction: some View {
            Group {
                if writable {
                    Button(action: addGoal) {
                        Label {
                            Text.shell("New goal")
                        } icon: {
                            Image(systemName: "plus.circle")
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                    }
                    .nativeWriteControl()
                    .accessibilityIdentifier("native.overview.tile.goals")
                } else {
                    Text.shell("No savings goals").frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .lumenCard(padding: 16)
        }

        var goal: NativeOverviewGoal? {
            snapshot.firstGoal
        }

        var completeGoal: GoalProgress.Result? {
            guard let result = goal?.progress, result.coverage == .complete else { return nil }
            return result
        }

        var goalTarget: Money? {
            guard let goal, let owner = ledger.book?.planning.goals.first(where: { $0.id == goal.goalID }) else {
                return nil
            }
            return ledger.book?.planning.targets.first { $0.id == owner.target.id }?.definition.target
        }

        @ViewBuilder var goalCaption: some View {
            if goalReached {
                Label {
                    Text.shell("Reached")
                } icon: {
                    Image(systemName: "checkmark").foregroundStyle(Lumen.income)
                }
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell("To go").font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                    OverviewAmount(
                        money: OverviewPresentation.money(completeGoal?.value?.needed),
                        estimated: goal?.isEstimated == true, time: goalTimes?[2]
                    )
                    .accessibilityIdentifier("native.overview.tile.goals.toGo")
                }
            }
        }

        var goalTimes: [(shown: String, spoken: String)]? {
            guard kind == .goals, let funded = amount, let target = goalTarget,
                let needed = OverviewPresentation.money(completeGoal?.value?.needed)
            else { return nil }
            return Self.goalTimes(
                [funded, target, needed], estimated: goal?.isEstimated == true, on: snapshot.query.today,
                figures: figures)
        }

        static func goalTimes(
            _ amounts: [Money], estimated: Bool, on today: FinancialDate, figures: FigureRenderer
        ) -> [(shown: String, spoken: String)]? {
            figures.texts(amounts.map { FigureEntry($0, on: today, as: .level, estimated: estimated) })
        }

        var goalReached: Bool {
            guard let needed = completeGoal?.value?.needed else { return false }
            return needed.value == .zero
        }

        func targetReadout(_ money: Money, time: (shown: String, spoken: String)?) -> some View {
            let value = hidden ? "••••" : time?.shown ?? Localizer(locale: locale).money(money)
            let sentence = Text.shell("of \(value)")
            let spoken =
                hidden
                ? Localizer(locale: locale)("Amounts are hidden")
                : Localizer(locale: locale)(
                    "of \(time?.spoken ?? OverviewPresentation.spoken(money, estimated: false, locale: locale))")
            return sentence.fixedSize(horizontal: false, vertical: true)
                .font(Font.allo(.body)).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityLabel(Text(verbatim: spoken))
        }
    }
#endif
