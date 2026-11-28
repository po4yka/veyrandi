#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeDebtRepaymentForm {
        var confirmationPermitsSave: Bool {
            prepared == nil
                || NativeDebtRepaymentConfirmation.permitsSave(
                    hidden: hidden, requiresCredit: prepared?.projection.requiresOverpaymentConfirmation == true,
                    affirmed: confirmed)
        }
        @ViewBuilder func confirmation(_ prepared: NativeDebtRepaymentPrepared) -> some View {
            let choice = NativeDebtRepaymentConfirmation.required(
                hidden: hidden, requiresCredit: prepared.projection.requiresOverpaymentConfirmation)
            if choice != .none {
                Toggle(isOn: $confirmed) {
                    Text.shell(
                        choice == .reviewedRepayment
                            ? "Confirm reviewed repayment" : "Confirm overpayment credit")
                }
                .disabled(busy || unknown)
                .accessibilityIdentifier("native.debt.payment.confirmation")
            }
        }

        func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading, let read = ledger.financialRead else { return }
            busy = true; defer { busy = false }
            do {
                if prepared == nil {
                    guard let parsed else { return }
                    let instant = NativeFinancialDay.instant(referenceDate)
                    prepared = try NativeDebtRepaymentPreparation.prepare(
                        input, amounts: try .init(principal: parsed.0, interest: parsed.1, fees: parsed.2),
                        read: read, deviceID: ledger.deviceID, at: instant)
                    capturedAt = instant; capturedRead = read; focused = nil; failed = false; return
                }
                guard var review = prepared,
                    NativeDebtRepaymentConfirmation.permitsSave(
                        hidden: hidden, requiresCredit: review.projection.requiresOverpaymentConfirmation,
                        affirmed: confirmed)
                else { return }
                if review.projection.requiresOverpaymentConfirmation && !review.review.confirmedOverpayment {
                    guard confirmed, let instant = capturedAt, let parsed, let capturedRead else { return }
                    var confirmedInput = input; confirmedInput.confirmedOverpayment = true
                    review = try NativeDebtRepaymentPreparation.prepare(
                        confirmedInput, amounts: try .init(principal: parsed.0, interest: parsed.1, fees: parsed.2),
                        read: capturedRead, deviceID: ledger.deviceID, at: instant)
                    prepared = review
                }
                saved = await ledger.commit(
                    review.command, expectedBasis: review.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
                failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
            } catch { failed = true }
        }
        func discard(close: Bool) async {
            guard !busy else { return }
            if let prepared {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: prepared.command.identity.operationID,
                    payloadDigest: prepared.command.identity.payloadDigest, expectedBasis: prepared.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: unknown = true; failed = true; return
                case .discarded: break
                }
            }
            guard close || (ledger.book?.capital.debts.contains(where: { $0.debt.id == input.source.debt.id }) == true)
            else {
                failed = true; return
            }
            if close {
                dismiss()
            } else if let day = NativeFinancialDay.current(referenceDate), let source = currentDebt {
                var fresh = NativeDebtRepaymentInput(
                    source: source, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
                fresh.unit = input.unit; fresh.date = input.date; input = fresh
                prepared = nil; capturedAt = nil; capturedRead = nil; confirmed = false; failed = false; unknown = false
            }
        }
        var currentDebt: DebtPlan? {
            ledger.book?.capital.debts.first { $0.debt.id == input.source.debt.id }
        }
        func projectedCash(_ prepared: NativeDebtRepaymentPrepared) -> Money? {
            guard let balance = prepared.projection.balances.first(where: { $0.unit == input.unit }),
                case .anchored(let cash) = balance.basis
            else { return nil }
            return cash
        }
        func review(_ prepared: NativeDebtRepaymentPrepared) -> some View {
            Section {
                debtOwner(prepared)
                if let unit = availableUnits.first(where: { $0.id == input.unit?.id }) {
                    LabeledContent {
                        Text(verbatim: accountName(unit)).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Account")
                    }
                }
                original("Principal", prepared.review.settlement.settlement.amounts.principal)
                original("Interest", prepared.review.settlement.settlement.amounts.interest)
                original("Fee", prepared.review.settlement.settlement.amounts.fees)
                quantity(
                    "Remaining principal", prepared.projection.after.principal,
                    id: "native.debt.payment.review.remaining")
                quantity(
                    "Overpayment credit", prepared.projection.after.overpayment, id: "native.debt.payment.review.credit"
                )
                if let cash = projectedCash(prepared) {
                    original("Account balance after repayment", cash, id: "native.debt.payment.review.cash")
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
                if let day = NativeFinancialDay.display(input.date) {
                    LabeledContent {
                        Text(day, style: .date).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Date")
                    }
                }
            } header: {
                Text.shell("Review repayment").foregroundStyle(Color.primary)
            }
        }
        func debtOwner(_ prepared: NativeDebtRepaymentPrepared) -> some View {
            Group {
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Debt")
                            : prepared.review.source.debt.definition.name
                    ).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Debt")
                }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                    } else {
                        Text.shell(
                            prepared.review.source.debt.definition.direction == .owed
                                ? "Money I owe" : "Money owed to me"
                        ).foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Direction")
                }
            }
        }
        func original(_ title: LocalizedStringKey, _ value: Money, id: String = "") -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else {
                    Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit().foregroundStyle(
                        Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
        func quantity(_ title: LocalizedStringKey, _ value: ExactQuantity, id: String) -> some View {
            let money: QuantizedMoney?
            if case .money(let currency) = value.unit {
                money = try? MoneyCalculations.quantize(value, using: .init(scale: currency.minorUnits))
            } else {
                money = nil
            }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let money {
                    Text(
                        verbatim: (money.quantization.wasRounded ? "≈ " : "")
                            + Localizer(locale: locale).money(money.money)
                    ).foregroundStyle(Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }
#endif
