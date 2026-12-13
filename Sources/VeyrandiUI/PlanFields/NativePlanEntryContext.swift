#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanEntryContext: View {
        let payment: NativeEntryPlanPayment?
        @Environment(\.nativeLifeSession) private var life

        @ViewBuilder var body: some View {
            if let payment, let plan = life?.book?.plans.first(where: { $0.id == payment.plan }),
                let stage = plan.stages.first(where: { $0.id == payment.stage })
            {
                Section {
                    Text(verbatim: "\(plan.name) · \(stage.name)")
                        .accessibilityIdentifier("native.entry.plan")
                }
            }
        }
    }
#endif
