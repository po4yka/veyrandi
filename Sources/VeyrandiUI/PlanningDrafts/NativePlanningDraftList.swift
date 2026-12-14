#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanningDraftList: View {
        let recovery: NativePlanningDraftSession?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        let onOpen: (NativePlanningDraft) -> Void

        var body: some View {
            Section {
                ForEach(recovery?.retained ?? [], id: \.id) { value in
                    Button {
                        onOpen(value)
                    } label: {
                        Text(verbatim: hidden ? Localizer(locale: locale)("Planning draft") : name(value))
                    }
                    .accessibilityIdentifier("native.planning.draft.\(value.id.uuidString)")
                }
                NativePlanningDraftFailure(recovery: recovery)
            } header: {
                if recovery?.retained.isEmpty == false {
                    Text.shell("Planning drafts").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private func name(_ draft: NativePlanningDraft) -> String {
            let value: String
            switch draft.content {
            case .budget(let input, _, _, _): value = input.name
            case .cashBudget(let input, _, _): value = input.name
            case .goal(let input, _, _, _, _): value = input.name
            case .goalAssignment(let input, _): value = input.goal.target.name
            case .cashAssignment(let input, _): value = input.budget.target.name
            case .cashUse(let input, _): value = input.budget.target.name
            case .cashProposal: value = ""
            case .cashMove(let input, _): value = input.budget.target.name
            }
            return value.isEmpty ? Localizer(locale: locale)("Planning draft") : value
        }
    }
#endif
