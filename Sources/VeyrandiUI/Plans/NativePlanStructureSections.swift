#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One sheet of a plan page.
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

    /// The sections that show what a plan costs, when it is paid, how it is funded, and where it stands. Every
    /// figure comes from one evaluation of the Core plan engines. Nothing here moves money. The List of the page
    /// hosts the sheet and the alert: on a Section a modifier applies to its header, rows, and footer, and the sheet
    /// closes itself.
    struct NativePlanStructureSections: View {
        let plan: NativePlan
        let figures: NativePlanFigures?
        @Binding var sheet: NativePlanSheet?
        @Binding var retry: NativeLifeRetry?
        @Binding var recording: NativePlanEntrySeed?
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var writable: Bool { !plan.archived && life?.isSaving == false }

        var body: some View {
            if let figures { nextAction(figures) }
            NativePlanCostSection(plan: plan, figures: figures, sheet: $sheet)
            stages(figures)
            if let figures { money(figures) }
            NativePlanOptionSections(plan: plan, sheet: $sheet)
            NativePlanLifecycleSection(plan: plan, sheet: $sheet, retry: $retry)
        }

        // MARK: Next action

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
                                Text.shell("Pay \(name) on \(date)")
                            } else {
                                Text.shell("Pay on \(date)")
                            }
                        case .recordPayment: Text.shell("Record the payment")
                        case .allPaid: Text.shell("All paid")
                        }
                    }
                    .font(.headline)
                    .accessibilityIdentifier("native.plan.next")
                }
            }
        }

        // MARK: Payment stages

        private func stages(_ figures: NativePlanFigures?) -> some View {
            Section {
                ForEach(plan.stages) { stageRow($0, figures: figures) }
                if writable {
                    Button {
                        sheet = .stage(nil, deposit: false)
                    } label: {
                        Text.shell("Add a payment stage")
                    }
                    .accessibilityIdentifier("native.plan.stage.add").nativeWriteControl()
                    Button {
                        sheet = .stage(nil, deposit: true)
                    } label: {
                        Text.shell("Add a deposit")
                    }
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
                    NativePlanAmount(value: stage.amount)
                } label: {
                    Text(verbatim: stage.name)
                    Text(verbatim: stageDetails(stage, figures: figures))
                }
            }
            .foregroundStyle(.primary)
            .disabled(!writable)
            .accessibilityIdentifier("native.plan.stage.\(stage.name)")
            if let note = stage.bookingNote { Text(verbatim: note).foregroundStyle(.secondary) }
            if stage.refundable, writable, figures?.paidByStage[stage.id] != nil {
                Button {
                    sheet = .record(stage.id, .depositRetained)
                } label: {
                    Text.shell("Part of the deposit was retained")
                }
                .accessibilityIdentifier("native.plan.stage.retained")
                Button {
                    sheet = .record(stage.id, .depositReturned)
                } label: {
                    Text.shell("The deposit came back")
                }
                .accessibilityIdentifier("native.plan.stage.returned")
            }
        }

        private func stageDetails(_ stage: NativePlanStage, figures: NativePlanFigures?) -> String {
            let bundle = VeyrandiTypography.localizationBundle
            func text(_ key: String) -> String {
                String(localized: String.LocalizationValue(key), bundle: bundle, locale: locale)
            }
            var parts = [text(NativePlanText.stageKind(stage.kind))]
            if let due = stage.dueDate { parts.append(NativePlanText.day(due, locale: locale)) }
            if stage.refundable { parts.append(text("Refundable")) }
            if plan.waivedStages.contains(stage.id) { parts.append(text("Waived")) }
            if let paid = figures?.paidByStage[stage.id] {
                parts.append(text(paid.amount >= stage.amount.amount ? "Paid" : "Partly paid"))
            }
            return parts.joined(separator: " · ")
        }

        /// Live notes never block a save. A stage total above or below the estimate only informs.
        @ViewBuilder private func stageNotes(_ figures: NativePlanFigures) -> some View {
            if let total = try? plan.stages.dropFirst().reduce(
                plan.stages.first?.amount, { try $0?.adding($1.amount) }),
                let cash = figures.cost.cash, total.currency == cash.currency
            {
                if total.amount > cash.amount {
                    Text.shell("The stages add up to more than the estimate.").foregroundStyle(.secondary)
                        .accessibilityIdentifier("native.plan.stage.over")
                } else if total.amount < cash.amount {
                    Text.shell("Part of the estimate has no stage yet.").foregroundStyle(.secondary)
                        .accessibilityIdentifier("native.plan.stage.rest")
                }
            }
            if let target = plan.targetDate,
                let late = plan.stages.first(where: { $0.dueDate.map { $0 > target } == true })
            {
                Text.shell("A payment is due after the event: \(late.name).").foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.plan.stage.late")
            }
        }

        // MARK: Money

        private func money(_ figures: NativePlanFigures) -> some View {
            Section {
                NativePlanFigureRow(title: "Paid", value: figures.paid, id: "paid")
                if let still = figures.stillToPay {
                    NativePlanFigureRow(title: "Still to pay", value: still, id: "still")
                }
                ForEach(figures.inactivePayments) { NativeInactiveLinkRow(title: "Payment not counted", link: $0) }
                NativePlanFigureRow(title: "Assigned", value: figures.assigned, id: "assigned")
                if let shortage = figures.shortage, !shortage.amount.isZero {
                    NativePlanFigureRow(title: "Shortage", value: shortage, id: "shortage")
                }
                if !figures.exposure.amount.isZero {
                    NativePlanFigureRow(title: "Refundable exposure", value: figures.exposure, id: "exposure")
                }
                if !figures.extra.amount.isZero {
                    NativePlanFigureRow(title: "Held above the need", value: figures.extra, id: "extra")
                }
                if writable, plan.status != .cancelled, plan.status != .completed {
                    Button {
                        sheet = .funding
                    } label: {
                        Text.shell("Assign money")
                    }
                    .accessibilityIdentifier("native.plan.funding").nativeWriteControl()
                    recordActions
                }
            } footer: {
                Text.shell("Assigning money moves nothing. Expected income and credit are not counted.")
            }
        }

        /// The capsule opens the entry form for the first unpaid stage. Without one it links an existing record.
        @ViewBuilder private var recordActions: some View {
            let seed = NativePlanEntrySeed(plan, book: ledger.book, hidden: hidden)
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
                .accessibilityIdentifier("native.plan.record.link")
            }
        }
    }
#endif
