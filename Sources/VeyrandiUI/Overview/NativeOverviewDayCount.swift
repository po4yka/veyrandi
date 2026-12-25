#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewDayCount: View {
        let now: Date
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale

        var body: some View {
            if let longevity, let count = longevity.model.count,
                let days = longevity.model.remainingDays(now: now)
            {
                let text = Localizer(locale: locale)
                let figure = text.dayCount(days)
                let range = text("life.yearRange \(count.lowYears) \(count.highYears)")
                let caption = text.groupRange(count)
                NavigationLink {
                    NativeLongevityPage(session: longevity)
                } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        Text.shell("Life-time estimate").font(Font.allo(.body, weight: .medium)).frame(minHeight: 44)
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline) {
                                rangeText(range)
                                Spacer(minLength: 12)
                                countText(figure.shown)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                rangeText(range)
                                countText(figure.shown)
                            }
                        }
                        LumenRangeBand(low: count.lowYears, mark: count.medianYears, high: count.highYears)
                        Text(verbatim: caption).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(
                    Text(
                        verbatim: [text("Life-time estimate"), figure.spoken, text.countRange(count)].joined(
                            separator: ". "))
                )
                .accessibilityIdentifier("native.overview.dayCount")
            }
        }

        private func rangeText(_ value: String) -> some View {
            Text(verbatim: value).font(VeyrandiTypography.font(.summaryCard)).monospacedDigit()
        }

        private func countText(_ value: String) -> some View {
            Text(verbatim: value).font(Font.allo(.body)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
        }
    }

    struct NativeOverviewDayCountOffer: ViewModifier {
        let now: Date
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.nativeOverviewContentSession) private var content

        private var pending: Bool {
            guard let longevity, let content, content.value != nil, !content.isLoading, !content.isSaving else {
                return false
            }
            return longevity.model.storage == .loaded && longevity.model.count != nil
                && !longevity.model.record.overviewOffered
        }

        func body(content view: Content) -> some View {
            view.onChange(of: pending, initial: true) { if pending { Task { await offer() } } }
        }

        private func offer() async {
            guard pending, let longevity, let content, let state = content.value else { return }
            let blocks = NativeLongevityOverview.withFirstEstimate(state.blocks, available: true, offered: false)
            if let blocks {
                guard
                    await content.saveLayout(
                        blocks: blocks, mode: state.cashFlowMode, expectedRevision: state.revision)
                else { return }
            }
            await longevity.markOverviewOffered()
        }
    }
#endif
