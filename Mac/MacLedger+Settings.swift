import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

extension MacLedger {
    var syncIcon: String {
        if syncing { return "arrow.triangle.2.circlepath.icloud" }
        if syncFailure != nil { return "exclamationmark.icloud" }
        return status.enabled ? "checkmark.icloud" : "icloud.slash"
    }

    func loadCurrencies() async {
        await currencySession?.load()
    }

    func refreshRates() async {
        guard let currencySession else { return }
        if !currencySession.hasLoaded { await currencySession.load() }
        guard let today = SystemSurfaceDisplay.financialDay(currencySession.now(), timeZone: .current) else { return }
        await currencySession.refreshIfOld(today: today)
    }

    func chooseCurrency(_ currency: Currency) async {
        await currencySession?.chooseReportingCurrency(currency)
    }

    func saveRate(_ fact: NativeManualRateFact) async -> Bool {
        await currencySession?.retainManualRate(fact) == true
    }

    func changeSpace(name: String, rename: Bool, space: SpaceID) async -> Bool {
        guard let store, read?.ledger.spaceID == space, !changingBook,
            pendingEntry == nil, !retentionUnknown
        else { return false }
        busy = true
        defer { busy = false }
        do {
            if rename {
                let current = try await store.registry.read()
                books = try await store.registry.rename(spaceID: space, to: name, from: current).books
            } else {
                let creation = try await store.registry.prepareCreation(name: name)
                let accepted = try await store.registry.create(creation, at: Date())
                try await load(accepted.registry, from: store)
            }
            return true
        } catch { return false }
    }
}
