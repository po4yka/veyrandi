#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeStoryRows: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            if let today = NativeFinancialDay.current(referenceDate) {
                let current = NativeStoryMonth(containing: today)
                if let previous = previousMonth(of: current) {
                    row(previous, key: "story", identifier: "last")
                }
                row(current, key: "storySoFar", identifier: "current")
            }
        }

        private func previousMonth(of month: NativeStoryMonth) -> NativeStoryMonth? {
            do {
                return try month.previous()
            } catch {
                NativeFailureLog.record("Find previous story month", error)
                return nil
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
