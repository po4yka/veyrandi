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
        guard let store else { return }
        do {
            currencies = try await store.currency.read()
            currencyFailed = false
        } catch { currencyFailed = true }
    }

    func chooseCurrency(_ currency: Currency) async {
        guard let store, let currencies else { return }
        do {
            self.currencies = try await store.currency.chooseReportingCurrency(
                currency, expectedRevision: currencies.revision)
            currencyFailed = false
        } catch { currencyFailed = true }
    }
    func saveRate(_ fact: NativeManualRateFact) async -> Bool {
        guard let store, let currencies else { return false }
        do {
            self.currencies = try await store.currency.retainManualRate(fact, expectedRevision: currencies.revision)
            currencyFailed = false
            return true
        } catch { currencyFailed = true; return false }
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
