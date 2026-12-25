#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanOptionSections: View {
        let plan: NativePlan
        @Binding var sheet: NativePlanSheet?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.amountsHidden) private var hidden

        private var writable: Bool { !plan.archived && life?.isSaving == false }

        var body: some View {
            options
            scenarios
        }

        private var options: some View {
            Section {
                ForEach(plan.options) { option in
                    Button {
                        sheet = .option(option)
                    } label: {
                        if option.id == plan.selectedOption {
                            LabeledContent {
                                Text.shell("Selected").foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: NativeNameMask.name(option.name, hidden: hidden))
                            }
                        } else {
                            Text(verbatim: NativeNameMask.name(option.name, hidden: hidden))
                        }
                    }
                    .foregroundStyle(.primary)
                    .disabled(!writable)
                    .accessibilityIdentifier("native.plan.option.\(option.name)")
                }
                if writable {
                    Button {
                        sheet = .option(nil)
                    } label: {
                        Text.shell("Add an option")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.option.add").nativeWriteControl()
                }
                if plan.options.count >= 2 {
                    Button {
                        sheet = .comparison
                    } label: {
                        Text.shell("Compare options")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.compare")
                }
            } header: {
                Text.shell("Options")
            }
        }

        private var scenarios: some View {
            Section {
                ForEach(plan.scenarios) { scenario in
                    Button {
                        sheet = .scenario(scenario)
                    } label: {
                        Text(verbatim: NativeNameMask.name(scenario.name, hidden: hidden))
                    }
                    .foregroundStyle(.primary)
                    .accessibilityIdentifier("native.plan.scenario.\(scenario.name)")
                }
                if writable {
                    Button {
                        sheet = .scenario(nil)
                    } label: {
                        Text.shell("Check if it fits")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.plan.scenario.add").nativeWriteControl()
                }
            } header: {
                Text.shell("Scenarios")
            }
        }
    }
#endif
