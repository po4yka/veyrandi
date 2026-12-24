#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeIndependenceLead: View {
        let preview: NativeIndependencePreview
        let delay: NativeCheckLine<NativeIndependenceDelay>?
        let missing: String.LocalizationValue?
        let currency: Currency?
        let drawsPlot: Bool
        @State private var scene: NativeIndependenceScene?
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.displayScale) private var displayScale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var time: String? {
            guard case .success(let scenario) = preview.scenario else { return nil }
            return Localizer(locale: locale).scenarioYears(scenario.years)
        }

        private var target: String? { preview.target.flatMap(whole) }

        private var left: String? {
            guard let target = preview.target.map(NativeIndependenceText.units), let savings = preview.inputs?.savings,
                savings < target
            else { return nil }
            return whole(target - savings)
        }

        private var trial: String? {
            guard case .value(let value) = delay, value.delay.years > 0 else { return nil }
            let text = Localizer(locale: locale)
            guard value.delay.years * 365.25 >= 1 else { return text("With this cost: less than a day later") }
            let years = text.scenarioYears(value.delay.years)
            guard let raised = preview.raised.flatMap(whole), raised != target else {
                return text("With this cost: \(years) later")
            }
            return text("With this cost: \(years) later, target \(raised)")
        }

        private var ink: NativeIndependenceInk {
            let colors = OverviewColors(palette: palette)
            return NativeIndependenceInk(
                line: colors.ink, neutral: colors.neutral,
                stripes: NativePlannedStripes.paint(
                    color: colors.ink.opacity(NativeChartStyle.plannedStripeOpacity), colorScheme: scheme,
                    displayScale: displayScale))
        }

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        timeFact
                        noteLine
                    }
                    if let target { fact("Target", target, id: "target") }
                    leftFact()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    facts.padding(.horizontal, Lumen.pageMargin)
                    noteLine.padding(.horizontal, Lumen.pageMargin)
                    if !drawsPlot {
                        if let target { NativeIndependenceTarget(value: target).padding(.horizontal, Lumen.pageMargin) }
                    } else if let scene {
                        plot(scene)
                    }
                }
                .animation(nil, value: drawsPlot)
                .animation(reduceMotion ? nil : Motion.settle(), value: delay == nil && missing == nil)
                .onChange(of: preview, initial: true) {
                    let next = NativeIndependenceScene(preview, after: scene)
                    withAnimation(scene == nil || reduceMotion ? nil : Motion.settle(Motion.long)) { scene = next }
                }
            }
        }

        @ViewBuilder private var facts: some View {
            if preview.scenario?.gap == nil {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 16) {
                        timeFact
                        Spacer(minLength: 0)
                        leftFact(.trailing)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        timeFact
                        leftFact()
                    }
                }
            } else {
                HStack(alignment: .top, spacing: 16) {
                    timeFact.frame(maxWidth: .infinity, alignment: .leading)
                    leftFact(.trailing)
                }
            }
        }

        private var timeFact: some View {
            VStack(alignment: .leading, spacing: 4) {
                title("Time to target")
                if case .failure(let gap) = preview.scenario {
                    NativeIndependenceText.gap(.independence(gap)).font(Font.allo(.body))
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    rolling(time ?? Localizer(locale: locale)("Not set"))
                        .font(Font.allo(.largeTitle, weight: .medium))
                        .foregroundStyle(time == nil ? Lumen.secondaryInk : Color.primary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(
                preview.scenario?.gap == nil ? "native.independence.time" : "native.independence.unavailable")
        }

        @ViewBuilder private var noteLine: some View {
            if let delay {
                note(
                    trial.map { Text(verbatim: $0) } ?? NativeIndependenceText.line(delay, locale: locale), id: "delay")
            } else if let missing {
                let text = Localizer(locale: locale)
                note(Text(verbatim: text("Missing: \(text(missing))")), id: "missing")
            }
        }

        private func note(_ text: Text, id: String) -> some View {
            text.font(Font.allo(.subheadline)).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("native.independence.\(id)")
                .transition(.opacity)
        }

        @ViewBuilder private func leftFact(_ alignment: HorizontalAlignment = .leading) -> some View {
            if let left { fact("Left", left, id: "left", alignment: alignment) }
        }

        private func fact(
            _ key: LocalizedStringKey, _ value: String, id: String, alignment: HorizontalAlignment = .leading
        ) -> some View {
            VStack(alignment: alignment, spacing: 4) {
                title(key)
                rolling(value).font(Font.allo(.body, weight: .medium))
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.independence.\(id)")
        }

        private func title(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private func rolling(_ value: String) -> some View {
            Text(verbatim: value).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.7)
                .contentTransition(reduceMotion ? .identity : .numericText())
                .animation(reduceMotion ? nil : Motion.settle(), value: value)
        }

        private func plot(_ scene: NativeIndependenceScene) -> some View {
            NativeIndependencePlot(scene: scene, target: target, ink: ink, locale: locale)
                .background {
                    if let currency, scene.known > 0 {
                        Color.clear
                            .accessibilityElement()
                            .accessibilityLabel(Text.shell("Financial independence"))
                            .accessibilityAddTraits(.isImage)
                            .accessibilityChartDescriptor(
                                NativeIndependenceDescriptor(
                                    scene: scene, trial: trial, currency: currency, locale: locale))
                    }
                }
        }

        private func whole(_ amount: Double) -> String? {
            currency.flatMap { NativeIndependenceText.whole(amount, currency: $0, locale: locale) }
        }
    }

    extension Result {
        fileprivate var gap: Failure? {
            guard case .failure(let gap) = self else { return nil }
            return gap
        }
    }
#endif
