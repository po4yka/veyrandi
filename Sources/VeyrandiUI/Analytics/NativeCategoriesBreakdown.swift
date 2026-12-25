#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoriesBreakdown: View {
        let model: NativeCategoriesModel
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var markWidth: CGFloat = 24
        @State private var focus: NativeOverviewCategoryKey?
        @State private var day: Int?

        private var selection: Binding<NativeOverviewCategoryKey?> {
            Binding {
                focus
            } set: { key in
                withAnimation(reduceMotion ? Motion.fade : Motion.select) { focus = key }
            }
        }

        var body: some View {
            let sheet = hidden ? nil : model.sheet(through: day)
            return VStack(alignment: .leading, spacing: 12) {
                if hidden || !model.rows.isEmpty {
                    NativeCategoriesLead(model: model, sheet: sheet, focus: selection, day: $day)
                }
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                } else if model.rows.isEmpty {
                    Text(verbatim: OverviewPresentation.period(model.timeline.current.period, locale: locale))
                        .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                    Text.shell("No spending in this period").foregroundStyle(Lumen.secondaryInk)
                } else if let sheet {
                    rows(sheet)
                }
            }
            .onChange(of: model.categories) {
                day = nil
                if model.group(focus) == nil { focus = nil }
            }
            .onChange(of: hidden) { if hidden { (focus, day) = (nil, nil) } }
        }

        private func rows(_ sheet: NativeCategoriesSheet) -> some View {
            let group = model.group(focus).map { model.groups[$0] }
            let widest = sheet.rows.compactMap { NativeCategoriesText.change($0, locale: locale)?.shown }
                .max { $0.count < $1.count }
            let isChosen = { (index: Int) in group?.members.contains(model.rows[index].categoryID) }
            return VStack(spacing: 0) {
                ForEach(Array(model.rows.enumerated()), id: \.element.selectionKey) { index, category in
                    if index > 0 {
                        Divider().padding(.leading, textSize.isAccessibilitySize ? 0 : markWidth + 12)
                            .opacity(isChosen(index) == true || isChosen(index - 1) == true ? 0 : 1)
                    }
                    if sheet.rows.indices.contains(index) {
                        NativeCategoriesRow(
                            model: model, category: category, figure: sheet.rows[index],
                            percent: sheet.percents.indices.contains(index) ? sheet.percents[index] : nil,
                            isStopped: index >= model.categories.count, day: day, widest: widest,
                            isChosen: isChosen(index),
                            plateColor: OverviewColors.category(group?.category ?? category)
                        )
                        .accessibilityIdentifier("native.categories.recordLink.\(index)")
                    }
                }
            }
        }
    }

    struct NativeCategoriesRow: View {
        let model: NativeCategoriesModel
        let category: NativeOverviewCategory
        let figure: NativeCategoriesFigure
        let percent: ExactDecimal?
        let isStopped: Bool
        let day: Int?
        let widest: String?
        let isChosen: Bool?
        let plateColor: Color
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .footnote) private var changeWidth: CGFloat = 88

        private var large: Bool { textSize.isAccessibilitySize }

        var body: some View {
            if isStopped {
                plate.accessibilityElement(children: .ignore).modifier(speech)
            } else {
                Button {
                    shell.open(
                        .analytics(.categoryRecords(categoryID: category.categoryID?.rawValue, filtered: true)))
                } label: {
                    plate
                }
                .buttonStyle(.plain)
                .modifier(speech)
                .accessibilityAddTraits(isChosen == true ? .isSelected : [])
            }
        }

        private var speech: NativeCategoriesSpeech {
            NativeCategoriesSpeech(
                label: spoken, value: NativeCategoriesText.comparison(figure, locale: locale)?.spoken ?? "")
        }

        private var plate: some View {
            label
                .padding(.vertical, 12).padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                .background {
                    if isChosen == true {
                        RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous)
                            .fill(plateColor.opacity(0.12))
                    }
                }
                .padding(.horizontal, -8)
                .contentShape(.rect)
        }

        private var label: some View {
            let layout =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
            return layout {
                NativeEntityMark(identity: category.identity)
                VStack(alignment: .leading, spacing: 8) {
                    line {
                        title
                        LumenMoneyText(
                            money: figure.money, size: .row, estimated: figure.standing.current.isEstimated,
                            time: figure.time?.text)
                    }
                    line {
                        if !model.daily(category).isEmpty {
                            LumenDayTrace(
                                amounts: model.daily(category), peak: model.peak,
                                color: OverviewColors.category(category), faded: isChosen == false,
                                day: day.map { $0 - model.firstDay })
                        } else if !large {
                            Spacer(minLength: 8)
                        }
                        if large {
                            if let change { caption(change) }
                        } else if let widest {
                            caption(widest).hidden()
                                .overlay(alignment: .trailing) { if let change { caption(change) } }
                                .frame(minWidth: changeWidth, alignment: .trailing)
                        }
                    }
                }
                if !large {
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk).opacity(isStopped ? 0 : 1)
                }
            }
        }

        private func line(@ViewBuilder _ content: () -> some View) -> some View {
            let layout =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return layout { content() }
        }

        @ViewBuilder private var title: some View {
            if large {
                name
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { name }
                    VStack(alignment: .leading, spacing: 4) { name }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        @ViewBuilder private var name: some View {
            Text(verbatim: category.displayName(locale)).font(Font.allo(.body, weight: .medium))
                .foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
            if !model.isSingle, let percent {
                caption(OverviewPresentation.percentage(percent, locale: locale))
            }
        }

        private func caption(_ text: String) -> some View {
            Text(verbatim: text).font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                .contentTransition(reduceMotion ? .identity : .numericText()).fixedSize()
        }

        private var change: String? {
            NativeCategoriesText.change(figure, locale: locale)?.shown
        }

        private var spoken: String {
            let text = Localizer(locale: locale)
            let amount =
                figure.time?.spoken
                ?? figure.money.map {
                    OverviewPresentation.spoken($0, estimated: figure.standing.current.isEstimated, locale: locale)
                } ?? text("Unavailable")
            let share = model.isSingle ? nil : percent.map { OverviewPresentation.percentage($0, locale: locale) }
            return [category.displayName(locale), share, amount].compactMap(\.self).joined(separator: ", ")
        }
    }

    private struct NativeCategoriesSpeech: ViewModifier {
        let label: String
        let value: String

        func body(content: Content) -> some View {
            content.accessibilityLabel(Text(verbatim: label)).accessibilityValue(Text(verbatim: value))
        }
    }
#endif
