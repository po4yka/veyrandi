#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct BalanceHistoryPreview {
        let opening: AccountOpening
        let history: NativeBalanceHistory

        init(start: (Int, Int), opening amount: String, changes: [(Int, Int, String)]) throws {
            let space = SpaceID()
            let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 1_790_000_000))
            let account = try Account(metadata: metadata, name: "Bank", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
            var day = try FinancialDate(year: 2026, month: start.0, day: start.1)
            let last = try FinancialDate(year: 2026, month: 9, day: 24)
            var balance = try Money(amount, currency: .eur)
            opening = try AccountOpening(metadata: metadata, unit: unit, amount: balance, date: day)
            var points: [NativeBalanceHistoryPoint] = []
            while day <= last {
                for change in changes where change.0 == day.month && change.1 == day.day {
                    balance = try balance.adding(Money(change.2, currency: .eur))
                }
                points.append(NativeBalanceHistoryPoint(day: day, balance: balance, isCurrent: day.month == 9))
                day = try day.adding(days: 1)
            }
            history = NativeBalanceHistory(points: points)
        }

        static var level: Self {
            get throws { try Self(start: (4, 1), opening: "8700.00", changes: []) }
        }

        static var oneRecord: Self {
            get throws { try Self(start: (4, 1), opening: "8700.00", changes: [(9, 20, "-1200.00")]) }
        }

        static var records: Self {
            get throws {
                try Self(
                    start: (7, 20), opening: "3200.00",
                    changes: [(8, 5, "-800.00"), (8, 18, "500.00"), (9, 4, "-1900.00"), (9, 15, "2400.00")])
            }
        }

        static var overdrawn: Self {
            get throws { try Self(start: (9, 1), opening: "300.00", changes: [(9, 8, "-420.00")]) }
        }

        static var openedToday: Self {
            get throws { try Self(start: (9, 24), opening: "2000.00", changes: []) }
        }
    }

    private struct BalanceHistoryPreviewHost: View {
        let preview: BalanceHistoryPreview
        var isAvailable = true

        var body: some View {
            List {
                NativeBalanceHistorySection(
                    balance: preview.history.latest?.balance, currency: .eur, today: preview.history.latest?.day,
                    opening: preview.opening, load: isAvailable ? .loaded(preview.history, checks: 0) : .unavailable)
            }
        }
    }

    #Preview("Without records") {
        NativePreviewFixture {
            try BalanceHistoryPreview.level
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
    }

    #Preview("One record") {
        NativePreviewFixture {
            try BalanceHistoryPreview.oneRecord
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
    }

    #Preview("Many records") {
        NativePreviewFixture {
            try BalanceHistoryPreview.records
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
    }

    #Preview("Crosses zero") {
        NativePreviewFixture {
            try BalanceHistoryPreview.overdrawn
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
    }

    #Preview("Opened today") {
        NativePreviewFixture {
            try BalanceHistoryPreview.openedToday
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
    }

    #Preview("Unavailable") {
        NativePreviewFixture {
            try BalanceHistoryPreview.records
        } content: {
            BalanceHistoryPreviewHost(preview: $0, isAvailable: false)
        }
    }

    #Preview("Amounts hidden") {
        NativePreviewFixture {
            try BalanceHistoryPreview.records
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
        .environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        NativePreviewFixture {
            try BalanceHistoryPreview.records
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
        .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        NativePreviewFixture {
            try BalanceHistoryPreview.records
        } content: {
            BalanceHistoryPreviewHost(preview: $0)
        }
        .environment(\.dynamicTypeSize, .accessibility3)
    }
#endif
