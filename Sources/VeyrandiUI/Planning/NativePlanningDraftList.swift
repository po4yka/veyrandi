#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanningDraftList: View {
        let recovery: NativePlanningDraftSession?
        @Environment(\.amountsHidden) private var hidden
        let onOpen: (NativePlanningDraft) -> Void

        var body: some View {
            Section {
                ForEach(recovery?.retained ?? [], id: \.id) { value in
                    Button {
                        onOpen(value)
                    } label: {
                        Text(verbatim: hidden ? String(localized: "Planning draft", bundle: .module) : name(value))
                    }
                    .accessibilityIdentifier("native.planning.draft.\(value.id.uuidString)")
                }
                NativePlanningDraftFailure(recovery: recovery)
            } header: {
                if recovery?.retained.isEmpty == false { Text.shell("Planning drafts") }
            }
        }

        private func name(_ draft: NativePlanningDraft) -> String {
            let value: String
            switch draft.content {
            case .budget(let input, _, _): value = input.name
            case .cashBudget(let input, _, _): value = input.name
            case .goal(let input, _, _, _): value = input.name
            case .goalAssignment(let input, _): value = input.goal.target.name
            case .cashAssignment(let input, _): value = input.budget.target.name
            case .cashUse(let input, _): value = input.budget.target.name
            }
            return value.isEmpty ? String(localized: "Planning draft", bundle: .module) : value
        }
    }
#endif
