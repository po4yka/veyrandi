#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativePatternThreads: View {
        private static let short = 5

        let groups: [NativePatternGroup]
        @State private var board: NativePatternBoard
        @State private var expanded = false
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        init(groups: [NativePatternGroup]) {
            self.groups = groups
            _board = State(initialValue: NativePatternBoard(groups))
        }

        var body: some View {
            if !groups.isEmpty {
                Section {
                    if let lead = NativePatternBoard.leading(groups) {
                        NavigationLink {
                            NativeOverviewSourceRecords(eventIDs: Set(lead.records), title: "Answered purchases")
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                lead.key.label(locale: locale).font(Font.allo(.title2, weight: .medium))
                                Text.shell("\(lead.notWorthIt) of \(lead.answered) purchases were marked not worth it")
                                    .foregroundStyle(Lumen.secondaryInk)
                            }
                            .contentTransition(.opacity)
                        }
                        .accessibilityIdentifier("native.purchases.patterns.insight")
                        .lumenOpenRows()
                    }
                    dimensions.lumenOpenRows()
                }
            }
            Section {
                ForEach(shown) { row in
                    NativePatternThreadRow(group: row.group)
                        .accessibilityIdentifier("native.purchases.patterns.group.\(row.id)")
                        .lumenRowID(row.id)
                }
                if shown.count < rows.count {
                    Button {
                        withAnimation(motion) { expanded = true }
                    } label: {
                        Text.shell("Show all")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.purchases.patterns.all")
                }
            } header: {
                if !groups.isEmpty {
                    HStack(spacing: 8) {
                        NativeAnswerLoopKey()
                        Text.shell("Not worth it")
                    }
                }
            } footer: {
                if !groups.isEmpty { Text.shell("A rate shows from 5 answers. A deleted record leaves every group.") }
            }
        }

        private var rows: [NativePatternBoard.Row] { board.rows(groups) }

        private var shown: [NativePatternBoard.Row] {
            expanded || !board.dimension.isRanked ? rows : Array(rows.prefix(Self.short))
        }

        private var motion: Animation? { reduceMotion ? nil : Motion.settle(Motion.long) }

        private var dimensions: some View {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(NativePatternDimension.allCases, id: \.self) { dimension in
                        Toggle(isOn: chosen(dimension)) { Text.shell(dimension.title) }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("native.purchases.patterns.by.\(dimension)")
                    }
                }
                .toggleStyle(.button).buttonBorderShape(.capsule)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }

        private func chosen(_ dimension: NativePatternDimension) -> Binding<Bool> {
            Binding(
                get: { board.dimension == dimension },
                set: { _ in
                    withAnimation(motion) {
                        expanded = false
                        board.turn(to: dimension, in: groups)
                    }
                })
        }
    }

    private struct NativePatternThreadRow: View {
        let group: NativePatternGroup?
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            NavigationLink {
                NativeOverviewSourceRecords(eventIDs: Set(group?.records ?? []), title: "Answered purchases")
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    heading.contentTransition(.opacity)
                    NativeAnswerThread(answered: group?.answered ?? 0, marked: group?.notWorthIt ?? 0)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(name ?? answers)
                .accessibilityValue(spoken)
                .accessibilityCustomContent(
                    AccessibilityCustomContentKey(Text.shell("Not worth it"), id: "marked"), marked, importance: .high)
            }
            .navigationLinkIndicatorVisibility(group == nil ? .hidden : .automatic)
            .allowsHitTesting(group != nil)
            .accessibilityRespondsToUserInteraction(group != nil)
            .accessibilityRemoveTraits(group == nil ? .isButton : [])
        }

        private var name: Text? { group?.key.label(locale: locale) }
        private var answers: Text { Text.shell("Answers: \(group?.answered ?? 0) of 5") }

        private var spoken: Text {
            guard let group else { return Text(verbatim: "") }
            guard let percent = group.percent else { return answers }
            return Text.shell("Not worth it: \(group.notWorthIt) of \(group.answered) (\(percent)%)")
        }

        private var marked: Text? {
            guard let group, group.percent == nil else { return nil }
            return Text(group.notWorthIt, format: .number)
        }

        private var heading: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return layout {
                if let name {
                    name.foregroundStyle(.primary)
                    if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                }
                figure.monospacedDigit()
            }
        }

        @ViewBuilder private var figure: some View {
            if let group, let percent = group.percent {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text.shell("\(group.notWorthIt.formatted()) of \(group.answered.formatted())")
                        .foregroundStyle(Lumen.secondaryInk)
                    Text(percent, format: .percent).fontWeight(.medium)
                }
            } else {
                answers.foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    extension NativePatternDimension {
        fileprivate var title: LocalizedStringKey {
            switch self {
            case .category: "Category"
            case .payee: "Payee"
            case .weekday: "Weekday"
            case .timeOfDay: "Time of day"
            case .income: "After income"
            }
        }
    }

    extension NativePatternKey {
        @MainActor fileprivate func label(locale: Locale) -> Text {
            switch self {
            case .category(let name?), .payee(let name?): Text(verbatim: name)
            case .category(nil): Text.shell("No category")
            case .payee(nil): Text.shell("No payee")
            case .weekday(let index): Text(verbatim: Self.weekday(index, locale: locale))
            case .timeBand(let band):
                Text(verbatim: ["06:00–12:00", "12:00–18:00", "18:00–22:00", "22:00–06:00"][band])
            case .noTime: Text.shell("No time")
            case .afterIncome(0): Text.shell("0–2 days after income")
            case .afterIncome(1): Text.shell("3–7 days after income")
            case .afterIncome: Text.shell("8 or more days after income")
            case .noIncome: Text.shell("No income before")
            }
        }

        private static func weekday(_ index: Int, locale: Locale) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            return calendar.standaloneWeekdaySymbols[(index + 1) % 7]
        }
    }
#endif
