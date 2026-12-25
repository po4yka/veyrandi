#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryRecentList: View {
        let entry: NativeEntrySession
        let date: FinancialDate
        let open: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize

        private var result: Result<[NativeEntryRecentOperation], any Error> {
            guard let book = entry.book else { return .success([]) }
            return Result { try NativeEntryRecentOperation.recent(in: book, asOf: date) }
        }

        var body: some View {
            if case .success(let operations) = result, !operations.isEmpty {
                Section {
                    ForEach(operations, id: \.event.id) { operation in
                        Button {
                            Task {
                                await entry.repeatRecent(operation, date: date, locale: locale)
                                if entry.draftReadState == .ready, entry.draft != nil, !entry.saved { open() }
                            }
                        } label: {
                            HStack(spacing: 12) {
                                if let book = entry.book {
                                    NativeEntityMark(identity: .record(operation.event, in: book))
                                }
                                if dynamicTypeSize.isAccessibilitySize {
                                    stackedLabel(operation)
                                } else {
                                    ViewThatFits(in: .horizontal) {
                                        HStack(alignment: .firstTextBaseline) {
                                            VStack(alignment: .leading) {
                                                kind(operation)
                                                source(operation)
                                            }
                                            .fixedSize(horizontal: true, vertical: false)
                                            Spacer()
                                            amount(operation).fixedSize(horizontal: true, vertical: false)
                                        }
                                        stackedLabel(operation)
                                    }
                                }
                            }
                        }
                        .accessibilityIdentifier("native.entry.recent.\(operation.event.id.rawValue.uuidString)")
                        .disabled(entry.busy || entry.draftReadState != .ready)
                    }
                } header: {
                    Text.shell("Repeat recent").foregroundStyle(Lumen.secondaryInk)
                }
            } else if case .failure = result {
                Section { Text.shell("Recent records could not be opened. Manual entry remains available.") }
            }
        }
        private func stackedLabel(_ operation: NativeEntryRecentOperation) -> some View {
            VStack(alignment: .leading) {
                kind(operation)
                amount(operation)
                source(operation)
            }
        }

        private func kind(_ operation: NativeEntryRecentOperation) -> some View {
            Group {
                let names = NativeTransactionRowNames(
                    event: operation.event, book: entry.book, hidden: hidden, localizer: Localizer(locale: locale))
                if let title = names.title {
                    Text(verbatim: title)
                } else {
                    Text.shell(LocalizedStringKey(operation.kind.rawValue.capitalized))
                }
            }
            .foregroundStyle(Color.primary)
        }

        @ViewBuilder private func amount(_ operation: NativeEntryRecentOperation) -> some View {
            if !hidden {
                NativeFigureAmount(
                    money: operation.kind.isIncoming ? operation.amount : operation.amount.negated(),
                    day: operation.event.dates.financialDate,
                    meaning: operation.kind == .income ? .income : .cost, signed: true, parts: refundParts(operation))
            }
        }

        private func refundParts(_ operation: NativeEntryRecentOperation) -> Result<[NativeLifeTimePart], any Error>? {
            guard operation.kind == .refund,
                let principal = operation.event.components.first(where: { $0.purpose == .refund })
            else { return nil }
            return Result {
                try entry.lifeTimeRefunds.parts(
                    component: principal.id, original: operation.amount, date: operation.event.dates.financialDate)
            }
        }

        @ViewBuilder private func source(_ operation: NativeEntryRecentOperation) -> some View {
            if let book = entry.book {
                HStack(spacing: 8) {
                    Text(
                        verbatim: (NativeAccountUnitLabel.textIfInBook(
                            for: .init(spaceID: operation.source.metadata.spaceID, id: operation.source.id),
                            in: book, hidden: hidden, locale: locale))
                            ?? Localizer(locale: locale)("Unavailable")
                    )
                    if let date = NativeFinancialDay.display(operation.event.dates.financialDate) {
                        Text(date, format: .dateTime.month(.abbreviated).day())
                    }
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }

    }
#endif
