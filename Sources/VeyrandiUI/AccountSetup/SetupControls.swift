#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct SetupGrid<Tiles: View>: View {
        let columns: Int
        @ViewBuilder let tiles: Tiles
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let count = textSize.isAccessibilitySize ? 1 : columns
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: count), spacing: 8) { tiles }
        }
    }

    struct SetupTile<Label: View>: View {
        let selected: Bool
        let action: () -> Void
        @ViewBuilder let label: Label

        var body: some View {
            Button(action: action) {
                VStack(spacing: 8) { label }
                    .font(Font.allo(.subheadline, weight: selected ? .semibold : .regular)).lineLimit(2)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.7).padding(.horizontal, 4).padding(
                        .vertical, 8
                    )
                    .frame(maxWidth: .infinity, minHeight: 72, maxHeight: .infinity)
                    .setupCard()
                    .overlay {
                        RoundedRectangle(cornerRadius: Lumen.innerRadius + 4, style: .continuous)
                            .strokeBorder(.tint, lineWidth: 2).opacity(selected ? 1 : 0)
                    }
            }
            .buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : []).geometryGroup()
        }
    }

    struct SetupRow: View {
        let title: LocalizedStringKey
        let value: String
        let action: () -> Void
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 8))
            Button(action: action) {
                HStack {
                    layout {
                        Text.shell(title)
                        Spacer(minLength: 0)
                        LumenWords(verbatim: value.isEmpty ? " " : value).foregroundStyle(Lumen.secondaryInk)
                            .accessibilityHidden(value.isEmpty)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityHidden(true)
                }
                .font(Font.allo(.body)).padding(.horizontal, 16).padding(.vertical, 12).frame(minHeight: 52)
                .setupCard()
            }
            .buttonStyle(.plain)
        }
    }

    struct SetupAction: View {
        let title: LocalizedStringKey
        let identifier: String
        let enabled: Bool
        let note: LocalizedStringKey?
        let notes: [LocalizedStringKey]
        let action: () -> Void
        @Environment(\.nativePalette) private var palette

        var body: some View {
            VStack(spacing: 8) {
                if !notes.isEmpty {
                    ZStack(alignment: .bottom) {
                        ForEach(notes.enumerated(), id: \.offset) { Text.shell($0.element) }
                            .hidden().accessibilityHidden(true)
                        if let note { Text.shell(note).accessibilityIdentifier("\(identifier).reason") }
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                Button(action: action) {
                    Text.shell(title).font(Font.allo(.body, weight: .medium))
                        .foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .lumenPrimaryAction().disabled(!enabled)
                .accessibilityIdentifier(identifier)
            }
        }
    }

    struct SetupCurveMark: View {
        let type: AccountType

        var body: some View {
            Canvas { context, size in
                guard let curve = WeaveCurve(rawValue: type.rawValue) else { return }
                let thread = Weave(pose: .account(curve), size: size).thread(0)
                context.stroke(
                    Path(Weave.path(thread.points)), with: .style(.tint),
                    style: StrokeStyle(lineWidth: LumenThreadPaint.line, lineCap: .round))
            }
            .frame(width: 52, height: 26).accessibilityHidden(true)
        }
    }

    struct SetupFigureField: View {
        let page: SetupPage
        @Binding var text: String
        let label: String.LocalizationValue
        let currency: Currency?
        let keyboard: UIKeyboardType
        @FocusState.Binding var typing: SetupPage?
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
        @Environment(\.horizontalSizeClass) private var widthClass

        var body: some View {
            let code = currency?.code ?? ""
            let spoken = Text(verbatim: Localizer(locale: locale)(label) + " · " + code)
            let symbol = locale.currencySymbol(code, .standard)
            let leads = locale.currencySymbolLeads(code)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if leads { Text(verbatim: symbol).foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true) }
                TextField(text: $text, prompt: Text(0, format: .number).foregroundStyle(Lumen.secondaryInk)) {
                    spoken
                }
                .fieldKeyboard(widthClass == .compact ? keyboard : .numbersAndPunctuation).autocorrectionDisabled()
                .focused($typing, equals: page).fixedSize()
                .accessibilityLabel(spoken)
                Button {
                    typing = page
                } label: {
                    Text(verbatim: leads ? " " : symbol).foregroundStyle(Lumen.secondaryInk)
                        .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityHidden(true)
            }
            .font(Lumen.figureFont(size(text.count + symbol.count), weight: .bold, relativeTo: .largeTitle))
            .task { if !voiceOver { typing = page } }
        }

        private func size(_ length: Int) -> Double {
            let size = length > 11 ? 26.0 : length > 8 ? 40 : 60
            return textSize.isAccessibilitySize ? size * 0.6 : size
        }
    }

    struct SetupStepper<Figure: View>: View {
        let label: LocalizedStringKey
        let value: String
        let change: (Int) -> Void
        @ViewBuilder let figure: Figure
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            HStack(spacing: 12) {
                step("minus", -1)
                figure.contentTransition(reduceMotion ? .identity : .numericText()).frame(maxWidth: .infinity)
                step("plus", 1)
            }
            .accessibilityElement(children: .ignore).accessibilityLabel(Text.shell(label))
            .accessibilityValue(Text(verbatim: value))
            .accessibilityAdjustableAction { change($0 == .increment ? 1 : -1) }
        }

        private func step(_ symbol: String, _ amount: Int) -> some View {
            Button {
                change(amount)
            } label: {
                Image(systemName: symbol).frame(width: 28, height: 28)
            }
            .buttonStyle(.glass).buttonBorderShape(.circle).buttonRepeatBehavior(.enabled)
        }
    }

    struct SetupCurrencies: View {
        let selected: Currency?
        let select: (Currency) -> Void
        @State private var search = ""
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            NavigationStack {
                LumenList {
                    NativeCurrencySections(selected: selected, search: search) {
                        select($0)
                        dismiss()
                    }
                }
                .searchable(
                    text: $search, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text.shell("Currency name or code")
                )
                .navigationTitle(Text.shell("All currencies")).toolbarTitleDisplayMode(.inline)
                .accessibilityIdentifier("native.setup.currencies")
            }
        }
    }

    extension View {
        func setupCard() -> some View {
            background(Lumen.card, in: .rect(cornerRadius: Lumen.innerRadius + 4, style: .continuous))
                .contentShape(.rect)
        }
    }
#endif
