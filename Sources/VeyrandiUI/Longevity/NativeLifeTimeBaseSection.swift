#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLifeTimeBaseSection: View {
        let session: NativeLongevitySession
        let today: FinancialDate?
        let age: Int
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var base: Binding<LifeTimeBase> {
            Binding(get: { session.model.base }, set: { value in Task { await session.setBase(value) } })
        }

        var body: some View {
            let result = session.denominator(on: today)
            Section {
                LumenPicker(selection: base) {
                    Text.shell("All hours").tag(LifeTimeBase.allHours)
                    Group {
                        Text.shell("Waking hours").tag(LifeTimeBase.wakingHours)
                        Text.shell("Free hours").tag(LifeTimeBase.freeHours)
                    }
                    .disabled(result == .failure(.ageBelowSurvey))
                } label: {
                    Text.shell("Count the share in")
                }
                .accessibilityIdentifier("native.longevity.base")
                rows(result)
            } footer: {
                if case .success(let denominator) = result, let table = denominator.table {
                    Text(verbatim: source(denominator, table: table))
                        .accessibilityIdentifier("native.longevity.base.source")
                }
            }
            .task(id: session.model.base == .wakingHours ? session.model.profile : nil) { await session.loadSleep() }
        }

        @ViewBuilder
        private func rows(_ result: Result<LifeTimeDenominator, TimeUseGap>?) -> some View {
            switch result {
            case .failure(let gap):
                Group {
                    switch gap {
                    case .ageBelowSurvey:
                        Text.shell("Not available: The survey starts at age 15. The share uses all hours.")
                    case .noTable:
                        Text.shell("Not available: No survey covers this country. The share uses all hours.")
                    }
                }
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.longevity.base.unavailable")
            case .success(let denominator) where denominator.base != .allHours:
                if !hidden {
                    LabeledContent {
                        Text(verbatim: hours(denominator.minutesPerDay(at: age))).monospacedDigit()
                    } label: {
                        Text.shell("Hours a day at your age")
                    }
                    .accessibilityIdentifier("native.longevity.base.hours")
                }
                if denominator.base == .wakingHours, session.canReadSleep, !session.sleepRequested {
                    Button {
                        Task { await session.requestSleep() }
                    } label: {
                        Text.shell("Use my sleep from Apple Health")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.longevity.base.health")
                }
            default:
                EmptyView()
            }
        }

        private func hours(_ minutes: Int) -> String {
            Measurement(value: Double(minutes) / 60, unit: UnitDuration.hours).formatted(
                .measurement(width: .abbreviated, numberFormatStyle: .number.precision(.fractionLength(0...1)))
                    .locale(locale))
        }

        private func source(_ denominator: LifeTimeDenominator, table: TimeUseTable) -> String {
            let text = Localizer(locale: locale)
            var lines: [String] = []
            if denominator.personalSleepMinutes != nil {
                lines.append(text("life.timeUse.health"))
            } else if let count = table.count {
                lines.append(text("life.timeUse.estimate \(count) \(table.wave)"))
            } else {
                let place = text.country(table.country)
                switch (table.dataset, table.choice) {
                case ("ATUS", .female): lines.append(text("life.timeUse.atus.female \(table.wave) \(place)"))
                case ("ATUS", .male): lines.append(text("life.timeUse.atus.male \(table.wave) \(place)"))
                case ("ATUS", .combined): lines.append(text("life.timeUse.atus.combined \(table.wave) \(place)"))
                case (_, .female): lines.append(text("life.timeUse.eurostat.female \(table.wave) \(place)"))
                case (_, .male): lines.append(text("life.timeUse.eurostat.male \(table.wave) \(place)"))
                case (_, .combined): lines.append(text("life.timeUse.eurostat.combined \(table.wave) \(place)"))
                }
            }
            if denominator.base == .freeHours { lines.append(text("life.timeUse.leisure")) }
            return lines.joinedSentences()
        }
    }
#endif
