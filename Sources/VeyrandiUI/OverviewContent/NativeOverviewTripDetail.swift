#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewTripDetail: View {
        let tripID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeTripZoom) private var zoom
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        @State private var editing = false
        @State private var removing = false
        @State private var removalRevision: Revision?
        @State private var failed = false
        @State private var costAttempt: UInt = 0
        @State private var sheet: NativeTripSheet?
        @State private var planning = false
        private var trip: NativeOverviewTrip? { content?.value?.trips.first { $0.id == tripID } }
        var body: some View {
            NativeOverviewTripCostView(trip: trip, attempt: costAttempt) { current, loading in
                screen(projection: current, loading: loading)
            }
            .lumenPage()
            .sheet(isPresented: $planning) { if let trip { NativeTripCategoryPlanEditor(trip: trip) } }
            .nativeTripZoomDestination(tripID, in: zoom)
        }

        private func screen(projection: NativeOverviewTripProjection?, loading: Bool) -> some View {
            List {
                Group {
                    if let trip {
                        Section { NativeOverviewContextCover(trip: trip, today: today).listRowInsets(EdgeInsets()) }
                        facts(trip, projection: projection, loading: loading)
                        NativeTripCategoryPlanSection(trip: trip, editing: $planning)
                        sources(trip, projection: projection)
                        NativeTripTravelSection(trip: trip) { sheet = $0 }
                        NativeTripBalanceSection(trip: trip) { sheet = $0 }
                        actions(trip, revision: content?.value?.revision)
                    } else {
                        Text.shell("This trip or event is no longer available.")
                    }
                    if failed { Text.shell("The change could not be saved. Try again.") }
                }
                .lumenListRows()
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(trip?.definition.name ?? "", hidden: hidden)))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if trip != nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            editing = true
                        } label: {
                            Text.shell("Edit")
                        }
                        .accessibilityIdentifier("native.overview.trip.edit").nativeWriteControl()
                    }
                }
            }
            .sheet(isPresented: $editing) { NativeOverviewTripEditor(original: trip, now: ledger.now()) }
            .sheet(item: $sheet) { $0 }
            .confirmationDialog(Text.shell("Remove this trip or event?"), isPresented: $removing) {
                Button(role: .destructive) {
                    Task {
                        guard let removalRevision else { failed = true; return }
                        if await content?.removeTrip(id: tripID, expectedRevision: removalRevision) == true {
                            dismiss()
                        } else {
                            failed = true
                        }
                    }
                } label: {
                    Text.shell("Remove trip or event")
                }
            } message: {
                Text.shell("Linked records stay in their accounts.")
            }
            .accessibilityIdentifier("native.overview.trip.detail")
        }

        private func planned(_ budget: Money, time: (shown: String, spoken: String)?) -> some View {
            let money = Localizer(locale: locale).money(budget)
            return LabeledContent {
                Text(verbatim: time?.shown ?? money).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityLabel(Text(verbatim: time?.spoken ?? money))
            } label: {
                Text.shell("Planned budget")
            }
        }

        private func facts(
            _ trip: NativeOverviewTrip, projection: NativeOverviewTripProjection?, loading: Bool
        ) -> some View {
            let (plannedTime, spentTime) = times(trip, projection: projection)
            return Section {
                if let day = projection?.day, !hidden {
                    NativeTripDayLead(
                        day: day, today: today, ends: trip.definition.dates.end, estimated: approximate(projection))
                    ForEach(projection?.largeExpenses ?? []) { expense in
                        NativeTripLargeExpenseRow(
                            expense: expense, today: today, estimated: approximate(projection)
                        ) {
                            sheet = .largeExpense(trip, expense, estimated: approximate(projection))
                        }
                    }
                } else if !loading {
                    NativeTripSentence(trip: trip, projection: projection, today: today)
                }
                NativeOverviewDateRange(period: trip.definition.dates)
                if !hidden {
                    planned(trip.definition.budget, time: plannedTime)
                    if loading {
                        LabeledContent {
                            Text(verbatim: "000 000")
                        } label: {
                            Text.shell("Spent")
                        }
                        .lumenPlaceholder()
                        .lumenHold()
                    } else if let spent = projection?.spent {
                        spentRows(trip, projection: projection, spent: spent, time: spentTime)
                    } else {
                        Text.shell("Linked record costs are incomplete.")
                        Button {
                            costAttempt &+= 1
                        } label: {
                            Text.shell("Retry")
                        }
                        .buttonStyle(.actionCapsule)
                    }
                }
                if trip.isClosed { Text.shell("Closed") }
            }
        }

        private func sources(_ trip: NativeOverviewTrip, projection: NativeOverviewTripProjection?) -> some View {
            Section {
                Button {
                    editing = true
                } label: {
                    Text.shell("Link existing records")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.overview.trip.link")
                Button {
                    if content?.beginEntry(tripID: trip.id) == true {
                        shell.present(.add, from: "native.overview.trip.addRecord")
                    }
                } label: {
                    Text.shell("Add a record")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.overview.trip.addRecord").nativeWriteControl()
                .returnSheetFocus(destination: routeRoot, origin: "native.overview.trip.addRecord")
                .disabled(trip.isClosed)
                ForEach(linkedRecords(trip), id: \.id) { event in
                    Button {
                        shell.open(
                            .transactionEvent(
                                root: routeRoot, spaceID: ledger.spaceID.rawValue, eventID: event.id.rawValue))
                    } label: {
                        NativeTransactionRow(event: event)
                    }
                    .buttonStyle(.plain)
                }
                if trip.linkedEventIDs.isEmpty { Text.shell("No linked records yet") }
                if projection?.unavailableEventIDs.isEmpty == false {
                    Text.shell("Some linked records are no longer available.")
                }
            } header: {
                Text.shell("Linked records").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func actions(_ trip: NativeOverviewTrip, revision: Revision?) -> some View {
            Section {
                Button {
                    Task { await toggleClosed(trip, revision: revision) }
                } label: {
                    Text.shell(trip.isClosed ? "Reopen trip or event" : "Close trip or event")
                }
                .buttonStyle(.actionCapsule)
                .disabled(content?.isSaving != false)
                Button(role: .destructive) {
                    removalRevision = revision
                    removing = true
                } label: {
                    Text.shell("Remove trip or event")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.overview.trip.remove").nativeWriteControl()
            }
        }

        private func linkedRecords(_ trip: NativeOverviewTrip) -> [LedgerEvent] {
            ledger.book?.events.filter {
                trip.linkedEventIDs.contains($0.id.rawValue) && $0.metadata.state.hasFinancialEffect
            } ?? []
        }

        private func toggleClosed(_ trip: NativeOverviewTrip, revision: Revision?) async {
            guard let revision, let read = ledger.financialRead,
                let proposed = trip.togglingClosedIfAvailable()
            else { failed = true; return }
            failed = await content?.saveTrip(proposed, read: read, expectedRevision: revision) != true
        }
    }

    extension NativeOverviewTripDetail {
        fileprivate var today: FinancialDate? { ledger.financialDay(referenceDate) }
        fileprivate var clockDay: FinancialDate? { NativeFinancialDay.from(ledger.now()) }

        fileprivate typealias Shown = (shown: String, spoken: String)

        fileprivate func times(
            _ trip: NativeOverviewTrip, projection: NativeOverviewTripProjection?
        ) -> (planned: Shown?, spent: Shown?) {
            let time = figures.trip(trip, projection, today: today, estimated: approximate(projection))
            return (time?.limit.text, time?.spent.text)
        }

        fileprivate func approximate(_ projection: NativeOverviewTripProjection?) -> Bool {
            projection.map { $0.isEstimated || $0.spent?.quantization.wasRounded == true } ?? false
        }

        @ViewBuilder fileprivate func spentRows(
            _ trip: NativeOverviewTrip, projection: NativeOverviewTripProjection?, spent: QuantizedMoney, time: Shown?
        ) -> some View {
            LabeledContent {
                if let time {
                    Text(verbatim: time.shown).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityLabel(Text(verbatim: time.spoken))
                } else {
                    Text(
                        verbatim: (approximate(projection) ? "≈\u{00A0}" : "")
                            + Localizer(locale: locale).money(spent.money)
                    )
                    .foregroundStyle(Lumen.secondaryInk)
                }
            } label: {
                Text.shell("Spent")
            }
            if projection?.day != nil { left(trip, projection: projection) }
            if projection?.isEstimated == true { Text.shell("Estimate") }
            NativeTripTravelTotal(spent: spent.money, travel: trip.extras.travelCurrency, today: clockDay)
            if projection?.uncountedEventIDs.isEmpty == false {
                Text.shell("Records dated after today or excluded from reports are not counted.")
                    .accessibilityIdentifier("native.overview.trip.uncounted")
            }
        }

        @ViewBuilder fileprivate func left(
            _ trip: NativeOverviewTrip, projection: NativeOverviewTripProjection?
        ) -> some View {
            if let spent = projection?.spent?.money, let left = trip.definition.budget.subtractingIfAvailable(spent) {
                let estimated = approximate(projection)
                let time = figures.trip(trip, projection, today: today, estimated: estimated)?.left
                let over = time?.hours.isNegative ?? left.isNegative
                let amount =
                    time?.text
                    ?? figures.tripAmount(over ? left.negated() : left, on: today, estimated: estimated)
                LabeledContent {
                    Text(verbatim: amount.shown).foregroundStyle(over ? Lumen.overspend : Lumen.secondaryInk)
                        .accessibilityLabel(Text(verbatim: amount.spoken))
                } label: {
                    Text.shell(over ? "Over" : "Left")
                }
                .accessibilityIdentifier("native.overview.trip.left")
            }
        }
    }
#endif
