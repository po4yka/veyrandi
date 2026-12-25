#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanEntryContext: View {
        let payment: NativeEntryPlanPayment?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.amountsHidden) private var hidden

        @ViewBuilder var body: some View {
            if let payment, let plan = life?.book?.plans.first(where: { $0.id == payment.plan }),
                let stage = plan.stages.first(where: { $0.id == payment.stage })
            {
                Section {
                    Text(verbatim: NativeNameMask.name("\(plan.name) · \(stage.name)", hidden: hidden))
                        .accessibilityIdentifier("native.entry.plan")
                }
            }
        }
    }
#endif
