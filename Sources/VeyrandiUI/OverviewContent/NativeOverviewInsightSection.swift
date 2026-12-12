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
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var creating = false
        private var enabledInk: AnyShapeStyle {
            content?.value == nil ? AnyShapeStyle(Lumen.secondaryInk) : AnyShapeStyle(ShellTint.ink(for: palette))
        }
        private var buttonShape: ButtonBorderShape {
            textSize.isAccessibilitySize ? .roundedRectangle(radius: Lumen.innerRadius) : .capsule
        }
        var showsTitle = true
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
                if content?.value?.workInsight != nil {
                    workCard(state)
                } else {
                    LumenInsightSegments(fraction: nil)
                    Button {
                        creating = true
                    } label: {
                        Text.shell("Set up work equivalent").foregroundStyle(enabledInk)
                    }
                    .buttonStyle(.borderedProminent).buttonBorderShape(buttonShape)
                    .disabled(content?.value == nil)
                    .accessibilityIdentifier("native.overview.insight.new").nativeWriteControl()
                }
            }
            .sheet(isPresented: $creating) { NativeOverviewWorkInsightEditor(original: nil, now: ledger.now()) }
        }

        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOwnLifeSession) private var own
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        private var state: NativeWorkComparisonState {
            NativeWorkComparisonState(
                content: content, life: life, own: own, ledger: ledger,
                rates: currency?.value?.activeRates ?? [], referenceDate: referenceDate)
        }

        @ViewBuilder private func workCard(_ state: NativeWorkComparisonState) -> some View {
            VStack(alignment: .leading, spacing: 0) {
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .workInsight)) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Group {
                                if hidden || state.resolved?.name.isEmpty != false {
                                    Text.shell("Work equivalent")
                                } else {
                                    Text(verbatim: state.resolved?.name ?? "")
                                }
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            if marksNew { NativeInsightNewMark(.work, spaceID: ledger.spaceID.rawValue) }
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Lumen.secondaryInk)
                        NativeOverviewWorkValues(state: state)
                        openRow
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .foregroundStyle(.primary)
                    .contentShape(.rect)
                }
                .buttonStyle(.lumenPress)
                .navigationLinkIndicatorVisibility(.hidden)
                .accessibilityIdentifier("native.overview.insight.open")
                Divider().padding(.top, 16)
                askButton(state)
            }
        }

        private var openRow: some View {
            Text.shell("Open the insight")
                .font(.body.weight(.medium))
                .foregroundStyle(contrast == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(.tint))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .frame(minHeight: 44)
                .background(
                    ShellTint.color(for: palette).opacity(contrast == .increased ? 0.24 : 0.14),
                    in: buttonShapeFill
                )
                .accessibilityElement(children: .combine)
        }

        private var buttonShapeFill: AnyShape {
            textSize.isAccessibilitySize
                ? AnyShape(RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous)) : AnyShape(Capsule())
        }

        private func askButton(_ state: NativeWorkComparisonState) -> some View {
            Button {
                if let work = state.inputs, let read = ledger.financialRead,
                    let today = ledger.financialDay(referenceDate),
                    let reporting = currency?.value?.reportingCurrency ?? state.resolved?.cost.currency
                {
                    shell.askAbout(
                        .init(
                            work: work, read: read, cutoff: today, currency: reporting,
                            rates: currency?.value?.activeRates ?? []))
                }
            } label: {
                Text.shell("Ask about this")
                    .font(.body.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .disabled(
                state.inputs == nil || (currency?.value?.reportingCurrency ?? state.resolved?.cost.currency) == nil
            )
            .accessibilityHint(Text.shell("Work equivalent"))
            .accessibilityIdentifier("native.overview.insight.ask")
        }
    }

    struct NativeOverviewWorkValues: View {
        let state: NativeWorkComparisonState
        var sentence = false
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var bodyPointSize: CGFloat = 17
        @ScaledMetric(relativeTo: .largeTitle) private var heroPointSize: CGFloat =
            VeyrandiTypography.specification(of: .hero).size ?? 34
        @ScaledMetric(relativeTo: .largeTitle) private var heroScale: CGFloat = 1
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var progress: Double? { NativeOverviewHoursFraction.value(of: state.result?.incomePeriods) }
        private var incomeEquivalent: QuantizedDecimal? {
            state.result?.incomePeriods?.percentIfRepresentable(scale: 2)
        }
        private var gross: Bool { state.resolved?.pay == .gross }
        private var name: String {
            let name = state.resolved?.name ?? ""
            return name.isEmpty ? Localizer(locale: locale)("this purchase") : name
        }

        private var paidHours: String {
            guard let hours = state.resolved?.paidHours?.quantizedIfRepresentable(scale: 2) else { return "" }
            let text = hours.value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
            return hours.wasRounded ? "≈\u{00A0}" + text : text
        }

        private func formatted(_ shown: QuantizedDecimal, spoken: Bool = false, percent: Bool = false) -> String {
            let value =
                percent
                ? (shown.value.decimalValue / 100).formatted(.percent.locale(locale).precision(.fractionLength(0...2)))
                    .replacingOccurrences(of: "\u{00A0}%", with: "\u{202F}%")
                : shown.value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
            guard state.isApproximate || shown.wasRounded else { return value }
            return spoken ? Localizer(locale: locale)("About \(value)") : "≈\u{00A0}" + value
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if hidden {
                    NativeOverviewHoursBar(fraction: nil, paidHours: paidHours)
                    if sentence, let resolved = state.resolved {
                        NativeWorkSentence(name: name, cost: resolved.cost, share: nil)
                    } else {
                        Text.shell("Amounts are hidden")
                    }
                } else if let shown = state.hours, let resolved = state.resolved {
                    if sentence {
                        hoursReadout(shown)
                        NativeOverviewHoursBar(fraction: progress, paidHours: paidHours)
                        NativeWorkSentence(
                            name: name, cost: resolved.cost,
                            share: incomeEquivalent.map { formatted($0, percent: true) }, gross: gross)
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            hoursReadout(shown)
                            if let incomeEquivalent { shareLine(incomeEquivalent) }
                        }
                        NativeOverviewHoursBar(fraction: progress, paidHours: paidHours)
                    }
                } else if let gap = state.gap {
                    NativeOverviewHoursBar(fraction: nil, paidHours: paidHours)
                    Text.shell(NativeWorkComparisonState.text(gap))
                        .accessibilityIdentifier("native.overview.insight.gap")
                } else {
                    NativeOverviewHoursBar(fraction: nil, paidHours: paidHours)
                    Text.shell("The work equivalent is incomplete. Check the inputs and exchange rates.")
                }
                if let period = state.inputs?.period {
                    NativeOverviewDateRange(period: period).font(sentence ? .subheadline : .caption)
                        .foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }

        private func shareLine(_ incomeEquivalent: QuantizedDecimal) -> some View {
            let shown = formatted(incomeEquivalent, percent: true)
            let spoken = formatted(incomeEquivalent, spoken: true, percent: true)
            return Text(
                LumenPhrase.styled(
                    gross ? "\(shown) of your gross pay" : "\(shown) of your net pay", value: shown, locale: locale,
                    base: LumenPhrase.attributes(.body, OverviewColors.secondaryLabel),
                    lead: LumenPhrase.attributes(.body.weight(.semibold).monospacedDigit(), .primary))
            )
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(
                gross ? Text.shell("\(spoken) of your gross pay") : Text.shell("\(spoken) of your net pay"))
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
            let hint = NativeChartValue.plotted(shown.value)
            return Text(verbatim: formatted(shown)).tracking(VeyrandiTypography.tracking(.hero, scale: heroScale))
                .font(VeyrandiTypography.font(.hero)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(min(1, bodyPointSize / heroPointSize))
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(reduceMotion ? .opacity : .numericText(value: hint))
                .animation(reduceMotion ? Motion.fade : Motion.settle(), value: hint)
                .accessibilityLabel(Text(verbatim: formatted(shown, spoken: true)))
                .accessibilityIdentifier("native.overview.insight.hours")
        }
    }
#endif
