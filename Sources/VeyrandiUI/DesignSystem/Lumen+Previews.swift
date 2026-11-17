#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    /// The Lumen gallery: each mood of the aurora behind an open hero, with synthetic amounts.
    private struct LumenGallery: View {
        let mood: LumenMood
        let amount: String

        var body: some View {
            ZStack(alignment: .top) {
                Lumen.page.ignoresSafeArea()
                LumenBackdrop(mood: mood, animated: true).frame(height: 520).ignoresSafeArea()
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(verbatim: "Difference · Sep 1–24").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                        LumenMoneyText(money: money(amount), size: .hero, signed: true)
                        LumenHeroArc(spentShare: mood == .deficit ? 1 : 0.42, today: 0.8, mood: mood, refill: 0)
                    }
                    .padding(.bottom, 12)
                    VStack(alignment: .leading, spacing: 10) {
                        LumenCardHeader(title: "Accounts", symbol: "wallet.bifold")
                        LumenMoneyText(money: money("13801.50"), size: .card)
                        LumenPlaceholder(width: 180)
                    }
                    .lumenCard()
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, Lumen.pageMargin)
                .padding(.top, 140)
            }
        }

        private func money(_ text: String) -> Money? {
            guard let currency = try? Currency(code: "EUR") else { return nil }
            return try? Money(text, currency: currency)
        }
    }

    #Preview("Surplus") { LumenGallery(mood: .surplus, amount: "1979.03") }
    #Preview("Deficit") { LumenGallery(mood: .deficit, amount: "-412.80") }
    #Preview("Neutral") { LumenGallery(mood: .neutral, amount: "0") }
#endif
