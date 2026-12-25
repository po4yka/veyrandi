#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativePlanSheet: Identifiable {
        case cost(NativePlanCost?, option: EntityID<PlanVariant>?)
        case stage(NativePlanStage?, deposit: Bool)
        case option(NativePlanOption?)
        case funding
        case record(EntityID<PaymentStage>?, NativePlanPaymentRole)
        case status(NativePlanStatus)
        case comparison
        case scenario(NativePlanScenario?)
        case estimate

        var id: String {
            switch self {
            case .cost(let value, let option): "cost.\(String(describing: value?.id)).\(String(describing: option))"
            case .stage(let value, let deposit): "stage.\(String(describing: value?.id)).\(deposit)"
            case .option(let value): "option.\(String(describing: value?.id))"
            case .funding: "funding"
            case .record(let stage, let role): "record.\(String(describing: stage)).\(role.rawValue)"
            case .status(let status): "status.\(status.rawValue)"
            case .comparison: "comparison"
            case .scenario(let value): "scenario.\(String(describing: value?.id))"
            case .estimate: "estimate"
            }
        }
    }

    struct NativePlanStructureSections: View {
        let plan: NativePlan
        let figures: NativePlanFigures?
        @Binding var sheet: NativePlanSheet?
        @Binding var retry: NativeLifeRetry?
        @Binding var recording: NativePlanEntrySeed?
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var writable: Bool { !plan.archived && life?.isSaving == false }
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }

        var body: some View {
            if let figures { nextAction(figures) }
            NativePlanCostSection(plan: plan, figures: figures, today: today, sheet: $sheet)
            stages(figures)
            if let figures { money(figures) }
            NativePlanOptionSections(plan: plan, sheet: $sheet)
            NativePlanLifecycleSection(plan: plan, sheet: $sheet, retry: $retry)
        }

        @ViewBuilder private func nextAction(_ figures: NativePlanFigures) -> some View {
            if let action = figures.nextAction {
                Section {
                    Group {
                        switch action {
                        case .finish: Text.shell("Finish the plan")
                        case .setPrice: Text.shell("Set a price")
                        case .pay(let stage, let day):
                            let date = NativePlanText.day(day, locale: locale)
                            if plan.stages.count > 1, let name = plan.stages.first(where: { $0.id == stage })?.name {
                                Text.shell("Pay \(NativeNameMask.name(name, hidden: hidden)) on \(date)")
                            } else {
                                Text.shell("Pay on \(date)")
                            }
                        case .recordPayment: Text.shell("Record the payment")
                        case .allPaid: Text.shell("All paid")
                        }
                    }
                    .font(Font.allo(.body, weight: .medium))
                    .accessibilityIdentifier("native.plan.next")
                }
            }
        }

        private func stages(_ figures: NativePlanFigures?) -> some View {
            Section {
                ForEach(plan.stages) { stageRow($0, figures: figures) }
                if writable {
                    Button {
                        sheet = .stage(nil, deposit: false)
                    } label: {
                        Text.shell("Add a payment stage")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.stage.add").nativeWriteControl()
                    Button {
                        sheet = .stage(nil, deposit: true)
                    } label: {
                        Text.shell("Add a deposit")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.deposit.add").nativeWriteControl()
                }
                if let figures { stageNotes(figures) }
            } header: {
                Text.shell("Payment stages")
            }
        }

        @ViewBuilder private func stageRow(_ stage: NativePlanStage, figures: NativePlanFigures?) -> some View {
            Button {
                sheet = .stage(stage, deposit: stage.refundable)
            } label: {
                LabeledContent {
                    NativePlanAmount(value: stage.amount, meaning: .cost, today: today)
                } label: {
                    Text(verbatim: NativeNameMask.name(stage.name, hidden: hidden))
                    Text(verbatim: stageDetails(stage, figures: figures))
                }
            }
            .foregroundStyle(.primary)
            .disabled(!writable)
            .accessibilityIdentifier("native.plan.stage.\(stage.name)")
            if let note = NativeNameMask.note(stage.bookingNote, hidden: hidden) {
                Text(verbatim: note).foregroundStyle(Lumen.secondaryInk)
            }
            if stage.refundable, writable, figures?.paidByStage[stage.id] != nil {
                Button {
                    sheet = .record(stage.id, .depositRetained)
                } label: {
                    Text.shell("Part of the deposit was retained")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.stage.retained")
                Button {
                    sheet = .record(stage.id, .depositReturned)
                } label: {
                    Text.shell("The deposit came back")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.stage.returned")
            }
        }

        private func stageDetails(_ stage: NativePlanStage, figures: NativePlanFigures?) -> String {
            let localizer = Localizer(locale: locale)
            func text(_ key: String) -> String { localizer(String.LocalizationValue(key)) }
            var parts = [text(NativePlanText.stageKind(stage.kind))]
            if let due = stage.dueDate { parts.append(NativePlanText.day(due, locale: locale)) }
            if stage.refundable { parts.append(text("Refundable")) }
            if plan.waivedStages.contains(stage.id) { parts.append(text("Waived")) }
            if let paid = figures?.paidByStage[stage.id] {
                parts.append(text(paid.amount >= stage.amount.amount ? "Paid" : "Partly paid"))
            }
            return parts.joined(separator: " · ")
        }

        @ViewBuilder private func stageNotes(_ figures: NativePlanFigures) -> some View {
            if let total = plan.stagesTotal,
                let cash = figures.cost.cash, total.currency == cash.currency
            {
                if total.amount > cash.amount {
                    Text.shell("The stages add up to more than the estimate.").foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.plan.stage.over")
                } else if total.amount < cash.amount {
                    Text.shell("Part of the estimate has no stage yet.").foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.plan.stage.rest")
                }
            }
            if let target = plan.targetDate,
                let late = plan.stages.first(where: { $0.dueDate.map { $0 > target } == true })
            {
                let name = NativeNameMask.name(late.name, hidden: hidden)
                Text.shell("A payment is due after the event: \(name).").foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.plan.stage.late")
            }
        }

    }

    extension NativePlanStructureSections {
        private func money(_ figures: NativePlanFigures) -> some View {
            Section {
                if let paid = figures.paid {
                    NativePlanFigureRow(title: "Paid", value: paid, id: "paid", today: today)
                } else {
                    LabeledContent {
                        Text.shell("Unavailable")
                    } label: {
                        Text.shell("Paid")
                    }
                }
                if let still = figures.stillToPay {
                    NativePlanFigureRow(title: "Still to pay", value: still, id: "still", today: today)
                }
                ForEach(figures.inactivePayments) { NativeInactiveLinkRow(title: "Payment not counted", link: $0) }
                fundingFigures(figures)
                if writable, plan.status != .cancelled, plan.status != .completed {
                    Button {
                        sheet = .funding
                    } label: {
                        Text.shell("Set aside money")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.funding").nativeWriteControl()
                    recordActions(figures)
                }
            } footer: {
                Text.shell("Setting money aside moves nothing. Expected income and credit are not counted.")
            }
        }

        @ViewBuilder private func fundingFigures(_ figures: NativePlanFigures) -> some View {
            if let assigned = figures.assigned {
                NativePlanFigureRow(title: "Money set aside", value: assigned, id: "assigned", today: today)
            } else {
                LabeledContent {
                    Text.shell("Unavailable")
                } label: {
                    Text.shell("Money set aside")
                }
            }
            if let shortage = figures.shortage, !shortage.amount.isZero {
                NativePlanFigureRow(title: "Shortage", value: shortage, id: "shortage", today: today)
            }
            if let exposure = figures.exposure, !exposure.amount.isZero {
                NativePlanFigureRow(title: "Deposits not yet returned", value: exposure, id: "exposure", today: today)
            } else if figures.exposure == nil {
                LabeledContent {
                    Text.shell("Unavailable")
                } label: {
                    Text.shell("Deposits not yet returned")
                }
            }
            if let extra = figures.extra, !extra.amount.isZero {
                NativePlanFigureRow(title: "Set aside above the need", value: extra, id: "extra", today: today)
            }
        }

        @ViewBuilder private func recordActions(_ figures: NativePlanFigures) -> some View {
            let seed = NativePlanEntrySeed(plan, figures: figures, book: ledger.book, hidden: hidden)
            Button {
                if let seed { recording = seed } else { sheet = .record(nil, .payment) }
            } label: {
                Text.shell("Record payment")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.plan.record")
            if seed != nil {
                Button {
                    sheet = .record(nil, .payment)
                } label: {
                    Text.shell("Link a record")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.record.link")
            }
        }
    }
#endif
