#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativeOverviewCategoryKey: Hashable {
        case category(EntityID<VeyrandiCore.Category>)
        case uncategorized
        case other
    }

    extension NativeOverviewCategory {
        var selectionKey: NativeOverviewCategoryKey {
            if let categoryID { return .category(categoryID) }
            return isOther ? .other : .uncategorized
        }

        func displayName(_ locale: Locale) -> String {
            name ?? Localizer(locale: locale)(isOther ? "Other" : "Uncategorized")
        }

        var fraction: Double {
            percent.map(NativeChartValue.fraction(percent:)) ?? 0
        }

        func hours(
            in life: [EntityID<VeyrandiCore.Category>?: ExactRational], among grouped: [NativeOverviewCategory]
        ) -> ExactRational? {
            guard isOther else { return life[categoryID] }
            let named = Set(grouped.filter { !$0.isOther }.map(\.categoryID))
            let rest = life.filter { !named.contains($0.key) }.values
            guard !rest.isEmpty else { return nil }
            return rest.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, $1) }
        }
    }

    extension FigureRenderer {
        typealias Ranked = [(category: NativeOverviewCategory, time: FigureTime)]

        func breakdown(
            _ categories: [NativeOverviewCategory], life: [EntityID<VeyrandiCore.Category>?: ExactRational]
        ) -> (categories: Ranked, groups: Ranked)? {
            guard let all = self.ranked(categories, hours: categories.map { $0.hours(in: life, among: []) }),
                let groups = NativeOverviewProjection.chartCategoriesIfAvailable(all.map(\.category)),
                let rankedGroups = self.ranked(groups, hours: groups.map { $0.hours(in: life, among: groups) })
            else { return nil }
            return (all, rankedGroups)
        }
    }

    struct NativeOverviewCategoryBreakdown: View {
        let categories: [NativeOverviewCategory]
        var fullList = false
        let figures: FigureRenderer
        let route: (NativeOverviewCategory) -> ShellRoute
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var markWidth: CGFloat = 24
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var selection: NativeOverviewCategoryKey?
        @State private var sweep = 0
        @Namespace private var plate
        private let grouped: [NativeOverviewCategory]
        private let times: [NativeOverviewCategoryKey: FigureTime]?

        init(
            categories: [NativeOverviewCategory], fullList: Bool = false,
            life: [EntityID<VeyrandiCore.Category>?: ExactRational]?, figures: FigureRenderer,
            route: @escaping (NativeOverviewCategory) -> ShellRoute
        ) {
            self.fullList = fullList
            self.figures = figures
            self.route = route
            if let life, let ranked = figures.breakdown(categories, life: life) {
                self.categories = ranked.categories.map(\.category)
                grouped = ranked.groups.map(\.category)
                times = Dictionary(
                    (ranked.categories + ranked.groups).map { ($0.category.selectionKey, $0.time) },
                    uniquingKeysWith: { first, _ in first })
            } else {
                self.categories = categories
                grouped = NativeOverviewProjection.chartCategoriesIfAvailable(categories) ?? []
                times = nil
            }
        }

        private var visible: [NativeOverviewCategory] {
            fullList ? categories : (grouped.isEmpty ? Array(categories.prefix(4)) : grouped)
        }

        private var selected: NativeOverviewCategory? {
            guard let selection else { return nil }
            return visible.first { $0.selectionKey == selection } ?? grouped.first { $0.selectionKey == selection }
        }

        private var stripSelection: Binding<NativeOverviewCategoryKey?> {
            Binding {
                guard let selection else { return nil }
                return grouped.contains { $0.selectionKey == selection } ? selection : .other
            } set: { key in
                withAnimation(reduceMotion ? Motion.fade : Motion.select) { selection = key }
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 14) {
                if categories.count > 1 {
                    VStack(alignment: .leading, spacing: 4) {
                        if !hidden { readout }
                        LumenCategoryStrip(
                            parts: hidden ? [] : stripParts, selection: hidden ? .constant(nil) : stripSelection,
                            sweep: sweep
                        ) { key, width in
                            if !hidden, let part = grouped.first(where: { $0.selectionKey == key }) {
                                NativeOverviewShareStrip.label(part, width: width, locale: locale)
                            }
                        }
                        .onScrollVisibilityChange(threshold: 0.01) { visible in
                            guard visible, sweep == 0, !reduceMotion, !hidden else { return }
                            sweep = 1
                        }
                    }
                }
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                } else {
                    if categories.isEmpty {
                        Text.shell("No spending in this period").foregroundStyle(Lumen.secondaryInk)
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(visible.enumerated()), id: \.element.selectionKey) { index, category in
                            if index > 0 {
                                Divider().padding(.leading, textSize.isAccessibilitySize ? 0 : markWidth + 12)
                                    .opacity(
                                        selection == category.selectionKey
                                            || selection == visible[index - 1].selectionKey ? 0 : 1)
                            }
                            row(category, index: index)
                        }
                    }
                }
            }
            .onChange(of: categories) {
                if selection != nil, selected == nil { selection = nil }
            }
            .onChange(of: hidden) { if hidden { selection = nil } }
        }

        private var stripParts: [LumenStripPart<NativeOverviewCategoryKey>] {
            guard grouped.allSatisfy({ $0.percent != nil }) else { return [] }
            return grouped.map {
                LumenStripPart(key: $0.selectionKey, fraction: $0.fraction, color: OverviewColors.category($0))
            }
        }

        @ViewBuilder private var readout: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            ZStack(alignment: .leading) {
                if let selected, !visible.contains(where: { $0.selectionKey == selected.selectionKey }) {
                    layout {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Circle().fill(OverviewColors.category(selected)).frame(width: 8, height: 8)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                            Text(verbatim: selected.displayName(locale))
                                .font(Font.allo(.subheadline, weight: .medium))
                                .fixedSize(horizontal: false, vertical: true)
                            if !textSize.isAccessibilitySize { percent(selected) }
                        }
                        if textSize.isAccessibilitySize { percent(selected) }
                        if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                        figure(selected)
                    }
                    .transition(.opacity)
                    .accessibilityHidden(true)
                } else {
                    Text.shell("Share of recorded expense").font(Font.allo(.subheadline)).foregroundStyle(
                        Lumen.secondaryInk
                    )
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
            .animation(Motion.fade, value: selection)
        }
    }

    extension NativeOverviewCategoryBreakdown {
        private func percent(_ category: NativeOverviewCategory) -> some View {
            Text(verbatim: OverviewPresentation.percentage(category.percent, locale: locale))
                .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                .fixedSize()
                .contentTransition(.numericText())
        }

        private func amount(_ category: NativeOverviewCategory) -> Money? {
            category.complete ? OverviewPresentation.money(category.amount) : nil
        }

        private func row(_ category: NativeOverviewCategory, index: Int) -> some View {
            let isSelected = selection == category.selectionKey
            return Button {
                shell.open(route(category))
            } label: {
                categoryRow(category, index: index)
                    .padding(.horizontal, 8)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous)
                                .fill(OverviewColors.category(category).opacity(0.12))
                                .matchedGeometryEffect(id: "selection", in: plate)
                        }
                    }
                    .padding(.horizontal, -8)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("native.categories.recordLink.\(index)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }

        private func categoryRow(_ category: NativeOverviewCategory, index: Int) -> some View {
            let large = textSize.isAccessibilitySize
            let name = category.displayName(locale)
            let percent = OverviewPresentation.percentage(category.percent, locale: locale)
            let layout =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
            return layout {
                NativeEntityMark(identity: category.identity)
                VStack(alignment: .leading, spacing: 7) {
                    let figures =
                        large
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                        : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
                    figures {
                        Text(verbatim: name).font(Font.allo(.body, weight: .medium)).foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        if !large { Spacer(minLength: 8) }
                        figure(category)
                    }
                    if categories.count > 1 {
                        let share =
                            large
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                            : AnyLayout(HStackLayout(spacing: 12))
                        share {
                            LumenCategoryBar(
                                fraction: category.fraction, color: OverviewColors.category(category),
                                faded: selection != nil && selection != category.selectionKey,
                                delay: Double(min(index, 5)) * 0.05, sweep: sweep)
                            Text(verbatim: large ? percent : widestPercent)
                                .hidden()
                                .overlay(alignment: .trailing) { Text(verbatim: percent).fixedSize() }
                                .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                                .fixedSize()
                        }
                    }
                }
                if !large {
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
            .padding(.vertical, 12)
            .frame(minHeight: 60).contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Text(
                    verbatim: categories.count > 1
                        ? "\(name), \(percent), \(spoken(category))" : "\(name), \(spoken(category))"))
        }

        private var widestPercent: String {
            visible.map { OverviewPresentation.percentage($0.percent, locale: locale) }
                .max { $0.count < $1.count } ?? ""
        }

        private func spoken(_ category: NativeOverviewCategory) -> String {
            let text = Localizer(locale: locale)
            if let time = time(category) { return time.spoken }
            guard let money = amount(category) else { return text("Unavailable") }
            return OverviewPresentation.spoken(money, estimated: category.isEstimated, locale: locale)
        }

        private func figure(_ category: NativeOverviewCategory) -> some View {
            LumenMoneyText(
                money: amount(category), size: .row, estimated: category.isEstimated, time: time(category)?.text)
        }

        private func time(_ category: NativeOverviewCategory) -> FigureTime? {
            times?[category.selectionKey]
        }
    }

    enum NativeOverviewShareStrip {
        static func showsLabel(segmentWidth: CGFloat) -> Bool { segmentWidth >= 90 }

        @ViewBuilder static func label(
            _ category: NativeOverviewCategory, width: CGFloat, locale: Locale
        ) -> some View {
            if showsLabel(segmentWidth: width) {
                let name = category.displayName(locale)
                let percent = OverviewPresentation.percentage(category.percent, locale: locale)
                ViewThatFits(in: .horizontal) {
                    Text(verbatim: "\(name) \(percent)").lineLimit(1).fixedSize()
                    Color.clear.frame(width: 0)
                }
                .font(Font.allo(.footnote, weight: .medium))
                .foregroundStyle(Color("OverviewOnIdentity", bundle: .presentation))
                .padding(.horizontal, 8)
                .frame(width: width, alignment: .leading)
                .clipped()
            }
        }
    }
#endif
