#if DEBUG
    #if os(iOS)
        import SwiftUI
        import VeyrandiCore

        enum LumenLabHistoryMark: String, CaseIterable, Identifiable, Sendable {
            case word
            case span
            case glyph

            var id: String { rawValue }

            var title: String {
                switch self {
                case .word: "Word"
                case .span: "Span"
                case .glyph: "Glyph"
                }
            }

            static let symbol = "clock.arrow.circlepath"
        }

        struct LumenLabHistoryText: Sendable {
            let russian: Bool

            func callAsFunction(_ english: String, _ russian: String) -> String {
                self.russian ? russian : english
            }

            var locale: Locale { Locale(identifier: russian ? "ru_RU" : "en_US") }

            func money(_ amount: Decimal) -> String {
                amount.formatted(.currency(code: "EUR").locale(locale))
            }

            func signed(_ amount: Decimal) -> String {
                (amount < 0 ? "\u{2212}" : "+") + money(abs(amount))
            }

            func month(_ index: Int, _ symbols: (Calendar) -> [String]) -> String {
                var calendar = Calendar(identifier: .gregorian)
                calendar.locale = locale
                return symbols(calendar)[index]
            }
        }

        struct LumenLabHistoryMonth: Identifiable, Sendable {
            let index: Int
            let recorded: Decimal
            let imported: Decimal

            var id: Int { index }

            func total(including: Bool) -> Decimal { recorded + (including ? imported : 0) }
            func marked(including: Bool) -> Bool { including && imported > 0 }

            static let year: [LumenLabHistoryMonth] = [
                .init(index: 0, recorded: 0, imported: 1388.10),
                .init(index: 1, recorded: 0, imported: 1240.75),
                .init(index: 2, recorded: 0, imported: 1204.50),
                .init(index: 3, recorded: 0, imported: 1455.00),
                .init(index: 4, recorded: 0, imported: 1530.20),
                .init(index: 5, recorded: 812.30, imported: 686.30),
                .init(index: 6, recorded: 1320.00, imported: 0),
                .init(index: 7, recorded: 1602.35, imported: 0),
                .init(index: 8, recorded: 1410.90, imported: 0),
                .init(index: 9, recorded: 1377.45, imported: 0),
                .init(index: 10, recorded: 1166.30, imported: 0),
                .init(index: 11, recorded: 214.80, imported: 0),
            ]
        }

        struct LumenLabHistoryMarkPage: View {
            @State private var mark = LumenLabHistoryMarkPage.launched.mark
            @State private var including = LumenLabHistoryMarkPage.launched.including
            @State private var russian = LumenLabHistoryMarkPage.launched.russian

            static var launched: (mark: LumenLabHistoryMark, including: Bool, russian: Bool) {
                let parts = Set(LumenLabLaunch.state.split(separator: ",").map(String.init))
                let mark = LumenLabHistoryMark.allCases.first { parts.contains($0.rawValue) } ?? .word
                return (mark, !parts.contains("excluded"), parts.contains("ru"))
            }

            var body: some View {
                let text = LumenLabHistoryText(russian: russian)
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    LumenLabHistoryChart(mark: mark, including: including, text: text)
                    Grid(horizontalSpacing: Lumen.cardGap, verticalSpacing: Lumen.cardGap) {
                        GridRow {
                            LumenLabHistoryYearTile(mark: mark, including: including, text: text)
                            LumenLabHistoryWeekTile(text: text)
                        }
                    }
                    controls
                }
                .environment(\.locale, text.locale)
            }

            private var controls: some View {
                VStack(alignment: .leading, spacing: 12) {
                    Picker(selection: $mark) {
                        ForEach(LumenLabHistoryMark.allCases) { Text(verbatim: $0.title).tag($0) }
                    } label: {
                        Text(verbatim: "Mark")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("lumenLab.historyMark.variant")
                    Toggle(isOn: $including) { Text(verbatim: "Include imported history") }
                        .accessibilityIdentifier("lumenLab.historyMark.including")
                    Toggle(isOn: $russian) { Text(verbatim: "Russian") }
                        .accessibilityIdentifier("lumenLab.historyMark.russian")
                }
                .lumenCard()
            }
        }

        private struct LumenLabHistoryHeader: View {
            let title: String

            var body: some View {
                HStack(spacing: 10) {
                    Text(verbatim: title).font(.headline).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }
        }

        private struct LumenLabHistoryColumn: View {
            let fraction: Double
            let hollow: Bool
            var missing = false
            var width: CGFloat = 14
            @Environment(\.nativePalette) private var palette
            @Environment(\.colorScheme) private var scheme

            var body: some View {
                let ink = OverviewColors(palette: palette).ink
                let shape = RoundedRectangle(cornerRadius: Lumen.barRadius)
                GeometryReader { proxy in
                    ZStack(alignment: .bottom) {
                        if missing {
                            shape.strokeBorder(
                                ink.opacity(NativeChartStyle.trackOpacity(scheme) * 4),
                                style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
                        } else {
                            shape.fill(ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                        }
                        if fraction > 0 {
                            let height = max(proxy.size.height * fraction, width)
                            if hollow {
                                shape.fill(ink.opacity(0.16)).overlay { shape.strokeBorder(ink, lineWidth: 1.5) }
                                    .frame(height: height)
                            } else {
                                shape.fill(ink).frame(height: height)
                            }
                        }
                    }
                }
                .frame(width: width)
            }
        }

        struct LumenLabHistoryChart: View {
            let mark: LumenLabHistoryMark
            let including: Bool
            let text: LumenLabHistoryText
            @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 170

            private var months: [LumenLabHistoryMonth] { LumenLabHistoryMonth.year }
            private var marked: [LumenLabHistoryMonth] { months.filter { $0.marked(including: including) } }
            private var largest: Decimal { months.map { $0.total(including: true) }.max() ?? 1 }

            private var span: String? {
                guard let first = marked.first, let last = marked.last else { return nil }
                let name = { (month: LumenLabHistoryMonth) in
                    text.month(month.index) { $0.shortStandaloneMonthSymbols }
                }
                return "\(name(first)) \u{2013} \(name(last))"
            }

            var body: some View {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        LumenLabHistoryHeader(title: text("Expense by month", "Расходы по месяцам"))
                        Text(verbatim: text("2026, in progress", "2026, идёт"))
                            .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                        if mark == .word, let span {
                            Text(verbatim: "\(text("Imported", "Импорт")): \(span)")
                                .font(.subheadline).foregroundStyle(.primary)
                        }
                    }
                    if mark == .span, let span { bracket(span) }
                    if mark == .glyph, !marked.isEmpty { glyphs }
                    plot
                    labels
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .lumenCard()
            }

            private func fraction(_ month: LumenLabHistoryMonth) -> Double {
                (month.total(including: including) / largest).doubleApproximation
            }

            private var plot: some View {
                HStack(spacing: 0) {
                    ForEach(months) { month in
                        LumenLabHistoryColumn(
                            fraction: fraction(month), hollow: mark == .span && month.marked(including: including)
                        )
                        .frame(maxWidth: .infinity)
                        .accessibilityElement()
                        .accessibilityLabel(
                            Text(verbatim: "\(text.month(month.index) { $0.standaloneMonthSymbols }) 2026")
                        )
                        .accessibilityValue(Text(verbatim: spoken(month)))
                    }
                }
                .frame(height: plotHeight)
            }

            private func spoken(_ month: LumenLabHistoryMonth) -> String {
                let amount = text.money(month.total(including: including))
                guard month.marked(including: including) else { return amount }
                return "\(amount), \(text("imported history", "импортированная история"))"
            }

            private var labels: some View {
                HStack(spacing: 0) {
                    ForEach(months) { month in
                        Text(verbatim: text.month(month.index) { $0.veryShortStandaloneMonthSymbols })
                            .font(.caption2).foregroundStyle(Lumen.secondaryInk)
                            .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
            }

            private var glyphs: some View {
                HStack(spacing: 0) {
                    ForEach(months) { month in
                        Image(systemName: LumenLabHistoryMark.symbol)
                            .font(.caption2.weight(.semibold)).foregroundStyle(Lumen.secondaryInk)
                            .opacity(month.marked(including: including) ? 1 : 0)
                            .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
            }

            private func bracket(_ span: String) -> some View {
                let count = CGFloat(months.count)
                let first = CGFloat(marked.first?.index ?? 0)
                let last = CGFloat(marked.last?.index ?? 0)
                return GeometryReader { proxy in
                    let slot = proxy.size.width / count
                    let start = first * slot + slot / 2 - 7
                    let end = (last + 1) * slot - slot / 2 + 7
                    ZStack(alignment: .topLeading) {
                        Path { path in
                            path.move(to: .init(x: start, y: proxy.size.height))
                            path.addLine(to: .init(x: start, y: proxy.size.height - 6))
                            path.addLine(to: .init(x: end, y: proxy.size.height - 6))
                            path.addLine(to: .init(x: end, y: proxy.size.height))
                        }
                        .stroke(Lumen.secondaryInk, lineWidth: 1)
                        Text(verbatim: text("Imported", "Импорт"))
                            .font(.caption.weight(.medium)).foregroundStyle(.primary)
                            .fixedSize()
                            .position(x: (start + end) / 2, y: (proxy.size.height - 6) / 2 - 2)
                    }
                }
                .frame(height: 30)
                .accessibilityHidden(true)
            }
        }

        struct LumenLabHistoryYearTile: View {
            let mark: LumenLabHistoryMark
            let including: Bool
            let text: LumenLabHistoryText

            private let earlier: Decimal = 1312.50
            private let later: Decimal = 1166.30

            private var figure: String {
                including ? text.signed(later - earlier) : text.money(later)
            }

            private var caption: String {
                including
                    ? text("November vs November 2025", "Ноябрь к ноябрю 2025")
                    : text("No records in November 2025", "Нет записей за ноябрь 2025")
            }

            private var spoken: String {
                var parts = [text("Year over year", "Год к году"), caption, figure]
                if including { parts.append(text("Uses imported history", "Учитывает импортированную историю")) }
                return parts.joined(separator: ". ")
            }

            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    LumenLabHistoryHeader(title: text("Year over year", "Год к году"))
                    Text(verbatim: caption).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                    if mark == .word, including {
                        Text(verbatim: text("Imported", "Импорт")).font(.footnote.weight(.medium))
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(verbatim: figure).font(VeyrandiTypography.font(.summaryCard)).monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.8)
                        if mark == .glyph, including {
                            Image(systemName: LumenLabHistoryMark.symbol)
                                .font(.footnote.weight(.semibold)).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    Spacer(minLength: 4)
                    columns
                }
                .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
                .lumenCard(padding: 16)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(Text(verbatim: spoken))
                .accessibilityIdentifier("lumenLab.historyMark.yearTile")
            }

            private var columns: some View {
                HStack(alignment: .bottom, spacing: 12) {
                    column(
                        "2025", fraction: including ? 1 : 0, hollow: mark == .span && including, missing: !including)
                    column("2026", fraction: (later / earlier).doubleApproximation, hollow: false)
                }
                .frame(height: 64)
            }

            private func column(_ year: String, fraction: Double, hollow: Bool, missing: Bool = false) -> some View {
                VStack(spacing: 4) {
                    LumenLabHistoryColumn(fraction: fraction, hollow: hollow, missing: missing, width: 12)
                    Text(verbatim: year).font(.caption2).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        struct LumenLabHistoryWeekTile: View {
            let text: LumenLabHistoryText
            private let days: [Double?] = [0.42, 0.18, 0.9, 0.35, 0.6, nil, nil]

            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    LumenLabHistoryHeader(title: text("Week", "Неделя"))
                    Text(verbatim: text("30 Nov \u{2013} 4 Dec", "30 нояб. \u{2013} 4 дек."))
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                    Text(verbatim: text.money(182.40)).font(VeyrandiTypography.font(.summaryCard)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                            LumenLabHistoryColumn(fraction: day ?? 0, hollow: false, width: 10)
                        }
                    }
                    .frame(height: 64 + 18, alignment: .top)
                }
                .frame(maxWidth: .infinity, minHeight: 200, alignment: .topLeading)
                .lumenCard(padding: 16)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(
                    Text(verbatim: [text("Week", "Неделя"), text.money(182.40)].joined(separator: ". ")))
            }
        }

        #Preview("History mark") {
            ScrollView { LumenLabHistoryMarkPage().padding(Lumen.pageMargin) }
                .background(Lumen.page)
        }
    #endif
#endif
