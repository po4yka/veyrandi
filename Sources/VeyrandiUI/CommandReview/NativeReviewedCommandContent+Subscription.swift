#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeReviewedCommandContent {
        @ViewBuilder func subscription(_ value: ReviewedSubscriptionOwner) -> some View {
            if let read = ledger.financialRead, read.basis == value.basis {
                if let original = value.original {
                    Text.shell("Original subscription")
                    NativeSubscriptionFacts(
                        plan: original, scope: "native.subscription.original",
                        calculation: NativeSubscriptionPreparation.calculationIfAvailable(
                            original, read: read, cutoff: value.cutoff))
                }
                NativeSubscriptionReviewClock(review: value)
                Text.shell("Proposed subscription")
                NativeSubscriptionFacts(
                    plan: value.plan, scope: "native.subscription.proposed",
                    calculation: NativeSubscriptionPreparation.calculationIfAvailable(
                        value.plan, read: read, cutoff: value.cutoff))
            }
        }
    }
#endif
