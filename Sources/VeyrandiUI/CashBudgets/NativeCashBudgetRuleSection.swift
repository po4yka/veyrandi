#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCashBudgetRuleSection: View {
        @Binding var rule: NativeCashBudgetRule
        @Binding var dueDate: Date
        var focused: FocusState<String?>.Binding
        @Binding var typedFields: Set<String>

        var body: some View {
            Section {
                Picker(selection: $rule.kind) {
                    Text.shell("Manual").tag(NativeCashBudgetRule.Kind.manual)
                    Text.shell("Refill target").tag(NativeCashBudgetRule.Kind.refill)
                    Text.shell("Fixed contribution").tag(NativeCashBudgetRule.Kind.fixed)
                    Text.shell("Recurring contribution").tag(NativeCashBudgetRule.Kind.recurring)
                    Text.shell("Amount by date").tag(NativeCashBudgetRule.Kind.byDate)
                } label: {
                    Text.shell("Contribution rule")
                }
                .accessibilityIdentifier("native.budget.cash.rule")
                field("Target amount", $rule.targetText, "native.budget.cash.rule.target")
                if rule.kind == .fixed || rule.kind == .recurring {
                    field("Contribution", $rule.contributionText, "native.budget.cash.rule.contribution")
                }
                if rule.kind == .recurring {
                    Stepper(value: $rule.everyCycles, in: 1...999) {
                        LabeledContent {
                            Text(rule.everyCycles, format: .number).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Every number of cycles")
                        }
                    }
                    .accessibilityIdentifier("native.budget.cash.rule.every")
                }
                if rule.kind == .byDate {
                    DatePicker(selection: $dueDate, displayedComponents: .date) { Text.shell("Due date") }
                        .accessibilityIdentifier("native.budget.cash.rule.due")
                }
                Stepper(value: $rule.priority, in: 0...1000) {
                    LabeledContent {
                        Text(rule.priority, format: .number).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Funding priority")
                    }
                }
                .accessibilityIdentifier("native.budget.cash.rule.priority")
                field("Minimum reserve", $rule.minimumText, "native.budget.cash.rule.minimum")
                Toggle(isOn: $rule.protected) { Text.shell("Protect assignments") }
                    .accessibilityIdentifier("native.budget.cash.rule.protected")
            }
        }

        private func field(_ title: LocalizedStringKey, _ text: Binding<String>, _ identifier: String) -> some View {
            NativeBudgetMoneyField(
                label: Text.shell(title), text: text, identifier: identifier, focused: focused,
                typedFields: $typedFields)
        }
    }
#endif
