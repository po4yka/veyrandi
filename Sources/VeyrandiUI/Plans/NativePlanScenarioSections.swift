#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanScenarioResultSection: View {
        let result: NativePlanScenarioResult
        let locale: Locale
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                figure("Now", result.start, id: "start")
                figure("Lowest balance", result.minimum, id: "minimum")
                figure("At the end", result.end, id: "end")
                if !hidden, !result.shortfall.amount.isZero {
                    figure("Below the floor by", result.shortfall, id: "shortfall")
                }
                ForEach(result.points) { point in
                    LabeledContent {
                        NativePlanAmount(value: point.balance, meaning: .level, today: today)
                    } label: {
                        Text(verbatim: NativePlanText.day(point.date, locale: locale))
                    }
                    .accessibilityElement(children: .combine)
                }
                if !result.complete {
                    Text.shell("Partial: a date, a price, a balance, or a rate is missing.")
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.plan.scenario.partial")
                }
            } header: {
                Text.shell("Balance")
            } footer: {
                Text.shell("This is an estimate from these inputs. It does not say that a purchase is safe.")
            }
        }

        private func figure(_ title: LocalizedStringKey, _ value: Money, id: String) -> some View {
            LabeledContent {
                NativePlanAmount(value: value, meaning: .level, today: today)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.scenario.\(id)")
        }
    }

    struct NativePlanScenarioActions: View {
        @Binding var applying: Bool
        @Binding var removing: Bool
        let apply: () async -> Void
        let remove: () async -> Void

        var body: some View {
            Section {
                Button {
                    applying = true
                } label: {
                    Text.shell("Apply to the plan")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.scenario.apply")
                Button(role: .destructive) {
                    removing = true
                } label: {
                    Text.shell("Remove scenario")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.scenario.remove")
            }
            .confirmationDialog(Text.shell("Apply these dates and this option to the plan?"), isPresented: $applying) {
                Button {
                    Task { await apply() }
                } label: {
                    Text.shell("Apply to the plan")
                }
                .accessibilityIdentifier("native.plan.scenario.apply.confirm")
            }
            .confirmationDialog(Text.shell("Remove scenario"), isPresented: $removing) {
                Button(role: .destructive) {
                    Task { await remove() }
                } label: {
                    Text.shell("Remove scenario")
                }
            }
        }
    }
#endif
