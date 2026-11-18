#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Commitments (F-265). A stricter change applies at once; a raise, a shorter wait, a pause, or a delete waits 48
    /// hours and can be cancelled. A cap shows its actual crossing, or the crossing that its planned payments forecast.
    /// A commitment never blocks an entry.
    struct NativeCommitmentsSection: View {
        let session: NativePurchaseSession
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency

        var body: some View {
            Section {
                Button {
                    present(.commitment(nil))
                } label: {
                    Text.shell("Add commitment")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.purchases.commitment.add").nativeWriteControl()
                ForEach(visible) { commitment in row(commitment) }
            } header: {
                Text.shell("Commitments")
            } footer: {
                Text.shell(
                    "Stricter changes apply at once. A raise, a shorter wait, a pause, or a delete waits 48 hours."
                )
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var visible: [NativeSpendingCommitment] {
            session.book.commitments.filter { !$0.isDeleted(at: Date()) }
        }

        /// The rule, then its own row with the records when a cap is over, so each row has one action.
        @ViewBuilder private func row(_ commitment: NativeSpendingCommitment) -> some View {
            rule(commitment)
            overRecords(commitment)
        }

        private func rule(_ commitment: NativeSpendingCommitment) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Button {
                    present(.commitment(commitment))
                } label: {
                    describe(commitment.effectiveRule(at: Date()) ?? commitment.rule)
                }
                if commitment.effectiveRule(at: Date()) == nil { Text.shell("Paused").font(.footnote) }
                capStatus(commitment)
                if let pending = commitment.pending, pending.effectiveAt > Date() {
                    HStack {
                        Text.shell("Change on \(text.instant(pending.effectiveAt))").font(.footnote)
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

        func describe(_ rule: NativeCommitmentRule) -> Text {
            switch rule {
            case .waitAtOrAbove(let amount, let days):
                return Text.shell("Wait \(days) days at or above \(shown(amount))")
            case .cap(let category, let period, let limit):
                let name = NativePurchaseCatalog.categoryName(category, in: ledger.book) ?? ""
                return period == .weekly
                    ? Text.shell("\(name): at most \(shown(limit)) a week")
                    : Text.shell("\(name): at most \(shown(limit)) a month")
            }
        }

        private func shown(_ amount: Money) -> String {
            hidden ? NativeBudgetWarningText.hiddenAmount : text.money(amount)
        }

        private func capProgress(_ commitment: NativeSpendingCommitment) -> NativeCapStatus? {
            guard case .cap(let category, let period, let limit)? = commitment.effectiveRule(at: Date()),
                let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate), !hidden
            else { return nil }
            return try? NativeCommitments.status(
                category, period: period, limit: limit, read: read, rates: currency?.value?.activeRates,
                today: today)
        }

        /// "Over by … (actual)" opens the records of the category in the cap period.
        @ViewBuilder private func overRecords(_ commitment: NativeSpendingCommitment) -> some View {
            if let status = capProgress(commitment), let over = status.over,
                case .cap(let category, _, let limit)? = commitment.effectiveRule(at: Date()), let book = ledger.book
            {
                let input = NativePurchaseCheckInput(price: limit, category: category)
                NavigationLink {
                    NativeOverviewSourceRecords(
                        eventIDs: Set(NativePurchaseChecks.records(input, ledger: book, in: status.period)),
                        title: "Source records")
                } label: {
                    Text.shell("Over by \(text.money(over)) (actual)").font(.footnote)
                }
                .accessibilityIdentifier("native.purchases.commitment.records")
            }
        }

        @ViewBuilder private func capStatus(_ commitment: NativeSpendingCommitment) -> some View {
            if let status = capProgress(commitment) {
                if status.over != nil {
                    EmptyView()
                } else if let left = status.left {
                    Text.shell("\(text.money(left)) left").font(.footnote)
                    // The planned payments of the rest of the period: a crossing that has not happened yet.
                    if let over = status.forecastOver {
                        Text.shell("Forecast over by \(text.money(over))").font(.footnote)
                    } else if case .missingRate(let rate)? = status.forecast {
                        NativeCheckGapText.forecast(rate, text).font(.footnote)
                    }
                } else if case .missingRate(let rate) = status.spent {
                    NativeCheckGapText.spent(rate, text).font(.footnote)
                } else if case .currencySettingsUnavailable = status.spent {
                    NativeCheckGapText.text(.currencySettingsUnavailable, text).font(.footnote)
                }
            }
        }
    }

#endif
