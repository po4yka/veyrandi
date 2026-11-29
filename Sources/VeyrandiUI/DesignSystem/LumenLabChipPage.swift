#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    struct LumenLabChipPage: View {
        let light: CGVector

        private static let lead = "The largest share went to"
        private static let amount = "752,50\u{00A0}€"

        var body: some View {
            VStack(alignment: .leading, spacing: 22) {
                if LumenLabLaunch.state == "motion" { LumenLabChipMotionPage(light: light) }
                row("G. Capsule and pool (fourth round)") { native(.pool, .round, tuned: true) }
                ForEach([LumenLabChipLook.trail, .threads, .comb], id: \.self) { look in
                    row(look.title) { identity(look, chip(.housing, "Housing", "house"), light) }
                }
                row("J. At an accessibility text size") {
                    identity(.trail, chip(.housing, "Housing", "house"), light)
                        .environment(\.dynamicTypeSize, .accessibility3)
                }
                if LumenLabLaunch.state != "motion" { LumenLabChipMotionPage(light: light) }
                row("J. Tilt to the leading side") {
                    identity(.trail, chip(.housing, "Housing", "house"), Self.vector(-1))
                }
                row("J. Tilt to the trailing side") {
                    identity(.trail, chip(.housing, "Housing", "house"), Self.vector(1))
                }
                row("J and K. Other hues") {
                    VStack(alignment: .leading, spacing: 10) {
                        identity(.trail, chip(.eating, "Eating out", "utensils"), light)
                        identity(.trail, chip(.transport, "Transport", "bus"), light)
                        identity(.threads, chip(.groceries, "Groceries", "shopping-basket"), light)
                    }
                }
                row("J. Right-to-left") {
                    LumenLabChipSentence(
                        chip: chip(.housing, "السكن", "house"), look: .trail, light: light,
                        lead: "أكبر حصة ذهبت إلى", amount: Self.amount, full: true, gem: .round, tuned: true, bead: true
                    )
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                }
                fourthRound
                thirdRound
                softRound
                secondRound
                firstRound
            }
        }

        @ViewBuilder private var fourthRound: some View {
            row("G. Before: the third round") { native(.pool, .round) }
            row("G. After: the spacing corrected") { native(.pool, .round, tuned: true) }
            row("G. After, soft round gem") { native(.pool, .soft, tuned: true) }
            row("G. After, other hues") {
                VStack(alignment: .leading, spacing: 10) {
                    native(.pool, .round, chip(.eating, "Eating out", "utensils"), tuned: true)
                    native(.pool, .round, chip(.transport, "Transport", "bus"), tuned: true)
                    native(.pool, .round, chip(.groceries, "Groceries", "shopping-basket"), tuned: true)
                }
            }
            row("G. Before, in a line") { account(tuned: false) }
            row("G. After, in a line") { account(tuned: true) }
            row("G. After, right-to-left") {
                LumenLabChipSentence(
                    chip: chip(.housing, "السكن", "house"), look: .pool, light: light,
                    lead: "أكبر حصة ذهبت إلى", amount: Self.amount, full: true, gem: .round, tuned: true
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)
            }
            row("G. After, the name at 0.86 of the sentence size") {
                native(.pool, .round, full: false, tuned: true)
            }
        }

        private func identity(_ look: LumenLabChipLook, _ chip: SummaryChip, _ light: CGVector) -> some View {
            LumenLabChipSentence(
                chip: chip, look: look, light: light, lead: Self.lead, amount: Self.amount, full: true, gem: .round,
                tuned: true, bead: true)
        }

        @ViewBuilder private var thirdRound: some View {
            row("G. Capsule and pool, round gem") { native(.pool, .round) }
            row("G. Capsule and pool, soft round gem") { native(.pool, .soft) }
            row("D. Cast light (second round)") { native(.slab, .tilted) }
            row("G. Other hues, round gem") {
                VStack(alignment: .leading, spacing: 10) {
                    native(.pool, .round, chip(.eating, "Eating out", "utensils"))
                    native(.pool, .round, chip(.transport, "Transport", "bus"))
                    native(.pool, .round, chip(.groceries, "Groceries", "shopping-basket"))
                }
            }
            row("G. Other hues, soft round gem") {
                VStack(alignment: .leading, spacing: 10) {
                    native(.pool, .soft, chip(.eating, "Eating out", "utensils"))
                    native(.pool, .soft, chip(.transport, "Transport", "bus"))
                    native(.pool, .soft, chip(.groceries, "Groceries", "shopping-basket"))
                }
            }
            row("G. Label tone: an account") {
                LumenLabChipSentence(
                    chip: SummaryChip(kind: .account, name: "Main card"), look: .pool, light: light,
                    lead: "Paid from", amount: Self.amount, full: true, gem: .round)
            }
            row("G. Right-to-left") {
                LumenLabChipSentence(
                    chip: chip(.housing, "السكن", "house"), look: .pool, light: light,
                    lead: "أكبر حصة ذهبت إلى", amount: Self.amount, full: true, gem: .round
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)
            }
            row("G. The name at 0.86 of the sentence size") { native(.pool, .round, full: false) }
        }

        private func account(tuned: Bool) -> some View {
            LumenLabChipSentence(
                chip: SummaryChip(kind: .account, name: "Main card"), look: .pool, light: light, lead: "Paid from",
                amount: Self.amount, full: true, gem: .round, tuned: tuned)
        }

        @ViewBuilder private var softRound: some View {
            row("H. Soft light, round gem") { native(.soft, .round) }
            row("H. Soft light, upright tile") { native(.soft, .upright) }
            row("H. Soft light, tilted tile") { native(.soft, .tilted) }
            row("H. Soft light, soft round gem") { native(.soft, .soft) }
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

    extension LumenLabChipPage {
        @ViewBuilder private var secondRound: some View {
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
        }

        private func native(
            _ look: LumenLabChipLook, _ gem: LumenLabChipGem, _ chip: SummaryChip? = nil, full: Bool = true,
            tuned: Bool = false
        ) -> some View {
            LumenLabChipSentence(
                chip: chip ?? self.chip(.housing, "Housing", "house"), look: look, light: light, lead: Self.lead,
                amount: Self.amount, full: full, gem: gem, tuned: tuned)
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
    }
#endif
