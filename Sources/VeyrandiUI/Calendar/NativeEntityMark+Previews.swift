#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeMarkGallery: View {
        let days: [NativePlannedDay]
        let today: FinancialDate

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                ForEach([NativeEntityMark.Form.row, .ring, .disc, .lead], id: \.self) { form in
                    HStack(spacing: 8) {
                        ForEach(Self.identities, id: \.self) { NativeEntityMark(identity: $0, form: form) }
                    }
                }
                HStack(spacing: 6) {
                    ForEach(days.indices, id: \.self) { index in
                        NativeCalendarDayTile(
                            day: days[index], today: today, isSelected: index == 1, select: {})
                    }
                }
                NativeRankShareStrip(percents: [52, 30, 18])
                SummarySentence(
                    chip: .init(
                        kind: .category(Self.category, color: OverviewColors.category(.groceries)),
                        name: "Groceries", glyph: "shopping-basket"),
                    trailing: ".", size: .card
                ) { chip in
                    let amount = Text(verbatim: "€12.50").foregroundStyle(Color.primary)
                    return Text("Over by \(amount) in \(chip).", bundle: Bundle.veyrandiUI)
                }
                NativeCoverSticker(mid: Color("ShellCoverMid", bundle: .presentation)).background(
                    Color("ShellCoverDeep", bundle: .presentation))
            }
            .padding()
            .frame(width: 390)
        }

        private static let category = EntityID<VeyrandiCore.Category>()
        private static let identities: [NativeEntityIdentity] = [
            .category(category, .shoppingBasket, .groceries), .category(.init(), .bus, .transport), .uncategorized,
            .income, .transfer,
            .subscription(.subscriptions), .subscription(nil),
            .subscription(.subscriptions, service: NativeServiceCatalog.brand("netflix")),
            .subscription(nil, service: NativeServiceCatalog.brand("spotify")),
            .subscription(nil, service: NativeServiceCatalog.all.first { $0.mark == nil }),
        ]
        static func fixture() throws -> NativeMarkGallery {
            let today = try FinancialDate(year: 2026, month: 10, day: 3)
            func item(_ name: String, _ amount: String, _ identity: NativeEntityIdentity?, day: Int) throws
                -> NativePlannedItem
            {
                let date = try FinancialDate(year: 2026, month: 10, day: day)
                return .init(
                    source: identity == nil ? .subscription(.init()) : .payment(plan: .init(), slot: date),
                    name: name, date: date, amount: try Money(amount, currency: Currency.eur), isEstimate: false,
                    status: nil, identity: identity)
            }
            let days = try [
                NativePlannedDay(date: .init(year: 2026, month: 10, day: 1), items: []),
                .init(
                    date: .init(year: 2026, month: 10, day: 3),
                    items: [
                        item("Rent", "12.00", .category(category, .house, .housing), day: 3),
                        item("Service", "8.00", nil, day: 3),
                    ]),
                .init(date: .init(year: 2026, month: 10, day: 4), items: [item("Service", "8.00", nil, day: 4)]),
                .init(date: .init(year: 2026, month: 10, day: 5), items: []),
            ]
            return NativeMarkGallery(days: days, today: today)
        }
    }

    #Preview("Marks") {
        NativePreviewFixture {
            try NativeMarkGallery.fixture()
        } content: {
            $0
        }
    }
    #Preview("Marks dark") {
        NativePreviewFixture {
            try NativeMarkGallery.fixture()
        } content: {
            $0.preferredColorScheme(.dark)
        }
    }
#endif
