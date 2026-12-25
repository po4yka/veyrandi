#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCommitmentMark: View {
        let commitment: NativeSpendingCommitment
        let cap: NativeCapStatus?
        let waiting: [NativePurchaseWait]
        let now: Date
        @CommitmentReadings private var readings

        var body: some View {
            switch commitment.rule {
            case .cap:
                NativeCommitmentGauge(shares: cap.map { .init($0, next: raised) } ?? (absent ? .empty : .unknown))
            case .waitAtOrAbove(_, let days):
                NativeCommitmentWaitTrack(
                    days: days, next: shortened, waiting: waiting.map { $0.place(onDays: days, at: now) }.sorted(by: >))
            }
        }

        private var absent: Bool { readings.hidden || commitment.effectiveRule(at: now) == nil }

        private var raised: Money? {
            guard case .cap(let category, let period, let limit) = commitment.rule,
                case .cap(category, period, let next)? = coming, next.currency == limit.currency
            else { return nil }
            return next
        }

        private var shortened: Int? {
            guard case .waitAtOrAbove(_, let days) = commitment.rule,
                case .waitAtOrAbove(_, let next)? = coming, next < days
            else { return nil }
            return next
        }

        private var coming: NativeCommitmentRule? {
            guard let pending = commitment.pending, !pending.paused else { return nil }
            return pending.rule
        }
    }

    struct NativeCommitmentStatus: View {
        let cap: NativeCapStatus?
        let waiting: [NativePurchaseWait]
        let now: Date
        var showsOver = false
        @Environment(\.amountsHidden) private var hidden
        @CommitmentReadings private var readings

        var body: some View {
            if let cap { status(cap) }
            if let next = waiting.first {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: NativeNameMask.name(next.name, hidden: hidden))
                    Spacer()
                    Text.shell("\(next.daysLeft(at: now)) days left").monospacedDigit()
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                .accessibilityElement(children: .combine)
            }
        }

        @ViewBuilder private func status(_ status: NativeCapStatus) -> some View {
            if let over = status.over {
                if showsOver { NativeCommitmentOver(over: over, status: status) }
            } else if let left = status.left {
                let time = readings.time(status)
                let shown = readings.amount(left, hours: time?.left, as: .level)
                Text.shell("\(shown.shown) left").font(Font.allo(.footnote)).monospacedDigit()
                    .accessibilityLabel(Text.shell("\(shown.spoken) left"))
                if let over = status.forecastOver {
                    let amount = readings.amount(over, hours: time?.forecastOver, as: .cost)
                    Text.shell("Forecast over by \(amount.shown)").font(Font.allo(.footnote)).monospacedDigit()
                        .accessibilityLabel(Text.shell("Forecast over by \(amount.spoken)"))
                } else if case .missingRate(let rate)? = status.forecast {
                    NativeCheckGapText.forecast(rate, readings.text).font(Font.allo(.footnote))
                }
            } else if case .missingRate(let rate) = status.spent {
                NativeCheckGapText.spent(rate, readings.text).font(Font.allo(.footnote))
            } else if case .currencySettingsUnavailable = status.spent {
                NativeCheckGapText.text(.currencySettingsUnavailable, readings.text).font(Font.allo(.footnote))
            }
        }
    }

    struct NativeCommitmentOver: View {
        let over: Money
        let status: NativeCapStatus
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @CommitmentReadings private var readings

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
            let amount = readings.amount(over, hours: readings.time(status)?.over, as: .cost)
            layout {
                Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
                Text.shell("Over by \(amount.shown)").monospacedDigit()
            }
            .font(Font.allo(.subheadline, weight: .medium))
            .foregroundStyle(OverviewColors(palette: palette).negative)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Over by \(amount.spoken)"))
        }
    }
#endif
