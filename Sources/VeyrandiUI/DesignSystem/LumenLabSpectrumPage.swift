#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct LumenLabSpectrumGroup: Equatable, Sendable {
        let name: String
        let amount: Double
        let color: Color

        static func sample(_ palette: NativePalette) -> [LumenLabSpectrumGroup] {
            [
                .init(name: "Housing", amount: 752.5, color: OverviewColors.category(CategoryColor.housing)),
                .init(name: "Groceries", amount: 310.2, color: OverviewColors.category(CategoryColor.groceries)),
                .init(name: "Eating out", amount: 188.4, color: OverviewColors.category(CategoryColor.eating)),
                .init(name: "Transport", amount: 96.1, color: OverviewColors.category(CategoryColor.transport)),
                .init(name: "Other", amount: 83.77, color: OverviewColors(palette: palette).neutral),
            ]
        }
    }

    enum LumenLabSpectrumPreset: String, CaseIterable, Sendable {
        case sample
        case one
        case dominant
        case even
        case tail
        case negative
        case incomplete
        case empty

        var amounts: [Double?] {
            switch self {
            case .sample: [752.5, 310.2, 188.4, 96.1, 83.77]
            case .one: [1430.97]
            case .dominant: [1202, 96, 60, 40, 32.97]
            case .even: [300, 295, 290, 280, 265.97]
            case .tail: [860, 420, 120, 22, 8.97]
            case .negative: [752.5, 310.2, 188.4, 96.1, -40]
            case .incomplete: [752.5, 310.2, nil, 96.1, 83.77]
            case .empty: []
            }
        }
    }

    struct LumenLabSpectrumHero: View {
        @State private var preset: LumenLabSpectrumPreset
        @State private var hidden: Bool
        @State private var opened = ""
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette

        init() {
            let words = LumenLabLaunch.state.split(separator: "-").map(String.init)
            _preset = State(initialValue: words.lazy.compactMap(LumenLabSpectrumPreset.init).first ?? .sample)
            _hidden = State(initialValue: words.contains("hidden"))
        }

        static func parts(
            _ preset: LumenLabSpectrumPreset, palette: NativePalette, locale: Locale
        ) -> [LumenSpectrumPart<Int>] {
            let amounts = preset.amounts
            let known = amounts.allSatisfy { ($0 ?? -1) >= 0 }
            let percents = LumenHeroThreads.split(amounts.map { $0 ?? 0 }, into: 100)
            return zip(LumenLabSpectrumGroup.sample(palette), amounts).enumerated().map { index, pair in
                let money = pair.1.flatMap { LumenLabText.money(abs($0)) }
                let localizer = Localizer(locale: locale)
                let sign = (pair.1 ?? 0) < 0 ? "−" : ""
                let text = money.map { sign + localizer.money($0) } ?? "Unavailable"
                let spoken = money.map { sign + localizer.spokenMoney($0) } ?? "Unavailable"
                return LumenSpectrumPart(
                    key: index, name: pair.0.name, amount: (text, spoken),
                    percent: known ? "\(percents[index]) %" : nil, weight: pair.1 ?? 0, color: pair.0.color)
            }
        }

        var body: some View {
            let amounts = preset.amounts
            let total = amounts.reduce(0) { $0 + ($1 ?? 0) }
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "Expense · September").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: LumenLabText.money(total), size: .hero).environment(\.amountsHidden, hidden)
                LumenSpectrum(
                    parts: Self.parts(preset, palette: palette, locale: locale),
                    state: LumenSpectrumShares.state(hidden: hidden, amounts: amounts, percents: true)
                ) { opened = "Opened group \($0)" }
                .padding(.top, 12)
                Text(verbatim: opened).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                Picker(selection: $preset) {
                    ForEach(LumenLabSpectrumPreset.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
                } label: {
                    Text(verbatim: "Data")
                }
                .pickerStyle(.menu).padding(.top, 20)
                Toggle(isOn: $hidden) { Text(verbatim: "Hidden amounts") }
            }
        }
    }
#endif
