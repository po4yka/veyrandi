#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoriesLead: View {
        let model: NativeCategoriesModel
        let sheet: NativeCategoriesSheet?
        @Binding var focus: NativeOverviewCategoryKey?
        @Binding var day: Int?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @GestureState private var dragging = false
        @AccessibilityFocusState private var spoken: Bool
        @Environment(\.layoutDirection) private var direction
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var icon: CGFloat = 16
        @State private var width = 0.0
        @State private var lineHeight = 0.0

        private var group: Int? { model.group(focus) }
        private var glyph: CGFloat { min(icon, 20) }
        private var gutter: CGFloat { glyph + 10 }
        private var hasLargest: Bool { sheet?.total.standing.change != nil && model.rows.count > 1 }
        private var rise: Double { group != nil && hasLargest ? lineHeight : 0 }
        private var height: Double { 176 + rise }
        private var figure: NativeCategoriesFigure? {
            sheet.map { sheet in group.map { sheet.groups[$0] } ?? sheet.total }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                if let figure {
                    NativeCategoriesReadout(
                        model: model, category: group.map { model.groups[$0].category }, figure: figure,
                        largest: hasLargest ? largest ?? (" ", "") : nil, lineHeight: $lineHeight)
                }
                if hidden {
                    LumenClothMark(cloth: nil, colors: []).frame(height: 40)
                } else if let cloth = model.cloth {
                    VStack(alignment: .leading, spacing: 8) {
                        mark(cloth).padding(.top, -rise)
                            .animation(reduceMotion ? nil : Motion.settle(Motion.long), value: rise)
                        if !textSize.isAccessibilitySize {
                            LumenPeriodAxis(period: model.shown, fraction: model.timeline.isInProgress ? 1 : nil)
                                .padding(.trailing, gutter)
                        }
                    }
                }
            }
            .onChange(of: dragging) { if !dragging { restore() } }
            .onChange(of: spoken) { if !spoken { restore() } }
        }

        private var largest: (shown: String, spoken: String)? {
            sheet.flatMap { NativeCategoriesText.largest($0, of: model.rows, locale: locale) }
        }

        private func mark(_ cloth: LumenCloth) -> some View {
            LumenClothMark(
                cloth: cloth, colors: model.groups.map { OverviewColors.category($0.category) }, focus: group, day: day
            )
            .overlay { icons(cloth).animation(reduceMotion ? nil : Motion.settle(Motion.long), value: focus) }
            .frame(height: height)
            .padding(.trailing, gutter)
            .onGeometryChange(for: Double.self) {
                $0.size.width
            } action: {
                width = $0
            }
            .contentShape(.rect)
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    select(touched(tap.location, in: cloth))
                }
                .exclusively(before: scrub(cloth))
            )
            .nativeScrubHaptic(day)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Cumulative spending"))
            .accessibilityValue(Text(verbatim: speech))
            .accessibilityAction { select(nil) }
            .accessibilityActions {
                ForEach(model.groups, id: \.key) { item in
                    Button {
                        focus = item.key
                    } label: {
                        Text(verbatim: item.category.displayName(locale))
                    }
                }
            }
            .accessibilityAdjustableAction { adjust($0) }
            .accessibilityChartDescriptor(NativeCategoriesDescriptor(model: model, locale: locale))
            .accessibilityFocused($spoken)
            .accessibilityIdentifier("native.analytics.categories.cloth")
        }

        private var speech: String {
            [
                group.map { model.groups[$0].category.displayName(locale) },
                figure.map { NativeCategoriesText.summary($0, locale: locale) },
            ].compactMap(\.self).joined(separator: ", ")
        }

        private func select(_ index: Int?) {
            let key = index.map { model.groups[$0].key }
            focus = key == focus ? nil : key
        }

        private func centers(_ cloth: LumenCloth) -> [Double] {
            let spread = height / Double(max(1, cloth.count))
            return cloth.pose(focus: group).centers(
                count: cloth.count, height: height, spacing: group == nil ? min(glyph + 3, spread) : spread)
        }

        private func touched(_ point: CGPoint, in cloth: LumenCloth) -> Int? {
            let plot = CGSize(width: width - gutter, height: height)
            let place = CGPoint(x: fraction(point) * plot.width, y: point.y)
            guard place.x > plot.width else {
                return cloth.pose(focus: group).band(at: place, in: plot, count: cloth.count)
            }
            return centers(cloth).enumerated().min { abs($0.element - point.y) < abs($1.element - point.y) }?.offset
        }

        private func icons(_ cloth: LumenCloth) -> some View {
            GeometryReader { proxy in
                let centers = centers(cloth)
                let place = proxy.size.width + 8 + glyph / 2
                ForEach(Array(model.groups.enumerated()), id: \.element.key) { index, item in
                    symbol(item.category)
                        .font(.system(size: glyph)).imageScale(.small)
                        .opacity(group == nil || group == index ? 1 : NativeChartStyle.dimOpacity)
                        .position(x: place, y: centers[index])
                }
            }
        }

        private func symbol(_ category: NativeOverviewCategory) -> Image {
            category.isOther
                ? Image(systemName: "ellipsis")
                : Image(NativeEntityStyle(category.identity).glyph, bundle: .presentation)
        }

        private func fraction(_ point: CGPoint) -> Double {
            guard width > gutter else { return 0 }
            return (direction == .rightToLeft ? width - point.x : point.x) / (width - gutter)
        }

        private func scrub(_ cloth: LumenCloth) -> some Gesture {
            LongPressGesture(minimumDuration: 0.25).sequenced(before: DragGesture(minimumDistance: 0))
                .updating($dragging) { value, state, _ in
                    if case .second(true, _) = value { state = true }
                }
                .onChanged { value in
                    guard case .second(true, let drag?) = value, width > gutter else { return }
                    let next = cloth.day(at: fraction(drag.location))
                    if next != day { day = next }
                }
        }

        private func restore() {
            withAnimation(reduceMotion ? nil : Motion.settle()) { day = nil }
        }

        private func adjust(_ direction: AccessibilityAdjustmentDirection) {
            switch direction {
            case .increment: day = model.day(day, movedBy: 1)
            case .decrement: day = model.day(day, movedBy: -1)
            @unknown default: break
            }
        }
    }

    struct NativeCategoriesReadout: View {
        let model: NativeCategoriesModel
        let category: NativeOverviewCategory?
        let figure: NativeCategoriesFigure
        let largest: (shown: String, spoken: String)?
        @Binding var lineHeight: Double
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { heading }
                    VStack(alignment: .leading, spacing: 4) { heading }
                }
                .font(Font.allo(.subheadline))
                LumenMoneyText(
                    money: figure.money, size: .card, estimated: figure.standing.current.isEstimated,
                    time: figure.time?.text)
                if let sentence = NativeCategoriesText.comparison(figure, locale: locale) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        if model.cloth?.hasEarlier == true {
                            Capsule().fill(OverviewColors(palette: palette).neutral)
                                .frame(width: 16, height: NativeChartStyle.earlierLineWidth)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 4 }
                        }
                        Text(verbatim: sentence.shown).font(Font.allo(.subheadline))
                            .foregroundStyle(Lumen.secondaryInk).monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityLabel(Text(verbatim: sentence.spoken))
                    }
                }
                if let largest {
                    Text(verbatim: largest.shown).font(Font.allo(.subheadline))
                        .foregroundStyle(Lumen.secondaryInk).monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(Text(verbatim: largest.spoken))
                        .opacity(category == nil ? 1 : 0)
                        .accessibilityHidden(category != nil || largest.spoken.isEmpty)
                        .onGeometryChange(for: Double.self) {
                            $0.size.height + 4
                        } action: {
                            lineHeight = $0
                        }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.analytics.categories.total")
        }

        @ViewBuilder private var heading: some View {
            if let category {
                Text(verbatim: category.displayName(locale)).foregroundStyle(.primary)
            } else if figure.standing.change == nil {
                Text.shell("Spent").foregroundStyle(.primary)
            }
            if figure.standing.current.period != model.chosenPeriod {
                Text(verbatim: OverviewPresentation.period(figure.standing.current.period, locale: locale))
                    .foregroundStyle(Lumen.secondaryInk).monospacedDigit()
            }
        }
    }
#endif
