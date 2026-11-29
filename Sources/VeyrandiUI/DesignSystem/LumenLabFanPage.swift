#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum LumenLabFanPreset: String, CaseIterable, Sendable {
        case sample
        case one
        case dominant
        case even
        case tail

        var amounts: [Double] {
            switch self {
            case .sample: [752.5, 310.2, 188.4, 96.1, 83.77]
            case .one: [1430.97]
            case .dominant: [1202, 96, 60, 40, 32.97]
            case .even: [300, 295, 290, 280, 265.97]
            case .tail: [860, 420, 120, 22, 8.97]
            }
        }
    }

    struct LumenLabFanHero: View {
        @State private var form: LumenLabFanForm
        @State private var texture: LumenLabFanTexture
        @State private var preset: LumenLabFanPreset
        @State private var hidden: Bool
        @State private var selection: Int?
        private let options: LumenLabFanOptions
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette

        init() {
            let words = LumenLabLaunch.state.split(separator: "-").map(String.init)
            _form = State(initialValue: words.lazy.compactMap(LumenLabFanForm.init).first ?? .prism)
            _texture = State(initialValue: words.lazy.compactMap(LumenLabFanTexture.init).first ?? .soft)
            _preset = State(initialValue: words.lazy.compactMap(LumenLabFanPreset.init).first ?? .sample)
            _hidden = State(initialValue: words.contains("hidden"))
            options = LumenLabFanOptions(words: words)
            _selection = State(
                initialValue: words.lazy.compactMap { $0.hasPrefix("s") ? Int($0.dropFirst()) : nil }.first)
        }

        private var groups: [LumenLabSpectrumGroup] {
            zip(LumenLabSpectrumGroup.sample(palette), preset.amounts).map {
                LumenLabSpectrumGroup(name: $0.name, amount: $1, color: $0.color)
            }
        }

        var body: some View {
            let groups = groups
            let chosen = options.figure ? selection.flatMap { groups.indices.contains($0) ? groups[$0] : nil } : nil
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: chosen?.name ?? "Expense · September")
                    .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(
                    money: LumenLabText.money(chosen?.amount ?? groups.reduce(0) { $0 + $1.amount }), size: .hero
                )
                .environment(\.amountsHidden, hidden)
                LumenLabFanMark(
                    groups: groups, form: form, texture: texture, options: options, hidden: hidden,
                    selection: $selection
                )
                .padding(.top, 12)
                if form == .wide, !hidden, options.list { list(groups) }
                Picker(selection: $form) {
                    ForEach(LumenLabFanForm.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
                } label: {
                    Text(verbatim: "Form")
                }
                .pickerStyle(.segmented).padding(.top, 20)
                Picker(selection: $texture) {
                    ForEach(LumenLabFanTexture.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
                } label: {
                    Text(verbatim: "Threads")
                }
                .pickerStyle(.segmented)
                Picker(selection: $preset) {
                    ForEach(LumenLabFanPreset.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
                } label: {
                    Text(verbatim: "Data")
                }
                .pickerStyle(.segmented)
                Toggle(isOn: $hidden) { Text(verbatim: "Hidden amounts") }
            }
            .onChange(of: preset) { selection = nil }
        }

        private func list(_ groups: [LumenLabSpectrumGroup]) -> some View {
            let percents = LumenLabFanShares.whole(groups.map(\.amount), into: 100)
            return VStack(spacing: 0) {
                ForEach(Array(groups.enumerated()), id: \.offset) { index, group in
                    Button {
                        selection = selection == index ? nil : index
                    } label: {
                        HStack(spacing: 10) {
                            Capsule().fill(group.color).frame(width: 4, height: 18)
                            Text(verbatim: group.name).font(.subheadline)
                            Spacer(minLength: 4)
                            Text(
                                verbatim: LumenLabText.money(group.amount).map { Localizer(locale: locale).money($0) }
                                    ?? ""
                            )
                            .font(.subheadline).monospacedDigit()
                            Text(verbatim: "\(percents[index]) %")
                                .font(.subheadline).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                                .frame(width: 44, alignment: .trailing)
                        }
                        .frame(height: 44).contentShape(.rect)
                        .opacity(selection == nil || selection == index ? 1 : 0.4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 8)
        }
    }
#endif
