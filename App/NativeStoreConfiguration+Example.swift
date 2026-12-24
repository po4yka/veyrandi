import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

extension NativeStoreConfiguration {
    @MainActor
    func seedExample(_ sample: NativeOverviewSampleDataset) async throws {
        let registry = try await self.registry()
        let accepted = try await NativeStoreLog.step("local-registry.sqlite read") { try await registry.read() }
        guard let initial = accepted.books.first(where: { $0.spaceID == spaceID }) else {
            NativeStoreLog.failure("store local-registry.sqlite example book", DomainValidationError.conflict)
            throw DomainValidationError.conflict
        }
        var designated = self
        designated.selectedBook = initial
        let services = try await designated.open()
        _ = try await NativeStoreLog.step("example seed") {
            try await sample.seed(repository: services.ledger, overviewStore: services.overview)
        }
        let preferences = try await personServices()
        let currency = try await preferences.currency.read()
        var revision = currency.revision
        if currency.reportingCurrency == nil {
            revision = try await preferences.currency.chooseReportingCurrency(.eur, expectedRevision: revision).revision
        }
        for fact in try sample.manualRates() where !currency.facts.contains(where: { $0.basis.id == fact.basis.id }) {
            revision = try await preferences.currency.retainManualRate(fact, expectedRevision: revision).revision
        }
    }
}
