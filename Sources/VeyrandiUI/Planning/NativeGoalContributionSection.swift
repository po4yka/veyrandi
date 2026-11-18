#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The monthly suggestion and the contributions of a goal. Each contribution can be withdrawn in part or reversed
    /// with a reason.
    struct NativeGoalContributionSection: View {
        let source: NativeGoalSource
        /// Opens a reviewed assignment with this amount and month.
        let assign: (_ amount: Money, _ month: FinancialDateRange) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var release: NativeGoalReleaseRoute?

        var body: some View {
            if let book = ledger.book {
                if let today = NativeFinancialDay.current(referenceDate),
                    let suggestion = NativeGoalContributions.suggestion(for: source, in: book, today: today)
                {
                    Section {
                        Button {
                            assign(suggestion.amount, suggestion.month)
                        } label: {
                            LabeledContent {
                                Text(verbatim: shown(suggestion.amount)).monospacedDigit()
                            } label: {
                                Text.shell("Suggested this month")
                            }
                        }
                        .accessibilityIdentifier("native.goal.suggestion").nativeWriteControl()
                    } footer: {
                        Text.shell("A suggestion is not assigned until you review it.")
                    }
                }
                let history = NativeGoalContributions.history(of: source, in: book)
                if !history.isEmpty {
                    Section {
                        ForEach(history) { entry in row(entry, book: book) }
                    } header: {
                        Text.shell("Contributions")
                    }
                    .sheet(item: $release) { route in NativeGoalReleaseForm(route: route) }
                }
            }
        }

        private func row(_ entry: NativeGoalContributions.Entry, book: LedgerBook) -> some View {
            rowText(entry, book: book)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.goal.contribution.\(entry.id.rawValue.uuidString)")
                .contextMenu {
                    if entry.remaining.isPositive, source.goal.metadata.state.isActive {
                        Button {
                            open(entry, reversal: false)
                        } label: {
                            Text.shell("Withdraw")
                        }
                        Button(role: .destructive) {
                            open(entry, reversal: true)
                        } label: {
                            Text.shell("Reverse")
                        }
                    }
                }
                .swipeActions {
                    if entry.remaining.isPositive, source.goal.metadata.state.isActive {
                        Button {
                            open(entry, reversal: true)
                        } label: {
                            Text.shell("Reverse")
                        }
                        .tint(Color("OverviewNegative", bundle: .module))
                        Button {
                            open(entry, reversal: false)
                        } label: {
                            Text.shell("Withdraw")
                        }
                    }
                }
        }

        private func rowText(_ entry: NativeGoalContributions.Entry, book: LedgerBook) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: day(entry.allocation.metadata.createdAt))
                    Spacer()
                    Text(verbatim: shown(entry.allocation.assignment.money)).monospacedDigit()
                }
                Text(verbatim: sourceName(entry.allocation.assignment.source, book: book))
                    .font(.footnote).foregroundStyle(.secondary)
                if entry.allocation.assignment.protected {
                    Text.shell("Protected").font(.footnote).foregroundStyle(.secondary)
                }
                ForEach(entry.releases, id: \.id) { use in
                    Text(verbatim: releaseText(use)).font(.footnote).foregroundStyle(.secondary)
                }
                if entry.isReversed {
                    Text.shell("Reversed").font(.footnote).foregroundStyle(.secondary)
                } else if entry.remaining != entry.allocation.assignment.money {
                    Text(verbatim: String(localized: "\(shown(entry.remaining)) remains", locale: locale))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }

        private func open(_ entry: NativeGoalContributions.Entry, reversal: Bool) {
            guard let today = NativeFinancialDay.current(referenceDate) else { return }
            release = .init(
                input: .init(
                    goal: source, allocation: entry.id, cutoff: today,
                    timeZoneIdentifier: TimeZone.current.identifier),
                remaining: entry.remaining, protected: entry.allocation.assignment.protected, reversal: reversal)
        }

        private func shown(_ money: Money) -> String {
            hidden ? String(localized: "Amounts are hidden", locale: locale) : Localizer(locale: locale).money(money)
        }

        private func day(_ date: Date) -> String { date.formatted(.dateTime.locale(locale).year().month().day()) }

        private func releaseText(_ use: FundingUse) -> String {
            let amount = shown(use.money)
            guard let reason = use.reason else {
                return String(localized: "Withdrawn \(amount)", locale: locale)
            }
            return String(localized: "Reversed \(amount): \(reason)", locale: locale)
        }

        private func sourceName(_ source: FundingSource, book: LedgerBook) -> String {
            switch source {
            case .pool: return String(localized: "Unassigned pool", locale: locale)
            case .accountUnit(let unit):
                return (try? NativeAccountUnitLabel.text(for: unit, in: book, hidden: hidden, locale: locale))
                    ?? String(localized: "Unavailable", locale: locale)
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

    /// Reviews a withdrawal of an amount or a reversal with a reason. The cash stays in its account.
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
        /// The command of a save with an unknown outcome. A retry sends this command again, not a new one.
        @State private var unresolved: NativeGoalReleasePrepared?

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        NativeLifeMoneyRow(
                            title: "Contribution remaining", value: route.remaining,
                            identifier: "native.goal.release.remaining")
                        if route.reversal {
                            TextField(text: $reason) { Text.shell("Reason") }
                                .accessibilityIdentifier("native.goal.release.reason")
                        } else {
                            NativeLifeAmountField(
                                title: "Amount", text: $amountText, identifier: "native.goal.release.amount")
                        }
                        Toggle(isOn: $confirmed) { Text.shell("Release protected or reserved money") }
                            .accessibilityIdentifier("native.goal.release.confirm")
                    } footer: {
                        Text.shell("The cash stays in its account. Only the goal reservation ends.")
                    }
                    .disabled(unresolved != nil)
                    if let failure { Text.shell(failure).accessibilityIdentifier("native.goal.release.failure") }
                }
                .navigationTitle(Text.shell(route.reversal ? "Reverse contribution" : "Withdraw from goal"))
                .navigationBarTitleDisplayMode(.inline)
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
            let instant = NativeFinancialDay.instant(referenceDate)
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
                    let parsed = try? LocalizedMoneyInput.parse(
                        amountText, currency: route.remaining.currency, locale: locale),
                    parsed.isPositive
                else { failure = "Enter a valid amount."; return }
                amount = parsed
            } else if input.reason == nil {
                failure = "Enter a reason."; return
            }
            busy = true
            defer { busy = false }
            guard
                let prepared = try? NativeGoalReleasePreparation.prepare(
                    input, amount: amount, read: read, deviceID: ledger.deviceID, at: instant)
            else {
                failure = "Check the amount, the protection, and the minimum reserve."
                return
            }
            await commit(prepared, at: instant)
        }

        private func commit(_ prepared: NativeGoalReleasePrepared, at instant: Date) async {
            if await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant) {
                dismiss()
            } else if ledger.failure == .unknownOutcome {
                unresolved = prepared
                failure = "The save outcome is unknown. Retry the original command or check its outcome."
            } else {
                // A failed command is still kept under this operation. It is taken back here: the next save
                // prepares a new command for the same operation, and Unfinished changes must not hold the old one.
                unresolved = nil
                let identity = prepared.command.identity
                switch await ledger.abandonReviewedCommand(
                    operationID: identity.operationID, payloadDigest: identity.payloadDigest,
                    expectedBasis: prepared.expectedBasis)
                {
                case .saved: dismiss()
                case .discarded: failure = "Could not save"
                case .blocked:
                    if ledger.failure == .conflict {
                        failure = "Could not save"
                    } else {
                        unresolved = prepared
                        failure = "The save outcome is unknown. Retry the original command or check its outcome."
                    }
                }
            }
        }
    }
#endif
