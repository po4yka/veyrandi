#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeNoncashDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let positionID: EntityID<NoncashPosition>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var route: NativeNoncashRoute?

        private var position: NoncashPosition? {
            ledger.book?.capital.noncash.first { $0.id == positionID }
        }

        var body: some View {
            LumenList {
                if let position, let day = NativeFinancialDay.current(referenceDate) {
                    content(position, day: day)
                } else {
                    Text.shell("Unavailable").lumenOpenRows()
                }
            }
            .navigationTitle(Text(verbatim: hidden ? "" : position?.definition.name ?? ""))
            .toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.noncash.detail")
            .sheet(item: $route) { route in NativeNoncashForm(route: route, locale: locale) }
        }

        @ViewBuilder private func content(_ position: NoncashPosition, day: FinancialDate) -> some View {
            let current = position.valuation(asOf: day)
            let share = ownedValue(position, day: day)
            Section {
                LabeledContent {
                    OverviewAmount(
                        money: OverviewPresentation.money(share),
                        estimated: OverviewPresentation.wasRounded(share))
                } label: {
                    Text.shell(position.definition.direction == .asset ? "Owned value" : "Owed amount")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.noncash.value")
                if isStale(position, day: day) {
                    Text.shell("This value is older than its freshness limit.")
                        .accessibilityIdentifier("native.noncash.stale")
                }
                if !position.definition.includedInNetWorth {
                    Text.shell("Not included in net worth").accessibilityIdentifier("native.noncash.excluded")
                }
            }
            if position.metadata.state.isActive { actions(position, day: day) }
            NativeNoncashArchiveSection(position: position, day: day)
            history(position, current: current)
        }

        private func ownedValue(_ position: NoncashPosition, day: FinancialDate) -> ExactQuantity? {
            do {
                return try position.ownedValue(asOf: day)
            } catch {
                NativeFailureLog.record("noncash detail owned value", error)
                return nil
            }
        }

        private func isStale(_ position: NoncashPosition, day: FinancialDate) -> Bool {
            do {
                return try position.isStale(asOf: day)
            } catch {
                NativeFailureLog.record("noncash detail staleness", error)
                return false
            }
        }

        private func actions(_ position: NoncashPosition, day: FinancialDate) -> some View {
            Section {
                Button {
                    route = .init(
                        input: .init(spaceID: ledger.spaceID, cutoff: day, direction: .asset, source: position),
                        addsValue: true)
                } label: {
                    Text.shell("Add valuation")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.noncash.addValuation").nativeWriteControl()
                Button {
                    route = .init(
                        input: .init(spaceID: ledger.spaceID, cutoff: day, direction: .asset, source: position),
                        addsValue: false)
                } label: {
                    Text.shell("Edit")
                }
                .accessibilityIdentifier("native.noncash.edit").nativeWriteControl()
            }
        }

        private func correct(_ value: NoncashValuation, of position: NoncashPosition) {
            guard let day = NativeFinancialDay.current(referenceDate) else { return }
            var input = NativeNoncashInput(spaceID: ledger.spaceID, cutoff: day, direction: .asset, source: position)
            input.corrects = value
            route = .init(input: input, addsValue: true)
        }

        private func history(_ position: NoncashPosition, current: NoncashValuation?) -> some View {
            Section {
                ForEach(
                    position.valuations.sorted {
                        $0.date == $1.date ? $0.recordedAt > $1.recordedAt : $0.date > $1.date
                    }
                ) { value in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            if let date = NativeFinancialDay.display(value.date) {
                                Text(date, format: .dateTime.day().month().year())
                            }
                            Spacer(minLength: 8)
                            OverviewAmount(money: value.value)
                        }
                        Text(verbatim: hidden ? Localizer(locale: locale)("Amounts are hidden") : value.source)
                            .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        if value == current {
                            Text.shell("Current valuation").font(.footnote.weight(.semibold))
                        } else if position.replaced(value) {
                            Text.shell("Replaced by a correction").font(.footnote.weight(.semibold))
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.noncash.valuation.\(value.id.uuidString)")
                    if !position.replaced(value), position.metadata.state.isActive {
                        Button {
                            correct(value, of: position)
                        } label: {
                            Text.shell("Correct valuation").frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("native.noncash.correct.\(value.id.uuidString)")
                    }
                }
            } header: {
                Text.shell("Valuation history")
            }
        }
    }

    struct NativeNoncashFacts: View {
        let value: NoncashPosition
        let locale: Locale
        var corrected: NoncashValuation?
        var entered: NoncashValuation?
        @Environment(\.amountsHidden) private var hidden

        private var shown: NoncashValuation? {
            entered ?? value.valuations.map(\.date).max().flatMap { value.valuation(asOf: $0) }
        }

        var body: some View {
            Text(verbatim: hidden ? Localizer(locale: locale)("Account") : value.definition.name)
            Text.shell(value.definition.direction == .asset ? "Asset" : "Liability")
            LabeledContent {
                Text(verbatim: NativePortfolioText.percent(value.definition.ownership, locale: locale))
                    .monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell("Ownership")
            }
            if let latest = shown {
                if let corrected {
                    LabeledContent {
                        OverviewAmount(money: corrected.value)
                    } label: {
                        Text.shell("Original valuation")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.noncash.review.original")
                }
                LabeledContent {
                    OverviewAmount(money: latest.value)
                } label: {
                    corrected == nil ? Text.shell("Valuation") : Text.shell("Corrected valuation")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.noncash.review.value")
                if let date = NativeFinancialDay.display(latest.date) {
                    LabeledContent {
                        Text(date, format: .dateTime.day().month().year()).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Date")
                    }
                }
                LabeledContent {
                    Text(verbatim: hidden ? Localizer(locale: locale)("Amounts are hidden") : latest.source)
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Source")
                }
            }
            Text.shell("Account balances stay unchanged.").font(.footnote)
        }
    }
#endif
