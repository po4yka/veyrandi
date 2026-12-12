#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct SubscriptionOwnerLabel: View {
        let owner: SubscriptionPlan
        let number: Int
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            if hidden {
                Text.shell("Subscription \(number)")
            } else {
                Text(verbatim: owner.subscription.name)
            }
        }
    }

    struct PlanningDraftRoute: Identifiable {
        let value: NativePlanningDraft
        var id: UUID { value.id }
    }
#endif
