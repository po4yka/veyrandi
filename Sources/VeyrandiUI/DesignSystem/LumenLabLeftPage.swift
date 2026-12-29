#if DEBUG
    #if os(iOS)
        import SwiftUI
        import VeyrandiCore
        import VeyrandiPresentation

        struct LumenLabLeftPage: View {
            @State private var variant = LumenLabMonthLaunch.variant
            @State private var state = LumenLabMonthLaunch.state

            var body: some View {
                let sample = LumenLabMonthSample(state: state)
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    VStack(alignment: .leading, spacing: 20) {
                        LumenLabMonthHero(sample: sample)
                        LumenLabLeftBlock(sample: sample, variant: variant)
                    }
                    LumenLabStubChart()
                    LumenLabMonthControls(
                        variant: $variant, state: $state,
                        names: [.first: "A row", .second: "B a day", .third: "C quiet"])
                }
                .environment(\.amountsHidden, state == .hidden)
            }
        }

        struct LumenLabLeftBlock: View {
            let sample: LumenLabMonthSample
            let variant: LumenLabMonthVariant
            @State private var selection: Int? = LumenLabMonthLaunch.scrub
            @State private var width: CGFloat = 1
            @Environment(\.locale) private var locale
            @Environment(\.amountsHidden) private var hidden
            @Environment(\.nativePalette) private var palette

            private var text: LumenLabMonthText { LumenLabMonthText(locale) }
            private var over: Bool { sample.left < 0 }
            private var negative: Color { OverviewColors(palette: palette).negative }

            var body: some View {
                switch sample.state {
                case .noBudget: noBudget
                case .noRate: noRate
                default:
                    switch variant {
                    case .first: row
                    case .second: day
                    case .third: quiet
                    }
                }
            }

            private var row: some View {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: caption).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                    }
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            figure(.card); perDay
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            figure(.card); perDay
                        }
                    }
                    threads
                }
            }

            private var day: some View {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: selection == nil ? text("You can spend", "Можно тратить") : caption)
                            .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                    }
                    if over || selection != nil || hidden {
                        figure(.card)
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            LumenMoneyText(money: LumenLabMonthSample.money(sample.perDay), size: .card)
                            Text(verbatim: text("a day", "в день")).font(Font.allo(.body))
                        }
                    }
                    if !over, selection == nil, !hidden {
                        Text(
                            verbatim: text(
                                "\(text.amount(sample.left)) left until \(text.date(31))",
                                "\(text.amount(sample.left)) до \(text.date(31))")
                        )
                        .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    }
                    threads
                }
            }

            private var quiet: some View {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: caption).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                figure(.card)
                                if !over, !hidden {
                                    Text(verbatim: "·").foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                                    perDay.fixedSize()
                                }
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                figure(.card)
                                if !over, !hidden { perDay.fixedSize(horizontal: false, vertical: true) }
                            }
                        }
                    }
                    Spacer(minLength: 4)
                    LumenReserveMark(reserve: sample.reserve).frame(width: 56).clipped()
                        .opacity(hidden ? 0 : 1)
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }

            private var caption: String {
                if let selection {
                    let date = text.date(selection + 1)
                    return sample.left(after: selection) < 0
                        ? text("Over by \(date)", "Перерасход к \(date)")
                        : text("Left after \(date)", "Осталось после \(date)")
                }
                if hidden { return text("Everyday", "Повседневное") }
                return over
                    ? text("Over in the budget: Everyday", "Перерасход в бюджете: Повседневное")
                    : text("Left until \(text.date(31))", "Осталось до \(text.date(31))")
            }

            private func figure(_ size: LumenMoneyText.Size) -> some View {
                let value = selection.map { sample.left(after: $0) } ?? sample.left
                return HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if value < 0, !hidden {
                        Image(systemName: "exclamationmark.circle").foregroundStyle(negative)
                            .accessibilityHidden(true)
                    }
                    LumenMoneyText(
                        money: LumenLabMonthSample.money(abs(value)), size: size,
                        ink: value < 0 && !hidden ? negative : .primary)
                }
            }

            @ViewBuilder private var perDay: some View {
                if !over, !hidden, selection == nil {
                    Text(
                        verbatim: text(
                            "\(text.amount(sample.perDay)) a day", "\(text.amount(sample.perDay)) в день")
                    )
                    .font(Font.allo(.subheadline)).monospacedDigit().foregroundStyle(Color.primary)
                }
            }

            private var threads: some View {
                VStack(alignment: .leading, spacing: 8) {
                    LumenReserveMark(reserve: sample.reserve, cut: selection)
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.width
                        } action: {
                            width = max($0, 1)
                        }
                        .contentShape(.rect)
                        .gesture(scrub)
                    LumenPeriodAxis(
                        start: LumenLabMonthSample.date(1), end: LumenLabMonthSample.date(31),
                        fraction: sample.reserve.fraction)
                }
            }

            private var scrub: some Gesture {
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        guard !hidden else { return }
                        let index = Int(drag.location.x / width * CGFloat(LumenLabMonthSample.days))
                        selection = min(max(index, 0), LumenLabMonthSample.today - 1)
                    }
                    .onEnded { _ in selection = nil }
            }

            private var noBudget: some View {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(verbatim: text("Left this month", "Осталось в этом месяце"))
                        .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    Spacer(minLength: 4)
                    Button {
                    } label: {
                        Text(verbatim: text("Set a budget", "Задать бюджет"))
                    }
                    .buttonStyle(.actionCapsule)
                }
            }

            private var noRate: some View {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: text("Left until \(text.date(31))", "Осталось до \(text.date(31))"))
                        .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    Text(
                        verbatim: text(
                            "Cannot count: no rate for RUB.", "Не посчитать: нет курса для RUB.")
                    )
                    .font(Font.allo(.body)).fixedSize(horizontal: false, vertical: true)
                    Button {
                    } label: {
                        Text(verbatim: text("Add rate", "Добавить курс"))
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }

        struct LumenLabStubChart: View {
            @Environment(\.locale) private var locale

            var body: some View {
                let text = LumenLabMonthText(locale)
                VStack(alignment: .leading, spacing: 12) {
                    Text(verbatim: text("By day", "По дням")).font(Font.allo(.body, weight: .medium))
                    LumenLabColumns(
                        current: LumenLabMonthSample(state: .calm).monthDaily, previous: nil, highlight: nil)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .lumenCard()
                .accessibilityHidden(true)
            }
        }
    #endif
#endif
