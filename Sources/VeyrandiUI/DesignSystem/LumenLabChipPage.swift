#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct LumenLabChipPage: View {
        private struct Sample {
            let chip: SummaryChip
            let spent: String
            let amount: String

            init(_ color: CategoryColor, _ name: String, _ glyph: String, spent: String, amount: String) {
                chip = SummaryChip(
                    kind: .category(EntityID(), color: OverviewColors.category(color)), name: name, glyph: glyph)
                self.spent = spent
                self.amount = amount
            }
        }

        private static let samples = [
            Sample(.housing, "Housing", "house", spent: "1.430,97", amount: "752,50"),
            Sample(.groceries, "Groceries", "shopping-basket", spent: "1.430,97", amount: "310,00"),
            Sample(.eating, "Eating out", "utensils", spent: "986,40", amount: "184,20"),
            Sample(.transport, "Transport", "bus", spent: "640,00", amount: "96,00"),
            Sample(.health, "Health", "heart-pulse", spent: "640,00", amount: "58,90"),
        ]

        @State private var step = 0

        var body: some View {
            VStack(alignment: .leading, spacing: 22) {
                castRow
                row("Each hue") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Self.samples, id: \.chip) { short($0.chip, amount: $0.amount) }
                    }
                }
                row("Label tone: an account, and a title chip") {
                    SummarySentence(chip: SummaryChip(kind: .account, name: "Main card"), trailing: ".") { chip in
                        Text("\(Text(verbatim: "Paid from")) \(chip).")
                    }
                    SummarySentence(chip: Self.samples[0].chip) { $0 }
                }
                row("Card size") {
                    SummarySentence(chip: Self.samples[1].chip, trailing: ".", size: .card) { chip in
                        Text("\(Text(verbatim: "Over by")) \(money("48,10")) \(Text(verbatim: "in")) \(chip).")
                    }
                }
                row("An accessibility text size") {
                    short(Self.samples[0].chip, amount: "752,50").environment(\.dynamicTypeSize, .accessibility3)
                }
                row("Right-to-left") {
                    SummarySentence(chip: Self.samples[0].chip.named("السكن"), trailing: ":") { chip in
                        Text("\(Text(verbatim: "أكبر حصة ذهبت إلى")) \(chip): \(money("752,50")).")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
                }
                row("A name that does not fit on one line") {
                    short(Self.samples[0].chip.named("Household, utilities and home insurance"), amount: "752,50")
                }
            }
        }

        private var castRow: some View {
            row("The category changes: the cast") {
                largest(Self.samples[step % Self.samples.count])
                Button {
                    step += 1
                } label: {
                    Text(verbatim: "Change the category")
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("lumenLab.chip.cast")
                Button {
                    withAnimation(Motion.fade) { step += 1 }
                } label: {
                    Text(verbatim: "Change in an animation of the caller")
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("lumenLab.chip.castAnimated")
            }
        }

        private func money(_ amount: String) -> Text {
            Text(verbatim: amount + "\u{00A0}€").foregroundStyle(Color.primary).monospacedDigit()
        }

        private func largest(_ sample: Sample) -> some View {
            SummarySentence(chip: sample.chip, trailing: ":") { chip in
                let lead = Text(verbatim: "The largest share went to")
                return Text(
                    "\(Text(verbatim: "You spent")) \(money(sample.spent)). \(lead) \(chip): \(money(sample.amount)).")
            }
        }

        private func short(_ chip: SummaryChip, amount: String) -> some View {
            SummarySentence(chip: chip, trailing: ":") { text in
                Text("\(Text(verbatim: "The largest share went to")) \(text): \(money(amount)).")
            }
        }

        private func row(_ title: String, @ViewBuilder content: () -> some View) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                content()
            }
        }
    }

    extension SummaryChip {
        fileprivate func named(_ name: String) -> SummaryChip { SummaryChip(kind: kind, name: name, glyph: glyph) }
    }
#endif
