#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryPage: View {
        let category: NativeOverviewCategory
        let input: NativeAnalyticsInput
        let covered: FinancialDateRange
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var history: NativeCategoryHistory?
        @State private var failed = false
        @State private var stop: Int?

        var body: some View {
            LumenList {
                Section {
                    NativeCategoryLead(
                        category: category, covered: covered, range: input.scope.range, history: history,
                        failed: failed, stop: $stop)
                    if failed {
                        Text.shell("The report could not be calculated. Check its source and period.")
                            .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        Button {
                            Task { await load() }
                        } label: {
                            Text.shell("Retry")
                        }
                        .buttonStyle(.actionCapsule).accessibilityIdentifier("native.category.retry")
                    }
                }
                .lumenOpenRows()
                if stop == nil, !hidden, let history {
                    if let envelope = history.envelope {
                        NativeCategoryEnvelopeSection(envelope: envelope, today: input.today)
                    }
                    if !history.parts.isEmpty { NativeCategoryPartsSection(parts: history.parts) }
                    if !history.earlier.isEmpty { NativeCategoryEarlierSection(history: history) }
                }
                if history != nil || failed {
                    NativeCategoryRecordsSection(eventIDs: shown, titled: stop == nil)
                }
            }
            .contentMargins(.top, 0, for: .scrollContent)
            .animation(reduceMotion ? nil : Motion.settle(Motion.short), value: stop)
            .navigationTitle(Text(verbatim: title)).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.category.page")
            .task(id: input) { await load() }
        }

        private var title: String {
            hidden ? Localizer(locale: locale)("Category") : category.name ?? Localizer(locale: locale)("No category")
        }

        private var shown: Set<EntityID<LedgerEvent>> {
            Set(stop.flatMap { history?.steps[$0].events } ?? category.eventIDs)
        }

        private func load() async {
            let (input, id) = (input, category.categoryID)
            do {
                let next = try await offMainActor { try NativeCategoryProjection.calculate(input, category: id) }
                guard !Task.isCancelled else { return }
                if next != history { stop = nil }
                history = next
                failed = false
            } catch {
                guard !Task.isCancelled else { return }
                NativeFailureLog.record("category history", error)
                stop = nil
                history = nil
                failed = true
            }
        }
    }

    struct NativeCategoryPartPage: View {
        let name: String
        let eventIDs: Set<EntityID<LedgerEvent>>
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            LumenList { NativeCategoryRecordsSection(eventIDs: eventIDs, titled: false) }
                .navigationTitle(Text(verbatim: hidden ? Localizer(locale: locale)("Records") : name))
                .toolbarTitleDisplayMode(.inline)
                .accessibilityIdentifier("native.category.part")
        }
    }
#endif
