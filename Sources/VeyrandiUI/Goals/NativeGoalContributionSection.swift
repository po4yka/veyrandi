#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeGoalContributionSection: View {
        let source: NativeGoalSource
        @Binding var release: NativeGoalReleaseRoute?
        let assign: (_ amount: Money, _ month: FinancialDateRange) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        var body: some View {
            if let book = ledger.book {
                if let today = ledger.financialDay(referenceDate),
                    let suggestion = NativeGoalContributions.suggestion(for: source, in: book, today: today)
                {
                    Section {
                        Button {
                            assign(suggestion.amount, suggestion.month)
                        } label: {
                            LabeledContent {
                                amount(suggestion.amount, on: today).monospacedDigit().foregroundStyle(
                                    Lumen.secondaryInk)
                            } label: {
                                Text.shell("Suggested this month")
                            }
                        }
                        .accessibilityIdentifier("native.goal.suggestion").nativeWriteControl()
                    } footer: {
                        Text.shell("A suggestion is not set aside until you save it.").foregroundStyle(
                            Lumen.secondaryInk)
                    }
                }
                let history = NativeGoalContributions.history(of: source, in: book)
                if !history.isEmpty {
                    Section {
                        ForEach(history) { entry in row(entry, book: book) }
                    } header: {
                        Text.shell("Set aside so far").foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
        }

        @ViewBuilder private func row(_ entry: NativeGoalContributions.Entry, book: LedgerBook) -> some View {
            if entry.remaining.isPositive, source.goal.metadata.state.isActive {
                Menu {
                    Button {
                        open(entry, reversal: false)
                    } label: {
                        Text.shell("Free up")
                    }
                    Button(role: .destructive) {
                        open(entry, reversal: true)
                    } label: {
                        Text.shell("Reverse")
                    }
                } label: {
                    HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 8) {
                        rowText(entry, book: book).foregroundStyle(Color.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "ellipsis").foregroundStyle(.tint)
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.goal.contribution.\(entry.id.rawValue.uuidString)")
                .accessibilityHint(Text.shell("Free up or reverse this money."))
            } else {
                rowText(entry, book: book)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.goal.contribution.\(entry.id.rawValue.uuidString)")
            }
        }

        private func rowText(_ entry: NativeGoalContributions.Entry, book: LedgerBook) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                headline {
                    Text(verbatim: day(entry.allocation.metadata.createdAt))
                    if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                    amount(
                        entry.allocation.assignment.money,
                        on: NativeFinancialDay.from(entry.allocation.metadata.createdAt)
                    ).monospacedDigit().layoutPriority(1)
                }
                Text(verbatim: sourceName(entry.allocation.assignment.source, book: book))
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                if entry.allocation.assignment.protected {
                    Text.shell("Protected").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                ForEach(entry.releases, id: \.id) { use in
                    Text(verbatim: releaseText(use)).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                if entry.isReversed {
                    Text.shell("Reversed").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                } else if entry.remaining != entry.allocation.assignment.money {
                    let left = time(entry.remaining, on: ledger.financialDay(referenceDate))
                    let shownLeft = left?.shown ?? shown(entry.remaining)
                    let spokenLeft = left?.spoken ?? shown(entry.remaining)
                    Text(verbatim: Localizer(locale: locale)("\(shownLeft) remains"))
                        .accessibilityLabel(Text(verbatim: Localizer(locale: locale)("\(spokenLeft) remains")))
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .multilineTextAlignment(.leading)
        }

        private var headline: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 0))
        }

        private func open(_ entry: NativeGoalContributions.Entry, reversal: Bool) {
            guard let today = ledger.financialDay(referenceDate) else { return }
            release = .init(
                input: .init(
                    goal: source, allocation: entry.id, cutoff: today,
                    timeZoneIdentifier: TimeZone.current.identifier),
                remaining: entry.remaining, protected: entry.allocation.assignment.protected, reversal: reversal)
        }

        private func time(_ money: Money, on day: FinancialDate?) -> (shown: String, spoken: String)? {
            figures.text(money, on: day, as: .level, estimated: false)
        }

        private func amount(_ money: Money, on day: FinancialDate?) -> Text {
            guard let time = time(money, on: day) else { return Text(verbatim: shown(money)) }
            return Text(verbatim: time.shown).accessibilityLabel(Text(verbatim: time.spoken))
        }

        private func shown(_ money: Money) -> String {
            hidden ? Localizer(locale: locale)("Amounts are hidden") : Localizer(locale: locale).money(money)
        }

        private func day(_ date: Date) -> String { date.formatted(.dateTime.shown(in: locale).year().month().day()) }

        private func releaseText(_ use: FundingUse) -> String {
            let amount =
                time(use.money, on: NativeFinancialDay.from(use.metadata.createdAt))?.shown ?? shown(use.money)
            guard let reason = use.reason else {
                return Localizer(locale: locale)("Freed up \(amount)")
            }
            return Localizer(locale: locale)("Reversed \(amount): \(reason)")
        }

        private func sourceName(_ source: FundingSource, book: LedgerBook) -> String {
            switch source {
            case .pool: return Localizer(locale: locale)("Not set aside")
            case .accountUnit(let unit):
                return (NativeAccountUnitLabel.textIfInBook(for: unit, in: book, hidden: hidden, locale: locale))
                    ?? Localizer(locale: locale)("Unavailable")
            }
        }
    }

    struct NativeGoalReleaseRoute: Identifiable {
        let input: NativeGoalReleaseInput
        let remaining: Money
        let protected: Bool
        let reversal: Bool
        var id: UUID { input.operationID }
    }

    struct NativeGoalReleaseForm: View {
        let route: NativeGoalReleaseRoute
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var amountText = ""
        @State private var reason = ""
        @State private var confirmed = false
        @State private var failure: LocalizedStringKey?
        @State private var busy = false
        @State private var unresolved: NativeGoalReleasePrepared?

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        NativeLifeMoneyRow(
                            title: "Still set aside", value: route.remaining,
                            identifier: "native.goal.release.remaining")
                        if route.reversal {
                            TextField(text: $reason) { Text.shell("Reason").foregroundStyle(Lumen.secondaryInk) }
                                .accessibilityIdentifier("native.goal.release.reason")
                        } else {
                            NativeLifeAmountField(
                                title: "Amount", text: $amountText, identifier: "native.goal.release.amount")
                        }
                        Toggle(isOn: $confirmed) { Text.shell("Free up protected money") }
                            .accessibilityIdentifier("native.goal.release.confirm")
                    } footer: {
                        Text.shell("The money stays in its account. It is no longer set aside for this goal.")
                    }
                    .disabled(unresolved != nil)
                    if let failure { Text.shell(failure).accessibilityIdentifier("native.goal.release.failure") }
                }
                .lumenSheetTitle(route.reversal ? "Undo setting aside" : "Free up money")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }.disabled(busy)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(busy || ledger.isSaving)
                        .accessibilityIdentifier("native.goal.release.save")
                    }
                }
            }
            .interactiveDismissDisabled(busy)
        }

        private func save() async {
            guard !busy, !ledger.isSaving else { return }
            let instant = ledger.instant(referenceDate)
            if let unresolved {
                busy = true
                defer { busy = false }
                await commit(unresolved, at: instant)
                return
            }
            guard let read = ledger.financialRead else { failure = "Unavailable"; return }
            var input = route.input
            input.reason = route.reversal ? NativeLifeFormat.optionalText(reason) : nil
            input.confirmed = confirmed
            var amount: Money?
            if !route.reversal {
                guard
                    let parsed = LocalizedMoneyInput.money(
                        amountText, currency: route.remaining.currency, locale: locale),
                    parsed.isPositive
                else { failure = "Enter a valid amount."; return }
                amount = parsed
            } else if input.reason == nil {
                failure = "Enter a reason."; return
            }
            busy = true
            defer { busy = false }
            let prepared: NativeGoalReleasePrepared
            do {
                prepared = try NativeGoalReleasePreparation.prepare(
                    input, amount: amount, read: read, deviceID: ledger.deviceID, at: instant)
            } catch {
                failure = "Check the amount, the protection, and the Keep at least amount."
                return
            }
            await commit(prepared, at: instant)
        }

        private func commit(_ prepared: NativeGoalReleasePrepared, at instant: Date) async {
            if await ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant) {
                dismiss()
            } else if ledger.failure == .unknownOutcome {
                unresolved = prepared
                failure = "The save outcome is unknown. Retry the original command or check its outcome."
            } else {
                unresolved = nil
                failure = "Could not save"
            }
        }
    }
#endif
