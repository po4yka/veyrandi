import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeEntrySessionTests {
    @Test func fullDeviceStorageIsItsOwnFailureAndKeepsTheEntry() async throws {
        let (entry, _, drafts) = try await harness()
        let before = entry.ledger.financialRead
        await drafts.setFailure(true, error: CocoaError(.fileWriteOutOfSpace))
        await entry.change { $0.note = "Synthetic kept note" }
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.failure == .storageFull)
        #expect(!entry.saved)
        #expect(entry.draft?.note == "Synthetic kept note")
        #expect(entry.ledger.financialRead == before)
        await drafts.setFailure(false)
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved)
        #expect(entry.failure == nil)
    }
}
