#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct SubscriptionOwnerLabel: View {
        let owner: SubscriptionPlan
        let numbers: NativePlanNumbers
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            if hidden {
                Text(verbatim: numbers.subscription(owner.subscription.id, locale: locale))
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
