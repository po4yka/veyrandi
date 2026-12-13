#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
        private var trip: NativeOverviewTrip? { content?.value?.trips.first { $0.id == tripID } }
        var body: some View {
            NativeOverviewTripCostView(trip: trip, attempt: costAttempt) { current, loading in
                screen(projection: current, loading: loading)
            }
            .lumenPage()
            .nativeTripZoomDestination(tripID, in: zoom)
        }

        private func screen(projection: NativeOverviewTripProjection?, loading: Bool) -> some View {
            List {
                Group {
                    if let trip {
                        Section { NativeOverviewContextCover(trip: trip, today: today).listRowInsets(EdgeInsets()) }
                        facts(trip, projection: projection, loading: loading)
                        NativeTripCategoryPlanSection(trip: trip)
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
            .navigationTitle(hidden ? Text.shell("Trip or event") : Text(verbatim: trip?.definition.name ?? ""))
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
                if !loading { NativeTripSentence(trip: trip, projection: projection, today: today) }
                NativeOverviewDateRange(period: trip.definition.dates)
                if !hidden {
                    planned(trip.definition.budget, time: plannedTime)
                    if loading {
                        ProgressView()
                    } else if let spent = projection?.spent {
                        LabeledContent {
                            if let spentTime {
                                Text(verbatim: spentTime.shown).foregroundStyle(Lumen.secondaryInk)
                                    .accessibilityLabel(Text(verbatim: spentTime.spoken))
                            } else {
                                Text(
                                    verbatim: ((projection?.isEstimated == true || spent.quantization.wasRounded)
                                        ? "≈\u{00A0}" : "")
                                        + Localizer(locale: locale).money(spent.money)
                                )
                                .foregroundStyle(Lumen.secondaryInk)
                            }
                        } label: {
                            Text.shell("Recorded expense")
                        }
                        if projection?.isEstimated == true { Text.shell("Estimate") }
                        NativeTripTravelTotal(spent: spent.money, travel: trip.extras.travelCurrency, today: clockDay)
                        if projection?.uncountedEventIDs.isEmpty == false {
                            Text.shell("Records dated after today or excluded from reports are not counted.")
                                .accessibilityIdentifier("native.overview.trip.uncounted")
                        }
                    } else {
                        Text.shell("Linked record costs are incomplete.")
                        Button {
                            costAttempt &+= 1
                        } label: {
                            Text.shell("Retry")
                        }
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
                .accessibilityIdentifier("native.overview.trip.link")
                Button {
                    if content?.beginEntry(tripID: trip.id) == true {
                        shell.present(.add, from: "native.overview.trip.addRecord")
                    }
                } label: {
                    Text.shell("Add a record")
                }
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
                .disabled(content?.isSaving != false)
                Button(role: .destructive) {
                    removalRevision = revision
                    removing = true
                } label: {
                    Text.shell("Remove trip or event")
                }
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
            let time = figures.trip(trip, projection, today: today)
            let planned = time.flatMap {
                figures.text(
                    FigureEntry(hours: $0.limit, money: ExactRational(trip.definition.budget.amount), as: .cost))
            }
            let approximate = projection.map { $0.isEstimated || $0.spent?.quantization.wasRounded == true } ?? false
            let spent = time.flatMap {
                figures.text(
                    FigureEntry(
                        hours: $0.spent, money: projection?.spent.map { ExactRational($0.money.amount) }, as: .level,
                        estimated: approximate))
            }
            return (planned, spent)
        }
    }
#endif
