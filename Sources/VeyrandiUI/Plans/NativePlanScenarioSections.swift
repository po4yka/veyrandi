#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The balance path of a scenario. It is an estimate from the inputs and no statement that a purchase is safe.
    struct NativePlanScenarioResultSection: View {
        let result: NativePlanScenarioResult
        let locale: Locale

        var body: some View {
            Section {
                figure("Now", result.start, id: "start")
                figure("Lowest balance", result.minimum, id: "minimum")
                figure("At the end", result.end, id: "end")
                if !result.shortfall.amount.isZero {
                    figure("Below the floor by", result.shortfall, id: "shortfall")
                }
                ForEach(result.points) { point in
                    LabeledContent {
                        NativePlanAmount(value: point.balance)
                    } label: {
                        Text(verbatim: NativePlanText.day(point.date, locale: locale))
                    }
                    .accessibilityElement(children: .combine)
                }
                if !result.complete {
                    Text.shell("Partial: a date, a price, a balance, or a rate is missing.")
                        .foregroundStyle(.secondary)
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
                NativePlanAmount(value: value)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.scenario.\(id)")
        }
    }

    /// Applies a saved scenario to the plan or removes it, each after a confirmation.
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
                .accessibilityIdentifier("native.plan.scenario.apply")
                Button(role: .destructive) {
                    removing = true
                } label: {
                    Text.shell("Remove scenario")
                }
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
