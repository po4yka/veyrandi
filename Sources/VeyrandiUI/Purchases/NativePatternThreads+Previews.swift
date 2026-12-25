#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication

    private func group(_ key: NativePatternKey, _ notWorthIt: Int, of answered: Int) -> NativePatternGroup {
        NativePatternGroup(key: key, answered: answered, notWorthIt: notWorthIt, records: [])
    }

    private struct PatternThreadsPreviewHost: View {
        let groups: [NativePatternGroup]

        var body: some View {
            NavigationStack { LumenList { NativePatternThreads(groups: groups) } }
        }
    }

    #Preview("No answers") { PatternThreadsPreviewHost(groups: []) }

    #Preview("Three answers") {
        PatternThreadsPreviewHost(groups: [
            group(.category("Groceries"), 1, of: 2), group(.category("Clothes"), 0, of: 1),
            group(.weekday(4), 1, of: 3), group(.noTime, 1, of: 3), group(.noIncome, 1, of: 3),
        ])
    }

    #Preview("Full pattern") {
        PatternThreadsPreviewHost(groups: [
            group(.category("Clothes and shoes"), 4, of: 6), group(.category("Electronics"), 3, of: 5),
            group(.category("Groceries"), 2, of: 14), group(.category("Books"), 1, of: 3),
            group(.weekday(1), 2, of: 7), group(.weekday(5), 8, of: 21), group(.timeBand(3), 5, of: 6),
            group(.noTime, 5, of: 22), group(.afterIncome(0), 7, of: 12), group(.afterIncome(2), 3, of: 16),
        ])
    }
#endif
