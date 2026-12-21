#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private struct LumenGallery: View {
        let mood: LumenMood
        let amount: String

        var body: some View {
            ZStack(alignment: .top) {
                Lumen.page.ignoresSafeArea()
                LumenBackdrop(mood: mood, animated: true)
                VStack(alignment: .leading, spacing: Lumen.cardGap) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "Difference · Sep 1–24").font(Font.allo(.subheadline)).foregroundStyle(
                            Lumen.secondaryInk)
                        LumenMoneyText(money: money(amount), size: .hero, signed: true)
                        LumenHeroCurrent(lit: mood == .surplus ? 14 : 3, mood: mood, refill: 0).padding(.top, 12)
                    }
                    .padding(.bottom, 12)
                    VStack(alignment: .leading, spacing: 10) {
                        LumenCardHeader(title: "Accounts")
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
            Money.ifValid(text, currency: .eur)
        }
    }

    #Preview("Surplus") { LumenGallery(mood: .surplus, amount: "1979.03") }
    #Preview("Deficit") { LumenGallery(mood: .deficit, amount: "-412.80") }
    #Preview("Neutral") { LumenGallery(mood: .neutral, amount: "0") }
    #Preview("Surplus, dark") { LumenGallery(mood: .surplus, amount: "1979.03").preferredColorScheme(.dark) }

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
                Text(verbatim: title).font(Font.allo(.body, weight: .medium))
                Text(verbatim: "21–24 Sep").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: amount).font(Lumen.figureFont(28, weight: .semibold, relativeTo: .title))
            }
            .lumenCard()
        }
    }

    #Preview("Veil row, dark") { LumenVeilRow().preferredColorScheme(.dark) }
    #Preview("Veil row") { LumenVeilRow() }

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
                                        Text(verbatim: "Rent, 1 May").font(Font.allo(.footnote))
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

    #Preview("Category tiles") {
        HStack {
            ForEach(Array(["Housing", "Eating", "Travel", "Health"].enumerated()), id: \.offset) { _, role in
                let color = Color("OverviewCategory" + role, bundle: .presentation)
                Circle().fill(color).frame(width: 16, height: 16).padding(12)
                    .background(LumenTile(color: color), in: .rect(cornerRadius: Lumen.innerRadius))
            }
        }
        .lumenCard()
        .padding(Lumen.pageMargin)
        .modifier(LumenRootBackdrop(mood: .deficit))
    }
#endif
