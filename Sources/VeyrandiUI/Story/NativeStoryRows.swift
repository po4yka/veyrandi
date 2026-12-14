#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeStoryRows: View {
        let today: FinancialDate?

        var body: some View {
            if let today {
                let current = NativeStoryMonth(containing: today)
                if let previous = current.previousIfAvailable {
                    row(previous, key: "story", identifier: "last")
                }
                row(current, key: "storySoFar", identifier: "current")
            }
        }

        private func row(_ month: NativeStoryMonth, key: String, identifier: String) -> some View {
            NavigationLink(value: ShellRoute.analytics(.monthStory(year: month.year, month: month.month))) {
                if let date = month.displayDate(in: .current) {
                    let name = Text(date, format: .dateTime.month(.wide))
                    if key == "story" {
                        Text("\(name) story", bundle: VeyrandiTypography.localizationBundle)
                    } else {
                        Text("\(name) so far", bundle: VeyrandiTypography.localizationBundle)
                    }
                }
            }
            .accessibilityIdentifier("native.analytics.story.\(identifier)")
        }
    }
#endif
