#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionPlanModeControl: View {
        @Binding var mode: NativeSubscriptionPlanMode
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    choice(.month, key: "By month")
                    choice(.subscription, key: "By subscription")
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text.shell("Show the plan"))
                .accessibilityIdentifier("native.chart.subscriptionPlan.mode")
            } else {
                Picker(selection: $mode) {
                    Text.shell("By month").tag(NativeSubscriptionPlanMode.month)
                    Text.shell("By subscription").tag(NativeSubscriptionPlanMode.subscription)
                } label: {
                    Text.shell("Show the plan")
                }
                .pickerStyle(.segmented).accessibilityIdentifier("native.chart.subscriptionPlan.mode")
            }
        }

        private func choice(_ choice: NativeSubscriptionPlanMode, key: LocalizedStringKey) -> some View {
            Button {
                mode = choice
            } label: {
                HStack {
                    Text.shell(key)
                    Spacer()
                    if mode == choice { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(mode == choice ? .isSelected : [])
            .accessibilityIdentifier("native.chart.subscriptionPlan.mode.\(choice.rawValue)")
        }
    }

#endif
