#if os(iOS)
    import SwiftUI

    /// Shortcuts and Wallet (F-267, F-268): how to start a check from Shortcuts or Siri, and the steps of an "App is
    /// opened" automation that the person builds and turns on in Shortcuts. Veyrandi turns nothing on by itself.
    struct NativeShortcutsRecipePage: View {
        var body: some View {
            List {
                Section {
                    Text.shell("Say “Check a purchase in Veyrandi”, or run the Check a purchase action in Shortcuts.")
                    Text.shell("The check opens with the item and price. Nothing is saved until you decide.")
                } header: {
                    Text.shell("Check a purchase")
                }
                Section {
                    step(1, "In Shortcuts, open Automation and add an automation.")
                    step(2, "Choose App, choose the shopping app, and choose Is Opened.")
                    step(3, "Add the Veyrandi action Check a purchase.")
                    step(4, "Turn off Ask Before Running if you want the check to open by itself.")
                } header: {
                    Text.shell("App is opened")
                } footer: {
                    Text.shell(
                        "You build and turn on the automation in Shortcuts. You can turn it off there at any time."
                    )
                }
                Section {
                    step(1, "In Shortcuts, open Automation and choose Transaction.")
                    step(2, "Choose your cards, then add the Veyrandi action Record a Wallet payment.")
                } header: {
                    Text.shell("Wallet payments")
                } footer: {
                    Text.shell("Each payment waits in Purchase decisions until you review it.")
                }
            }
            .navigationTitle(Text.shell("Shortcuts and Wallet"))
            .toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.purchases.shortcuts")
        }

        private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(verbatim: "\(number).").monospacedDigit().foregroundStyle(.secondary).accessibilityHidden(true)
                Text.shell(text)
            }
        }
    }
#endif
