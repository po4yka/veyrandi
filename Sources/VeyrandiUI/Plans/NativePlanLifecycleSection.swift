#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanLifecycleSection: View {
        let plan: NativePlan
        @Binding var sheet: NativePlanSheet?
        @Binding var retry: NativeLifeRetry?
        @Environment(\.nativeLifeSession) private var life
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var completion: NativePlanCompletion? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate) else {
                return nil
            }
            return NativePlanLifecycle.completionResult(plan, read: read, cutoff: today)
        }

        private var writable: Bool { !plan.archived && life?.isSaving == false }

        var body: some View {
            Section {
                if writable {
                    switch plan.status {
                    case .draft, .active:
                        statusButton("Put on hold", .onHold, id: "hold")
                        completeButton
                        statusButton("Cancel plan", .cancelled, id: "cancel")
                    case .onHold:
                        statusButton("Resume", .active, id: "resume")
                        statusButton("Cancel plan", .cancelled, id: "cancel")
                    case .completed, .cancelled:
                        statusButton("Reopen", .active, id: "reopen")
                    }
                    ForEach(plan.selectedCosts.isEmpty ? [] : plan.selectedCosts.filter(\.required)) { cost in
                        Toggle(isOn: fulfilled(cost.id)) {
                            Text.shell("\(NativeNameMask.name(cost.name, hidden: hidden)) delivered or done")
                        }
                        .accessibilityIdentifier("native.plan.fulfilled.\(cost.name)")
                    }
                    if plan.usesStatedEstimate {
                        Toggle(isOn: fulfilled(plan.statedCost)) { Text.shell("Delivered or done") }
                            .accessibilityIdentifier("native.plan.fulfilled.plan")
                    }
                    ForEach(plan.stages) { stage in
                        Toggle(isOn: waived(stage.id)) {
                            Text.shell("Waive \(NativeNameMask.name(stage.name, hidden: hidden))")
                        }
                        .accessibilityIdentifier("native.plan.waive.\(stage.name)")
                    }
                }
                ForEach(Array(plan.history.enumerated()), id: \.offset) { _, entry in
                    LabeledContent {
                        Text(verbatim: entry.changedAt.formatted(.dateTime.day().month().year().shown(in: locale)))
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell(LocalizedStringKey(NativePlanText.status(entry.status)))
                        if let reason = entry.reason { Text(verbatim: reason) }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.plan.history")
                }
            } header: {
                Text.shell("Progress")
            }
        }

        private func statusButton(_ title: LocalizedStringKey, _ status: NativePlanStatus, id: String) -> some View {
            Button {
                sheet = .status(status)
            } label: {
                Text.shell(title)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.plan.status.\(id)")
        }

        @ViewBuilder private var completeButton: some View {
            let check = completion
            Button {
                Task { await complete() }
            } label: {
                Text.shell("Complete plan")
            }
            .buttonStyle(.actionCapsule)
            .disabled(check?.canComplete != true)
            .accessibilityIdentifier("native.plan.status.complete")
            if let check, !check.canComplete {
                Text.shell("Completion needs each required cost done and each required stage paid or waived.")
                    .font(Font.allo(.footnote))
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.plan.status.blocked")
            }
        }

        private func complete() async {
            guard let life, let read = ledger.financialRead, let today = ledger.financialDay(referenceDate)
            else { return }
            let id = plan.id
            let now = ledger.now()
            retry = await life.write { book in
                guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                    throw DomainValidationError.missingReference("plan")
                }
                book.plans[index] = try NativePlanLifecycle.complete(
                    book.plans[index], read: read, cutoff: today, at: now)
            }
        }

        private func fulfilled(_ cost: EntityID<CostComponent>) -> Binding<Bool> {
            Binding(
                get: { plan.fulfilledCosts.contains(cost) },
                set: { value in
                    change { if value { $0.fulfilledCosts.insert(cost) } else { $0.fulfilledCosts.remove(cost) } }
                })
        }

        private func waived(_ stage: EntityID<PaymentStage>) -> Binding<Bool> {
            Binding(
                get: { plan.waivedStages.contains(stage) },
                set: { value in
                    change { if value { $0.waivedStages.insert(stage) } else { $0.waivedStages.remove(stage) } }
                })
        }

        private func change(_ edit: @escaping @Sendable (inout NativePlan) -> Void) {
            guard let life else { return }
            let id = plan.id
            let now = ledger.now()
            Task {
                retry = await life.write { book in
                    guard let index = book.plans.firstIndex(where: { $0.id == id }) else {
                        throw DomainValidationError.missingReference("plan")
                    }
                    var next = book.plans[index]
                    edit(&next)
                    next.updatedAt = max(now, next.createdAt)
                    book.plans[index] = next
                }
            }
        }
    }
#endif
