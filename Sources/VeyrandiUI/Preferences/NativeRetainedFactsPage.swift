#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRetainedFactsPage: View {
        @Environment(\.nativeStatisticsSession) private var session
        @Environment(\.locale) private var locale

        var body: some View {
            LumenList {
                if let session, let value = session.value {
                    if value.facts.isEmpty { Text.shell("No saved facts") }
                    ForEach(value.facts.sorted { $0.savedAt > $1.savedAt }) { fact in
                        VStack(alignment: .leading, spacing: 4) {
                            NativeIncomeFactText(fact: fact.fact, source: fact.source, geography: fact.geography)
                            let year = fact.year.formatted(.number.grouping(.never).locale(locale))
                            Text(verbatim: "\(fact.source.localizedPublisher(in: locale)), \(year)")
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            let time = fact.savedAt.formatted(
                                Date.FormatStyle(date: .abbreviated, time: .omitted).shown(in: locale))
                            Text.shell("Saved \(time)")
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            if value.isOld(fact) {
                                Text.shell("The source has changed since this fact was saved.")
                                    .font(Font.allo(.footnote))
                                    .accessibilityIdentifier("native.statistics.saved.old")
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                Task { await session.remove(fact) }
                            } label: {
                                Text.shell("Delete")
                            }
                            .tint(ShellTint.destructive)
                        }
                        .accessibilityIdentifier("native.statistics.saved.\(fact.id.uuidString)")
                    }
                }
            }
            .navigationTitle(Text.shell("Saved facts"))
            .toolbarTitleDisplayMode(.inline)
        }
    }

    struct NativeIncomeFactText: View {
        let fact: NativeIncomeFact
        let source: NativeStatisticalSource
        let geography: String
        @Environment(\.locale) private var locale

        init(fact: NativeIncomeFact, table: NativeStatisticalTable) {
            self.fact = fact; source = table.source; geography = table.geography
        }

        init(fact: NativeIncomeFact, source: NativeStatisticalSource, geography: String) {
            self.fact = fact; self.source = source; self.geography = geography
        }

        var body: some View {
            switch fact {
            case .lowerIncomeShare(let lower, let upper) where lower == upper:
                Text.shell("About \(lower)% of people have a lower income")
            case .lowerIncomeShare(let lower, let upper):
                Text.shell("\(lower)% to \(upper)% of people have a lower income")
            case .timesAverage(let ratio):
                Text.shell(
                    "Income per person: \(NativeOverviewInputText.number(ratio, locale: locale)) times the average")
            }
        }
    }
#endif
