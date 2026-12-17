public import VeyrandiApplication
import VeyrandiCore

extension NativeEntrySession {
    public func finishOverviewLink(accepted: NativeOverviewState) async -> Bool {
        guard !busy, saved, let value = draft else { return false }
        guard let tripID = value.overviewTripID else { return true }
        guard let read = ledger.financialRead, accepted.scope.accepts(read),
            accepted.trips.contains(where: { $0.id == tripID && $0.linkedEventIDs.contains(value.eventID.rawValue) })
        else { return false }
        return await abandonOverviewLink()
    }

    public func abandonOverviewLink() async -> Bool {
        guard !busy, saved, var value = draft else { return false }
        busy = true
        defer { busy = false }
        do {
            try await ledger.removeDraft(value)
            value.overviewTripID = nil; value.planPayment = nil; draft = value; failure = nil; return true
        } catch { failure = .draftStorage; return false }
    }

}
