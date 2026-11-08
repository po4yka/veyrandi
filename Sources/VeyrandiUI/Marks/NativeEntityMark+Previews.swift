#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic marks, tiles, chips, and stickers for review. The day holds 12.00 EUR and 8.00 EUR, 20.00 EUR in all.
    struct NativeMarkGallery: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                ForEach([NativeEntityMark.Form.tile, .ring, .disc, .lead], id: \.self) { form in
                    HStack(spacing: 8) {
                        ForEach(Self.identities, id: \.self) { NativeEntityMark(identity: $0, form: form) }
                    }
                }
                HStack(spacing: 6) {
                    ForEach(Self.days.indices, id: \.self) { index in
                        NativeCalendarDayTile(
                            day: Self.days[index], today: Self.today, isSelected: index == 1, select: {})
                    }
                }
                NativeRankShareStrip(percents: [52, 30, 18])
                SummarySentence(
                    chip: .init(
                        kind: .category(Self.category, color: OverviewColors.category(.groceries)),
                        name: "Groceries", glyph: "shopping-basket"),
                    trailing: ".", size: .card
                ) { chip in
                    let amount = Text(verbatim: "€12.50").foregroundStyle(.primary)
                    return Text("Over by \(amount) in \(chip).", bundle: VeyrandiTypography.localizationBundle)
                }
                NativeCoverSticker(mid: Color("ShellCoverMid", bundle: .module)).background(
                    Color("ShellCoverDeep", bundle: .module))
            }
            .padding()
            .frame(width: 390)
            .background(Color(uiColor: .systemBackground))
        }

        private static let category = EntityID<VeyrandiCore.Category>()
        private static let identities: [NativeEntityIdentity] = [
            .category(category, .shoppingBasket, .groceries), .category(.init(), .bus, .transport), .uncategorized,
            .income, .transfer,
            .subscription(.subscriptions), .subscription(nil),
        ]
        private static var today: FinancialDate {
            guard let date = try? FinancialDate(year: 2026, month: 10, day: 3) else { preconditionFailure("date") }
            return date
        }
        private static var days: [NativePlannedDay] {
            func item(_ name: String, _ amount: String, _ identity: NativeEntityIdentity?, day: Int) throws
                -> NativePlannedItem
            {
                let date = try FinancialDate(year: 2026, month: 10, day: day)
                return .init(
                    source: identity == nil ? .subscription(.init()) : .payment(plan: .init(), slot: date),
                    name: name, date: date, amount: try Money(amount, currency: .eur), isEstimate: false, status: nil,
                    identity: identity)
            }
            let days = try? [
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
            return days ?? []
        }
    }

    #Preview("Marks") { NativeMarkGallery() }
    #Preview("Marks dark") { NativeMarkGallery().preferredColorScheme(.dark) }
#endif
