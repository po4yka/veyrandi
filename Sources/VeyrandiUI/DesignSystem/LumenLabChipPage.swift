#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    struct LumenLabChipPage: View {
        let light: CGVector

        private static let lead = "The largest share went to"
        private static let amount = "752,50\u{00A0}€"

        var body: some View {
            VStack(alignment: .leading, spacing: 22) {
                ForEach([LumenLabChipLook.pool, .slab], id: \.self) { look in
                    row(look.title) { sentence(look, chip(.housing, "Housing", "house"), light) }
                }
                row("D. Cast light, the name at the sentence size") {
                    LumenLabChipSentence(
                        chip: chip(.housing, "Housing", "house"), look: .slab, light: light, lead: Self.lead,
                        amount: Self.amount, full: true)
                }
                ForEach([LumenLabChipLook.share, .thread], id: \.self) { look in
                    row(look.title) { sentence(look, chip(.housing, "Housing", "house"), light) }
                }
                row("D. Tilt to the leading side") {
                    sentence(.slab, chip(.housing, "Housing", "house"), Self.vector(-1))
                }
                row("D. Tilt to the trailing side") {
                    sentence(.slab, chip(.housing, "Housing", "house"), Self.vector(1))
                }
                row("D and F. Other hues") {
                    VStack(alignment: .leading, spacing: 10) {
                        sentence(.slab, chip(.eating, "Eating out", "utensils"), light)
                        sentence(.slab, chip(.transport, "Transport", "bus"), light)
                        sentence(.thread, chip(.groceries, "Groceries", "shopping-basket"), light)
                    }
                }
                row("D. Label tone: an account") {
                    LumenLabChipSentence(
                        chip: SummaryChip(kind: .account, name: "Main card"), look: .slab, light: light,
                        lead: "Paid from", amount: Self.amount)
                }
                row("D. Right-to-left") {
                    LumenLabChipSentence(
                        chip: chip(.housing, "السكن", "house"), look: .slab, light: light,
                        lead: "أكبر حصة ذهبت إلى", amount: Self.amount
                    )
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                }
                firstRound
            }
        }

        @ViewBuilder private var firstRound: some View {
            row("Today: the sticker") { today(.sticker) }
            row("Today: the gem prototype") { today(.gem) }
            ForEach([LumenLabChipLook.crescent, .open], id: \.self) { look in
                row(look.title) { sentence(look, chip(.housing, "Housing", "house"), light) }
            }
            row("B. Tilt to the leading side") {
                sentence(.crescent, chip(.housing, "Housing", "house"), Self.vector(-1))
            }
            row("B. Tilt to the trailing side") {
                sentence(.crescent, chip(.housing, "Housing", "house"), Self.vector(1))
            }
            row("B. Other hues") {
                VStack(alignment: .leading, spacing: 10) {
                    sentence(.crescent, chip(.eating, "Eating out", "utensils"), light)
                    sentence(.crescent, chip(.transport, "Transport", "bus"), light)
                    sentence(.crescent, chip(.groceries, "Groceries", "shopping-basket"), light)
                }
            }
            row("B. Label tone: an account") {
                LumenLabChipSentence(
                    chip: SummaryChip(kind: .account, name: "Main card"), look: .crescent, light: light,
                    lead: "Paid from", amount: Self.amount)
            }
            row("B. Right-to-left") {
                LumenLabChipSentence(
                    chip: chip(.housing, "السكن", "house"), look: .crescent, light: light,
                    lead: "أكبر حصة ذهبت إلى",
                    amount: Self.amount
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)
            }
        }

        static func vector(_ tilt: Double) -> CGVector {
            let turn = (15 + 20 * tilt) * Double.pi / 180
            return CGVector(dx: sin(turn), dy: cos(turn))
        }

        private func chip(_ color: CategoryColor, _ name: String, _ glyph: String) -> SummaryChip {
            SummaryChip(kind: .category(EntityID(), color: OverviewColors.category(color)), name: name, glyph: glyph)
        }

        private func sentence(_ look: LumenLabChipLook, _ chip: SummaryChip, _ light: CGVector) -> some View {
            LumenLabChipSentence(chip: chip, look: look, light: light, lead: Self.lead, amount: Self.amount)
        }

        private func today(_ treatment: SummaryChipTreatment) -> some View {
            SummarySentence(chip: chip(.housing, "Housing", "house"), trailing: "") { chip in
                let money = Text(verbatim: Self.amount).foregroundStyle(.primary).monospacedDigit()
                return Text("\(Text(verbatim: Self.lead)) \(chip) \(money).")
            }
            .environment(\.summaryChipTreatment, treatment)
            .environment(\.lumenLight, light)
        }

        private func row(_ title: String, @ViewBuilder content: () -> some View) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title).font(.caption).foregroundStyle(Lumen.secondaryInk)
                content()
            }
        }
    }
#endif
