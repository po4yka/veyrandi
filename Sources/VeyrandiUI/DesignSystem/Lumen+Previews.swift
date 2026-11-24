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

    /// Two veil cards in one row, each above a different stop of the surplus aurora at its strongest field in
    /// dark mode. The two cards differ only because the light behind them differs (overview-visual-foundation.md,
    /// Concept). The fields are fixed, so the preview shows the same mixes at each run.
    private struct LumenVeilRow: View {
        @Environment(\.colorScheme) private var colorScheme

        var body: some View {
            let mood = LumenMood.surplus
            let part = LumenBackdrop.crown * (colorScheme == .dark ? LumenBackdrop.dark : 1)
            let fields = zip(mood.stops, mood.limits(colorScheme)).map { $0.opacity($1 * part) }
            ZStack {
                Lumen.page.ignoresSafeArea()
                HStack(spacing: 0) {
                    fields[0]
                    fields[2]
                }
                .ignoresSafeArea()
                HStack(spacing: Lumen.cardGap) {
                    tile("Week", amount: "190,72 €")
                    tile("Top spending", amount: "143,70 €")
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Lumen.pageMargin)
            }
        }

        private func tile(_ title: String, amount: String) -> some View {
            VStack(alignment: .leading, spacing: 10) {
                Text(verbatim: title).font(.headline)
                Text(verbatim: "21–24 Sep").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: amount).font(Lumen.figureFont(28, weight: .semibold, relativeTo: .title))
            }
            .lumenCard()
        }
    }

    #Preview("Veil row, dark") { LumenVeilRow().preferredColorScheme(.dark) }
    #Preview("Veil row") { LumenVeilRow() }

    /// The weak neutral aurora on the near-black page: the field shows no bands, and the dither shows no grain.
    /// A list section shows its lit edge.
    #Preview("Neutral light, dark") {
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
        .preferredColorScheme(.dark)
    }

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

    /// A pushed page: the neutral light moves with the page in a push and a pop. Two floating elements at one
    /// edge share one glass container: a block with two lines and a capsule with one line.
    #Preview("Pushed page and glass forms") {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        List {
                            Section {
                                ForEach(["Amount", "Date", "Account"], id: \.self) { Text(verbatim: $0) }
                            }
                            .lumenListRows()
                        }
                        .lumenPage()
                        .safeAreaInset(edge: .bottom) {
                            LumenFloatingGroup {
                                VStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(verbatim: "Record deleted")
                                        Text(verbatim: "Rent, 1 May").font(.footnote)
                                            .foregroundStyle(Lumen.secondaryInk)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(16).lumenFloating(.block)
                                    Text(verbatim: "Shared with Anna").padding(.horizontal, 16).padding(.vertical, 12)
                                        .lumenFloating(.line)
                                }
                                .padding(.horizontal, 16)
                            }
                        }
                    } label: {
                        Text(verbatim: "Rent")
                    }
                }
                .lumenListRows()
            }
            .modifier(LumenRootBackdrop(mood: .surplus))
        }
    }

    /// A sheet: the system sheet background with no light, and each form section on the veil.
    #Preview("Sheet sections") {
        Color.clear
            .modifier(LumenRootBackdrop(mood: .neutral))
            .sheet(isPresented: .constant(true)) {
                Form {
                    Section {
                        ForEach(["Amount", "Date", "Account"], id: \.self) { Text(verbatim: $0) }
                    }
                    .lumenListRows()
                }
                .lumenSheet()
            }
    }

    /// The tile of each category color: the opaque card color with the color mixed in.
    #Preview("Category tiles") {
        HStack {
            ForEach(Array(["Housing", "Eating", "Travel", "Health"].enumerated()), id: \.offset) { _, role in
                let color = Color("OverviewCategory" + role, bundle: .module)
                Circle().fill(color).frame(width: 16, height: 16).padding(12)
                    .background(LumenTile(color: color), in: .rect(cornerRadius: Lumen.innerRadius))
            }
        }
        .lumenCard()
        .padding(Lumen.pageMargin)
        .modifier(LumenRootBackdrop(mood: .deficit))
    }
#endif
