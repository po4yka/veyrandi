#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct StepperPreviewHost: View {
        let periods: [BudgetPeriod]
        let bounds: NativeBudgetPace.Bounds?
        let currentID: EntityID<BudgetPeriod>?
        @State private var selection: EntityID<BudgetPeriod>

        init(
            periods: [BudgetPeriod], bounds: NativeBudgetPace.Bounds?, currentID: EntityID<BudgetPeriod>?,
            selected: Int
        ) {
            self.periods = periods
            self.bounds = bounds
            self.currentID = currentID
            _selection = State(initialValue: periods[selected].id)
        }

        var body: some View {
            List {
                Section {
                    NativeBudgetPeriodStepper(
                        periods: periods, selection: $selection, bounds: bounds, currentID: currentID)
                } header: {
                    Text.shell("Cumulative spending")
                }
            }
        }
    }

    private struct StepperPreviewData {
        let periods: [BudgetPeriod]
        let bounds: NativeBudgetPace.Bounds?
        let currentID: EntityID<BudgetPeriod>?

        init(latest: (month: Int, day: Int)?) {
            guard let plan = NativeBudgetPreviewFixture.plan(),
                let today = try? NativeBudgetPreviewFixture.day(11, 10),
                let earliest = try? NativeBudgetPreviewFixture.day(9, 2)
            else {
                periods = []
                bounds = nil
                currentID = nil
                return
            }
            let last = latest.flatMap { try? NativeBudgetPreviewFixture.day($0.month, $0.day) }
            periods = plan.periods
            bounds = NativeBudgetPace.bounds(in: plan, earliest: earliest, latest: last, today: today)
            currentID = NativeBudgetPace.currentPeriod(in: plan, today: today)?.id
        }
    }

    private struct StepperPreview: View {
        let latest: (month: Int, day: Int)?
        let selected: Int
        var withBounds = true

        var body: some View {
            let data = StepperPreviewData(latest: latest)
            if data.periods.indices.contains(selected) {
                StepperPreviewHost(
                    periods: data.periods, bounds: withBounds ? data.bounds : nil, currentID: data.currentID,
                    selected: selected)
            } else {
                Text(verbatim: "The preview data could not be built.")
            }
        }
    }

    #Preview("Both steps on") {
        StepperPreview(latest: (12, 5), selected: 1)
    }

    #Preview("Earliest period") {
        StepperPreview(latest: (12, 5), selected: 0)
    }

    #Preview("Current period, no later record") {
        StepperPreview(latest: nil, selected: 2)
    }

    #Preview("Latest period with a record") {
        StepperPreview(latest: (12, 5), selected: 3)
    }

    #Preview("Without bounds") {
        StepperPreview(latest: (12, 5), selected: 1, withBounds: false)
    }

    #Preview("Russian") {
        StepperPreview(latest: (12, 5), selected: 1).environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        StepperPreview(latest: (12, 5), selected: 1).environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 200)) {
        StepperPreview(latest: (12, 5), selected: 1)
    }
#endif
