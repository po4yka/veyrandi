#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Saves a change to the extras of one trip against the current Overview revision.
    @MainActor
    struct NativeTripExtrasWriter {
        let content: NativeOverviewContentSession?
        let read: FinancialEngineRead?

        func save(_ trip: NativeOverviewTrip, extras: NativeTripExtras) async -> Bool {
            guard let content, let read, let revision = content.value?.revision,
                let proposed = try? trip.with(extras: extras)
            else { return false }
            return await content.saveTrip(proposed, read: read, expectedRevision: revision)
        }
    }

    enum NativeTripTravel {
        /// The default account of a new trip record: an active account in the travel currency. The account picker
        /// stays the override.
        static func unit(
            _ tripID: UUID, trips: [NativeOverviewTrip]?, book: LedgerBook?
        ) -> ScopedReference<AccountUnit>? {
            guard let currency = trips?.first(where: { $0.id == tripID })?.extras.travelCurrency,
                let unit = book?.units.first(where: { unit in
                    unit.currency == currency && unit.metadata.state.isActive
                        && book?.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive } == true
                })
            else { return nil }
            return .init(spaceID: unit.metadata.spaceID, id: unit.id)
        }
    }

    /// The spent amount in the travel currency, as an estimate with its rate date; no rate shows a gap, never a
    /// rate of one (F-052). The records keep their own currency.
    struct NativeTripTravelTotal: View {
        let spent: Money
        let travel: Currency?
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale

        var body: some View {
            if let travel, travel != spent.currency {
                LabeledContent {
                    Group {
                        if let value = conversion(to: travel) {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(verbatim: "≈\u{00A0}" + Localizer(locale: locale).money(value.converted))
                                if let day = value.rateDate.flatMap(NativeFinancialDay.display) {
                                    Text(day, format: .dateTime.day().month().year()).font(.caption)
                                }
                            }
                        } else {
                            Text.shell("No rate")
                        }
                    }
                    .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("In travel currency")
                }
                .accessibilityIdentifier("native.overview.trip.travelTotal")
            }
        }

        private func conversion(to target: Currency) -> NativeConversion? {
            guard let today = NativeFinancialDay.from(Date()) else { return nil }
            return try? NativeCurrencyConverter.convert(
                spent, to: target, rates: currency?.value?.activeRates ?? [], today: today)
        }
    }

    /// Travel currency and the converter for one trip. The travel currency is a default for new records of the trip.
    struct NativeTripTravelSection: View {
        let trip: NativeOverviewTrip
        let present: (NativeTripSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeCurrencySession) private var currency
        @State private var failed = false

        var body: some View {
            Section {
                Picker(selection: travelBinding) {
                    Text.shell("Not selected").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.overview.trip.travelCurrency")
                } label: {
                    Text.shell("Travel currency")
                }
                .pickerStyle(.navigationLink)
                .disabled(content?.isSaving != false)
                .accessibilityIdentifier("native.overview.trip.travelCurrency")
                Button {
                    present(
                        .converter(
                            source: trip.extras.travelCurrency ?? trip.definition.budget.currency,
                            target: currency?.value?.reportingCurrency))
                } label: {
                    Text.shell("Currency converter")
                }
                .accessibilityIdentifier("native.overview.trip.converter")
                if failed { Text.shell("The change could not be saved. Try again.") }
            } header: {
                Text.shell("Travel").foregroundStyle(Lumen.secondaryInk)
            } footer: {
                Text.shell("New records of this trip use an account in the travel currency when one exists.")
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var travelBinding: Binding<String?> {
            Binding(
                get: { trip.extras.travelCurrency?.code },
                set: { code in
                    let chosen = code.flatMap { try? Currency(code: $0) }
                    let extras = NativeTripExtras(
                        travelCurrency: chosen, sharing: trip.extras.sharing, categoryPlan: trip.extras.categoryPlan)
                    Task {
                        failed = await !NativeTripExtrasWriter(content: content, read: ledger.financialRead)
                            .save(trip, extras: extras)
                    }
                })
        }
    }
#endif
