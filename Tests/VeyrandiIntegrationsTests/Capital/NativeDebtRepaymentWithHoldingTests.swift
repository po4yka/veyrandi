import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Debt repayment on a book with a holding")
struct NativeDebtRepaymentWithHoldingTests {
    @Test("The review keeps the other capital records of the book")
    func repaymentPreparesNextToAHolding() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let space = SpaceID()
        let device = UUID()
        let owner = try LocalIdentity(id: .init(), displayName: "Synthetic owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner, clock: Date.init)
        let overview = try SwiftDataOverviewStore(storeURL: root.appending(path: "overview.sqlite"))
        let sample = try NativeOverviewSampleDataset(scope: .init(ownerID: owner.id, spaceID: space), deviceID: device)
        _ = try await sample.seed(repository: repository, overviewStore: overview)
        let read = try await repository.read(spaceID: space)
        #expect(!read.ledger.capital.holdings.isEmpty)
        let debt = try #require(read.ledger.capital.debts.first)
        let unit = try #require(read.ledger.units.first { $0.currency == .eur })

        var input = NativeDebtRepaymentInput(source: debt, cutoff: sample.referenceDate, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: space, id: unit.id)
        let zero = Money(.zero, currency: .eur)
        let prepared = try NativeDebtRepaymentPreparation.prepare(
            input, amounts: try .init(principal: Money("10", currency: .eur), interest: zero, fees: zero),
            read: read, deviceID: device, at: sample.referenceInstant)

        let saved = try await repository.commit(
            prepared.command, expectedBasis: prepared.expectedBasis, at: sample.referenceInstant)
        #expect(saved.read.ledger.capital.holdings == read.ledger.capital.holdings)
        #expect(saved.read.ledger.capital.debts.first?.settlements.count == 1)
    }
}
