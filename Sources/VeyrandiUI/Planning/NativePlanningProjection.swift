#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanningProjection: View {
        let draft: NativeDraftProjection
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var output: (key: Key, result: NativeDraftProjection.Result?)?

        private struct Key: Hashable {
            let draft: NativeDraftProjection
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
        }

        var body: some View {
            let key = Key(
                draft: draft, basis: ledger.financialRead?.basis, today: ledger.financialDay(referenceDate),
                rates: currency?.value?.activeRates ?? [])
            VStack(alignment: .leading, spacing: 8) {
                if let output, output.key == key {
                    switch output.result {
                    case .reserve(let pace): reserve(pace)
                    case .progress(let percent, let estimated): progress(percent, estimated: estimated)
                    case nil: placeholder(Text.shell("Unavailable"))
                    }
                } else {
                    placeholder(Text(verbatim: "—"))
                }
            }
            .animation(reduceMotion ? nil : Motion.fade, value: output?.key)
            .task(id: key) {
                try? await Task.sleep(for: Motion.medium)
                guard !Task.isCancelled else { return }
                guard let read = ledger.financialRead, read.basis == key.basis, let today = key.today else {
                    output = (key, nil)
                    return
                }
                let device = ledger.deviceID
                let now = ledger.now()
                let result: NativeDraftProjection.Result? = await offMainActor {
                    do {
                        return try key.draft.evaluate(
                            read: read, today: today, rates: key.rates, deviceID: device, at: now)
                    } catch { return nil }
                }
                guard !Task.isCancelled else { return }
                output = (key, result)
            }
        }

        private func placeholder(_ value: Text) -> some View {
            LabeledContent {
                value.foregroundStyle(Lumen.secondaryInk)
            } label: {
                switch draft {
                case .budget: Text.shell("Budget preview")
                case .goal: Text.shell("Funded")
                case .assignment: Text.shell("After assignment")
                }
            }
        }

        private func reserve(_ pace: NativeBudgetPace) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                LabeledContent {
                    if let over = pace.overBy {
                        Text(verbatim: NativeBudgetPaceText.over(over, locale: locale))
                    } else if let left = pace.remaining {
                        Text(verbatim: NativeBudgetPaceText.left(left, locale: locale))
                    }
                } label: {
                    Text.shell("Budget preview")
                }
                .monospacedDigit()
                let reserve = LumenReserve(pace: pace)
                if reserve.hasData {
                    LumenReserveMark(reserve: reserve, mood: LumenHeroMood(pace: pace))
                        .environment(\.lumenReserveStill, true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: NativeBudgetPaceText.summary(pace, locale: locale)))
            .accessibilityIdentifier("native.budget.preview")
        }

        private func progress(_ percent: ExactDecimal, estimated: Bool) -> some View {
            let value = OverviewPresentation.percentage(percent, locale: locale, compact: true)
            return VStack(alignment: .leading, spacing: 8) {
                LabeledContent {
                    Text(verbatim: (estimated ? "≈\u{00A0}" : "") + value).monospacedDigit()
                } label: {
                    if case .assignment = draft {
                        Text.shell("After assignment")
                    } else {
                        Text.shell("Funded")
                    }
                }
                LumenTileGoal(fraction: min(1, NativeChartValue.fraction(percent: percent)))
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.goal.preview")
        }
    }
#endif
