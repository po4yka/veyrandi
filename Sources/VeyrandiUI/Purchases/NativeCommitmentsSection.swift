#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCommitmentsSection: View {
        let session: NativePurchaseSession
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency

        var body: some View {
            Section {
                Button {
                    present(.commitment(nil))
                } label: {
                    Text.shell("Add spending rule")
                }
                .accessibilityIdentifier("native.purchases.commitment.add").nativeWriteControl()
                ForEach(visible) { commitment in row(commitment) }
            } header: {
                Text.shell("Spending rules")
            } footer: {
                Text.shell("spendingRules.explanation")
            }
        }

        @PurchaseText private var text
        @Figures private var figures

        private var visible: [NativeSpendingCommitment] {
            session.book.commitments.filter { !$0.isDeleted(at: ledger.now()) }
        }

        @ViewBuilder private func row(_ commitment: NativeSpendingCommitment) -> some View {
            rule(commitment)
            overRecords(commitment)
        }

        private func rule(_ commitment: NativeSpendingCommitment) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Button {
                    present(.commitment(commitment))
                } label: {
                    let rule = commitment.effectiveRule(at: ledger.now()) ?? commitment.rule
                    describe(rule).accessibilityLabel(describe(rule, spoken: true))
                }
                if commitment.effectiveRule(at: ledger.now()) == nil { Text.shell("Paused").font(Font.allo(.footnote)) }
                capStatus(commitment)
                if let pending = commitment.pending, pending.effectiveAt > ledger.now() {
                    HStack {
                        Text.shell("Change on \(text.instant(pending.effectiveAt))").font(Font.allo(.footnote))
                        Spacer()
                        Button {
                            Task { await session.update { $0.cancelPending(commitment.id) } }
                        } label: {
                            Text.shell("Cancel change")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }

        func describe(_ rule: NativeCommitmentRule, spoken: Bool = false) -> Text {
            switch rule {
            case .waitAtOrAbove(let amount, let days):
                return Text.shell("Wait \(days) days at or above \(shown(amount, spoken: spoken))")
            case .cap(let category, let period, let limit):
                let name =
                    hidden
                    ? Localizer(locale: text.locale)("Category")
                    : NativePurchaseCatalog.categoryName(category, in: ledger.book) ?? ""
                return period == .weekly
                    ? Text.shell("\(name): at most \(shown(limit, spoken: spoken)) a week")
                    : Text.shell("\(name): at most \(shown(limit, spoken: spoken)) a month")
            }
        }

        private func shown(_ amount: Money, spoken: Bool = false) -> String {
            guard !hidden else { return NativeBudgetWarningText.hiddenAmount }
            let value = text.amount(amount)
            return spoken ? value.spoken : value.shown
        }

        private func capProgress(_ commitment: NativeSpendingCommitment) -> NativeCapStatus? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate), !hidden
            else { return nil }
            return NativeCommitments.capStatusIfAvailable(
                commitment, at: ledger.now(), read: read, rates: currency?.value?.activeRates, today: today)
        }

        private func capAmount(_ money: Money, hours: ExactRational?, as meaning: NativeFigure.Meaning) -> (
            shown: String, spoken: String
        ) {
            if let time = figures.text(
                FigureEntry(hours: hours, money: ExactRational(money.amount), as: meaning, estimated: false))
            {
                return time
            }
            return (text.money(money), text.money(money))
        }

        private func capTime(_ status: NativeCapStatus) -> NativeCapTime? {
            guard let today = ledger.financialDay(referenceDate) else { return nil }
            return figures.measure { $0.cap(status, today: today) }
        }

        @ViewBuilder private func overRecords(_ commitment: NativeSpendingCommitment) -> some View {
            if let status = capProgress(commitment), let over = status.over,
                case .cap(let category, _, let limit)? = commitment.effectiveRule(at: ledger.now()),
                let book = ledger.book
            {
                let input = NativePurchaseCheckInput(price: limit, category: category)
                NavigationLink {
                    NativeOverviewSourceRecords(
                        eventIDs: Set(NativePurchaseChecks.records(input, ledger: book, in: status.period)),
                        title: "Source records")
                } label: {
                    let amount = capAmount(over, hours: capTime(status)?.over, as: .cost)
                    Text.shell("Over by \(amount.shown)").font(Font.allo(.subheadline, weight: .medium))
                        .foregroundStyle(Color("OverviewNegative", bundle: .presentation))
                        .accessibilityLabel(Text.shell("Over by \(amount.spoken)"))
                }
                .accessibilityIdentifier("native.purchases.commitment.records")
            }
        }

        @ViewBuilder private func capStatus(_ commitment: NativeSpendingCommitment) -> some View {
            if let status = capProgress(commitment) {
                if status.over != nil {
                    EmptyView()
                } else if let left = status.left {
                    let time = capTime(status)
                    let shown = capAmount(left, hours: time?.left, as: .level)
                    Text.shell("\(shown.shown) left").font(Font.allo(.footnote))
                        .accessibilityLabel(Text.shell("\(shown.spoken) left"))
                    if let over = status.forecastOver {
                        let amount = capAmount(over, hours: time?.forecastOver, as: .cost)
                        Text.shell("Forecast over by \(amount.shown)").font(Font.allo(.footnote))
                            .accessibilityLabel(Text.shell("Forecast over by \(amount.spoken)"))
                    } else if case .missingRate(let rate)? = status.forecast {
                        NativeCheckGapText.forecast(rate, text).font(Font.allo(.footnote))
                    }
                } else if case .missingRate(let rate) = status.spent {
                    NativeCheckGapText.spent(rate, text).font(Font.allo(.footnote))
                } else if case .currencySettingsUnavailable = status.spent {
                    NativeCheckGapText.text(.currencySettingsUnavailable, text).font(Font.allo(.footnote))
                }
            }
        }
    }

#endif
