#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeStoryRows: View {
        let today: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let today {
                let current = NativeStoryMonth(containing: today)
                if let previous = current.previousIfAvailable, hasRecords(in: previous) {
                    row(previous, key: "story", identifier: "last")
                }
                row(current, key: "storySoFar", identifier: "current")
            }
        }

        private func elapsed(_ month: NativeStoryMonth) -> (day: Int, count: Int)? {
            guard let today, NativeStoryMonth(containing: today) == month else { return nil }
            do {
                return (today.day, try month.last.day)
            } catch {
                NativeFailureLog.record("story month length", error)
                return nil
            }
        }

        private func hasRecords(in month: NativeStoryMonth) -> Bool {
            do {
                let period = try month.period
                return ledger.book?.events.contains { period.contains($0.dates.financialDate) } == true
            } catch {
                NativeFailureLog.record("story month records", error)
                return false
            }
        }

        private func row(_ month: NativeStoryMonth, key: String, identifier: String) -> some View {
            NavigationLink(value: ShellRoute.analytics(.monthStory(year: month.year, month: month.month))) {
                if let date = month.displayDate(in: .current) {
                    let name = Text(date, format: .dateTime.month(.wide))
                    let elapsed = elapsed(month)
                    NativeReportRow(
                        title: key == "story"
                            ? Text("\(name) story", bundle: Bundle.veyrandiUI)
                            : Text("\(name) so far", bundle: Bundle.veyrandiUI),
                        detail: elapsed.map { Text.shell("Day \($0.day) of \($0.count)") }
                    ) {
                        if let elapsed {
                            NativeReportTimeMark(fraction: Double(elapsed.day) / Double(elapsed.count))
                        }
                    }
                }
            }
            .accessibilityIdentifier("native.analytics.story.\(identifier)")
        }
    }
#endif
