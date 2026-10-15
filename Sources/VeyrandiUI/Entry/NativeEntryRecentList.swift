#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryRecentList: View {
        let entry: NativeEntrySession
        let date: FinancialDate
        let open: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var result: Result<[NativeEntryRecentOperation], any Error> {
            guard let book = entry.ledger.book else { return .success([]) }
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
                            VStack(alignment: .leading) {
                                if hidden {
                                    Text.shell("Recent record")
                                } else {
                                    Text.shell(LocalizedStringKey(operation.kind.rawValue.capitalized))
                                    Text(verbatim: Localizer(locale: locale).money(operation.amount)).monospacedDigit()
                                }
                                if let book = entry.ledger.book {
                                    Text(
                                        verbatim: (try? NativeAccountUnitLabel.text(
                                            for: .init(
                                                spaceID: operation.source.metadata.spaceID, id: operation.source.id),
                                            in: book, hidden: hidden, locale: locale))
                                            ?? Localizer(locale: locale)("Unavailable")
                                    ).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .accessibilityIdentifier("native.entry.recent.\(operation.event.id.rawValue.uuidString)")
                        .disabled(entry.busy || entry.draftReadState != .ready)
                    }
                } header: {
                    Text.shell("Repeat recent")
                }
            } else if case .failure = result {
                Section { Text.shell("Recent records could not be opened. Manual entry remains available.") }
            }
        }
    }
#endif
