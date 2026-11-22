#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    /// The Lumen gallery: each mood of the aurora behind an open hero with its current, with synthetic amounts.
    private struct LumenGallery: View {
        let mood: LumenMood
        let amount: String

        var body: some View {
            ZStack(alignment: .top) {
                Lumen.page.ignoresSafeArea()
                LumenBackdrop(mood: mood, animated: true)
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "Difference · Sep 1–24").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                        LumenMoneyText(money: money(amount), size: .hero, signed: true)
                        LumenHeroCurrent(lit: mood == .surplus ? 14 : 3, mood: mood, refill: 0).padding(.top, 12)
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
    #Preview("Surplus, dark") { LumenGallery(mood: .surplus, amount: "1979.03").preferredColorScheme(.dark) }

    /// The veil rows of a root list above the neutral aurora, with a floating glass element.
    #Preview("List and floating") {
        List {
            Section {
                ForEach(["Rent", "Groceries", "Transport"], id: \.self) { Text(verbatim: $0) }
            }
            .lumenListRows()
        }
        .scrollContentBackground(.hidden)
        .background {
            Lumen.page.ignoresSafeArea()
            LumenBackdrop(mood: .neutral)
        }
        .safeAreaInset(edge: .bottom) {
            Text(verbatim: "Record deleted").padding(16).lumenFloating(cornerRadius: 16)
        }
    }
#endif
