#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCategories: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        let weekly: Bool
        var fullList = false
        @Environment(NativeLedgerSession.self) private var ledger
        private var categories: [NativeOverviewCategory] {
            weekly ? snapshot.week.categories : snapshot.categories
        }

        private var scope: OverviewRoute.Scope { weekly ? .week : .month }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                if !fullList {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .categories(scope))) {
                        OverviewSectionTitle(key: "Categories")
                    }
                }
                NativeOverviewCategoryBreakdown(categories: categories, fullList: fullList) { category in
                    ledger.spaceID.overviewRoute(
                        in: routeRoot, .categoryRecords(OverviewRouteResolution.selector(for: category, scope: scope)))
                }
            }
        }
    }

    /// The selection key of a category row and its strip segment. Other and Uncategorized have no category ID.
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

        /// The share as a geometry hint for a strip or a bar. The shown text comes from `percent`.
        var fraction: Double {
            percent.map { NSDecimalNumber(decimal: $0.decimalValue).doubleValue / 100 } ?? 0
        }
    }

    /// The share strip and category rows that Overview and Analytics share. The owner of the list names the route.
    /// A tap on a segment or a row selects its category: the readout names it with its share and amount, its
    /// segment grows and keeps its full strength, its row shows the selection plate, and the other segments and
    /// row bars become fainter.
    struct NativeOverviewCategoryBreakdown: View {
        let categories: [NativeOverviewCategory]
        var fullList = false
        let route: (NativeOverviewCategory) -> ShellRoute
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var selection: NativeOverviewCategoryKey?
        /// Changes once, when the strip first shows, to play the entrance of the strip and the row bars.
        @State private var sweep = 0
        @Namespace private var plate
        /// The parts of the strip: the largest four and one Other part for the rest (DESIGN.md section 5).
        private let grouped: [NativeOverviewCategory]

        init(
            categories: [NativeOverviewCategory], fullList: Bool = false,
            route: @escaping (NativeOverviewCategory) -> ShellRoute
        ) {
            self.categories = categories
            self.fullList = fullList
            self.route = route
            grouped = (try? NativeOverviewProjection.chartCategories(categories)) ?? []
        }

        /// The rows: the strip parts on Overview, so every segment has a row; every category in a full list.
        private var visible: [NativeOverviewCategory] {
            fullList ? categories : (grouped.isEmpty ? Array(categories.prefix(4)) : grouped)
        }

        /// The selected category, read from the rows first, so a full list shows the exact row values.
        private var selected: NativeOverviewCategory? {
            guard let selection else { return nil }
            return visible.first { $0.selectionKey == selection } ?? grouped.first { $0.selectionKey == selection }
        }

        /// The strip segment of the selection. A full-list row inside the Other part selects the Other segment.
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
                // The readout and the strip are one unit: the caret of the strip points from one to the other.
                VStack(alignment: .leading, spacing: 4) {
                    if !hidden { readout }
                    // One strip serves both modes, so a show after a hide does not replay the entrance. In hidden
                    // mode the track stays and the marks hide (DESIGN.md section 12).
                    LumenCategoryStrip(
                        parts: hidden ? [] : stripParts, selection: hidden ? .constant(nil) : stripSelection,
                        sweep: sweep
                    ) { key, width in
                        if !hidden, let part = grouped.first(where: { $0.selectionKey == key }) {
                            NativeOverviewShareStrip.label(part, width: width, locale: locale)
                        }
                    }
                    .onScrollVisibilityChange(threshold: 0.01) { visible in
                        // The entrance plays once, as the strip comes in at the edge of the screen.
                        guard visible, sweep == 0, !reduceMotion, !hidden else { return }
                        sweep = 1
                    }
                }
                if hidden {
                    Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                } else {
                    if categories.isEmpty {
                        Text.shell("No spending in this period").foregroundStyle(Lumen.secondaryInk)
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(visible.enumerated()), id: \.element.selectionKey) { index, category in
                            if index > 0 {
                                // The selection plate replaces the dividers at its edges.
                                Divider().padding(.leading, textSize.isAccessibilitySize ? 0 : 52)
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
                // A new period keeps the selection only when its category still has a share.
                if selection != nil, selected == nil { selection = nil }
            }
            .onChange(of: hidden) { if hidden { selection = nil } }
        }

        /// A strip shows only parts with a known share; an incomplete total leaves the track alone.
        private var stripParts: [LumenStripPart<NativeOverviewCategoryKey>] {
            guard grouped.allSatisfy({ $0.percent != nil }) else { return [] }
            return grouped.map {
                LumenStripPart(key: $0.selectionKey, fraction: $0.fraction, color: OverviewColors.category($0))
            }
        }

        /// The line above the strip: what the strip measures, or the selected category with its share and amount.
        @ViewBuilder private var readout: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            ZStack(alignment: .leading) {
                if let selected {
                    layout {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Circle().fill(OverviewColors.category(selected)).frame(width: 8, height: 8)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                            Text(verbatim: selected.displayName(locale))
                                .font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                            if !textSize.isAccessibilitySize { percent(selected) }
                        }
                        // At an accessibility size the percent has its own line, so it is never cut.
                        if textSize.isAccessibilitySize { percent(selected) }
                        if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                        LumenMoneyText(
                            money: amount(selected), size: .row, estimated: selected.isEstimated)
                    }
                    .transition(.opacity)
                    // The rows speak the same values, so the readout adds nothing to VoiceOver.
                    .accessibilityHidden(true)
                } else {
                    Text.shell("Share of recorded expense").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
            .animation(Motion.fade, value: selection)
        }

        private func percent(_ category: NativeOverviewCategory) -> some View {
            Text(verbatim: OverviewPresentation.percentage(category.percent, locale: locale))
                .font(.subheadline).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                .fixedSize()
                .contentTransition(.numericText())
        }

        private func amount(_ category: NativeOverviewCategory) -> Money? {
            category.complete ? OverviewPresentation.money(category.amount) : nil
        }

        private func row(_ category: NativeOverviewCategory, index: Int) -> some View {
            let isSelected = selection == category.selectionKey
            return NavigationLink(value: route(category)) {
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
            .buttonStyle(.lumenPress)
            // The row draws its own chevron; a List would add a second one.
            .navigationLinkIndicatorVisibility(.hidden)
            // The row opens its records and also selects its category, so the strip shows it on return.
            .simultaneousGesture(
                TapGesture().onEnded {
                    withAnimation(reduceMotion ? Motion.fade : Motion.select) { selection = category.selectionKey }
                }
            )
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }

        private func categoryRow(_ category: NativeOverviewCategory, index: Int) -> some View {
            let large = textSize.isAccessibilitySize
            let name = category.displayName(locale)
            let percent = OverviewPresentation.percentage(category.percent, locale: locale)
            let money = amount(category)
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
                        Text(verbatim: name).font(.body.weight(.medium)).foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        if !large { Spacer(minLength: 8) }
                        LumenMoneyText(money: money, size: .row, estimated: category.isEstimated)
                    }
                    let share =
                        large
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 12))
                    share {
                        LumenCategoryBar(
                            fraction: category.fraction, color: OverviewColors.category(category),
                            faded: selection != nil && selection != category.selectionKey,
                            // The stagger stops after a few rows, so a long list has no late bars.
                            delay: Double(min(index, 5)) * 0.05, sweep: sweep)
                        // Every percent takes the width of the widest one, so the bars share one scale.
                        Text(verbatim: large ? percent : widestPercent)
                            .hidden()
                            .overlay(alignment: .trailing) { Text(verbatim: percent).fixedSize() }
                            .font(.footnote).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                            .fixedSize()
                    }
                }
                if !large {
                    Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
            .padding(.vertical, 12)
            .frame(minHeight: 60).contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Text(verbatim: "\(name), \(percent), \(spoken(money, estimated: category.isEstimated))"))
        }
    }

    extension NativeOverviewCategoryBreakdown {
        /// The longest percent text of the rows. Tabular digits make the longest text the widest one.
        private var widestPercent: String {
            visible.map { OverviewPresentation.percentage($0.percent, locale: locale) }
                .max { $0.count < $1.count } ?? ""
        }

        private func spoken(_ money: Money?, estimated: Bool) -> String {
            guard let money else { return Localizer(locale: locale)("Unavailable") }
            return OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
        }
    }

    /// The text of the leading strip segment (owner decision 2026-11-11).
    enum NativeOverviewShareStrip {
        /// The leading segment names its category from this width, when the text fits.
        static func showsLabel(segmentWidth: CGFloat) -> Bool { segmentWidth >= 90 }

        /// "Housing 54.60%" in the on-identity color; nothing when it does not fit, because the rows name the part.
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
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color("OverviewOnIdentity", bundle: .module))
                .padding(.horizontal, 8)
                .frame(width: width, alignment: .leading)
                .clipped()
            }
        }
    }
#endif
