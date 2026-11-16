#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewInsightSection: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(ShellState.self) private var shell
        @State private var creating = false
        var showsTitle = true
        /// Analytics marks the insight New until its page opens.
        var marksNew = false

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                if showsTitle {
                    HStack(spacing: 10) {
                        LumenBadge(symbol: "lightbulb")
                        Text.shell("Insight").font(.title3.weight(.semibold))
                    }
                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                }
                if let work = content?.value?.workInsight {
                    workCard(work)
                } else {
                    Text.shell("Compare a purchase price with your net earnings and paid hours.")
                        .foregroundStyle(OverviewColors.secondaryLabel)
                    Button {
                        creating = true
                    } label: {
                        Text.shell("Set up work equivalent")
                    }
                    .buttonStyle(.actionCapsule).disabled(content?.value == nil)
                    .accessibilityIdentifier("native.overview.insight.new").nativeWriteControl()
                }
            }
            .sheet(isPresented: $creating) { NativeOverviewWorkInsightEditor(original: nil) }
        }

        @ViewBuilder private func workCard(_ work: NativeOverviewWorkInsight) -> some View {
            NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .workInsight)) {
                VStack(alignment: .leading, spacing: 16) {
                    Label {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            if hidden { Text.shell("Work equivalent") } else { Text(verbatim: work.name) }
                            if marksNew { NativeInsightNewMark(.work, spaceID: ledger.spaceID.rawValue) }
                        }
                    } icon: {
                        Image(systemName: "laptopcomputer")
                    }
                    .font(.headline)
                    NativeOverviewWorkValues(work: work)
                    Text.shell("Open the insight").foregroundStyle(.tint).font(.headline)
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .background(.background, in: Capsule())
                        .accessibilityElement(children: .combine)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous))
                .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
            // The card is the link; a List would add a second chevron outside it.
            .navigationLinkIndicatorVisibility(.hidden)
            .accessibilityIdentifier("native.overview.insight.open")
            Button {
                shell.askAbout(start: nil)
            } label: {
                Text.shell("Ask about this")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityHint(Text.shell("Work equivalent"))
            .accessibilityIdentifier("native.overview.insight.ask")
        }
    }

    struct NativeOverviewWorkValues: View {
        let work: NativeOverviewWorkInsight
        /// The detail states the share of the net pay as its summary sentence; the Overview card keeps the line.
        var sentence = false
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var bodyPointSize: CGFloat = 17
        @ScaledMetric(relativeTo: .largeTitle) private var heroPointSize: CGFloat =
            VeyrandiTypography.specification(of: .hero).size ?? 34
        @ScaledMetric(relativeTo: .largeTitle) private var heroScale: CGFloat = 1
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        private var result: FinancialCalculationResult<FinancialEquivalent>? {
            guard let content, let read = ledger.financialRead,
                let today = NativeFinancialDay.from(referenceDate ?? Date()),
                (try? content.scope.require(read)) != nil
            else { return nil }
            return try? work.calculate(read: read, cutoff: today, rates: currency?.value?.activeRates ?? [])
        }

        private var shownHours: QuantizedDecimal? {
            try? result?.value?.workHours?.quantized(using: .init(scale: 2))
        }

        private var progress: Double? { NativeOverviewHoursFraction.value(of: result?.value?.incomePeriods) }
        private var incomeEquivalent: QuantizedDecimal? {
            try? result?.value?.incomePeriods?
                .multiplied(by: ExactRational(ExactDecimal("100"))).quantized(using: .init(scale: 2))
        }

        private var paidHours: String {
            work.paidHours.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...128)))
        }

        private func formatted(_ shown: QuantizedDecimal, spoken: Bool = false, percent: Bool = false) -> String {
            // The percent style places the sign for the locale; Russian keeps the narrow no-break space of DESIGN.md.
            let value =
                percent
                ? (shown.value.decimalValue / 100).formatted(.percent.locale(locale).precision(.fractionLength(0...2)))
                    .replacingOccurrences(of: "\u{00A0}%", with: "\u{202F}%")
                : shown.value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
            guard work.cost.currency != work.netPay.currency || shown.wasRounded else { return value }
            return spoken ? Localizer(locale: locale)("About \(value)") : "≈\u{00A0}" + value
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if hidden {
                    NativeOverviewHoursBar(fraction: nil, paidHours: paidHours)
                    if sentence {
                        NativeWorkSentence(name: work.name, cost: work.cost, share: nil)
                    } else {
                        Text.shell("Amounts are hidden")
                    }
                } else if let shown = shownHours {
                    hoursReadout(shown)
                    NativeOverviewHoursBar(fraction: progress, paidHours: paidHours)
                    if sentence {
                        NativeWorkSentence(
                            name: work.name, cost: work.cost,
                            share: incomeEquivalent.map { formatted($0, percent: true) })
                    } else if let incomeEquivalent {
                        let spoken = formatted(incomeEquivalent, spoken: true, percent: true)
                        Text.shell("\(formatted(incomeEquivalent, percent: true)) of your net pay")
                            .foregroundStyle(OverviewColors.secondaryLabel)
                            .accessibilityLabel(Text.shell("\(spoken) of your net pay"))
                    }
                } else {
                    NativeOverviewHoursBar(fraction: nil, paidHours: paidHours)
                    Text.shell("The work equivalent is incomplete. Check the inputs and exchange rates.")
                }
                NativeOverviewDateRange(period: work.period).font(.subheadline).foregroundStyle(
                    OverviewColors.secondaryLabel)
            }
        }
    }

    private extension NativeOverviewWorkValues {
        func hoursReadout(_ shown: QuantizedDecimal) -> some View {
            Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        hoursNumber(shown); hoursLabel
                    }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            hoursNumber(shown).fixedSize(horizontal: true, vertical: true)
                            hoursLabel.fixedSize(horizontal: true, vertical: true)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            hoursNumber(shown); hoursLabel
                        }
                    }
                }
            }
        }

        var hoursLabel: some View {
            Text.shell("Work hours").foregroundStyle(OverviewColors.secondaryLabel)
        }

        func hoursNumber(_ shown: QuantizedDecimal) -> some View {
            Text(verbatim: formatted(shown)).tracking(VeyrandiTypography.tracking(.hero, scale: heroScale))
                .font(VeyrandiTypography.font(.hero)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(min(1, bodyPointSize / heroPointSize))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(Text(verbatim: formatted(shown, spoken: true)))
                .accessibilityIdentifier("native.overview.insight.hours")
        }
    }

    struct NativeOverviewWorkInsightDetail: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var editing = false
        @State private var removing = false
        @State private var removalRevision: Revision?
        @State private var failed = false
        var body: some View {
            List {
                if let value = content?.value, let work = value.workInsight {
                    Section { NativeOverviewWorkValues(work: work, sentence: true) }
                    basis(work)
                    Button(role: .destructive) {
                        removalRevision = value.revision
                        removing = true
                    } label: {
                        Text.shell("Remove insight")
                    }
                    .accessibilityIdentifier("native.overview.insight.remove").nativeWriteControl()
                } else {
                    Text.shell("No saved work equivalent")
                }
                if failed { Text.shell("The change could not be saved. Try again.") }
            }
            .navigationTitle(Text.shell("Work equivalent"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        editing = true
                    } label: {
                        Text.shell(content?.value?.workInsight == nil ? "Add" : "Edit")
                    }
                    .disabled(content?.value == nil)
                    .accessibilityIdentifier("native.overview.insight.edit").nativeWriteControl()
                }
            }
            .sheet(isPresented: $editing) { NativeOverviewWorkInsightEditor(original: content?.value?.workInsight) }
            .confirmationDialog(Text.shell("Remove this insight?"), isPresented: $removing) {
                Button(role: .destructive) {
                    Task {
                        guard let removalRevision else { failed = true; return }
                        if await content?.saveWorkInsight(nil, expectedRevision: removalRevision) == true {
                            dismiss()
                        } else {
                            failed = true
                        }
                    }
                } label: {
                    Text.shell("Remove insight")
                }
            }
            .accessibilityIdentifier("native.overview.insight.detail")
        }
        private func basis(_ work: NativeOverviewWorkInsight) -> some View {
            Section {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(work.cost))
                    } label: {
                        Text.shell("Purchase price")
                    }
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(work.netPay))
                    } label: {
                        Text.shell("Net earnings")
                    }
                    LabeledContent {
                        Text(
                            work.paidHours.decimalValue,
                            format: .number.locale(locale).precision(.fractionLength(0...128)))
                    } label: {
                        Text.shell("Paid hours")
                    }
                }
                NativeOverviewDateRange(period: work.period)
                Text.shell("Work hours equal purchase price divided by net earnings, multiplied by paid hours.")
                    .font(.footnote).foregroundStyle(OverviewColors.secondaryLabel)
                Text.shell("Based on your supplied net earnings and paid hours.")
                    .font(.footnote).foregroundStyle(OverviewColors.secondaryLabel)
                Text.shell("These personal inputs do not record income or a purchase.")
                    .font(.footnote).foregroundStyle(OverviewColors.secondaryLabel)
            } header: {
                Text.shell("Calculation basis")
            }
        }
    }
#endif
