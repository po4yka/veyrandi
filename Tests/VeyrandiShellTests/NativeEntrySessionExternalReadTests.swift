import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeEntrySessionTests {
    @Test func openingWithAnActiveSuggestedAccountIsStillACleanDraft() async throws {
        let (entry, _, _) = try await harness()
        let date = try #require(entry.draft?.date)
        let source = try #require(entry.ledger.book?.units.first)
        let store = entry.ledger.entryDefaultsStore
        let current = try await store.read()
        _ = try await store.save(
            .init(dateMode: .lastUsed, revision: current.revision), expectedRevision: current.revision)
        #expect(await entry.discard())
        let editor = NativeEntrySession(ledger: entry.ledger, suggestedSource: source)
        await editor.loadDrafts()
        await editor.start(date: date)
        #expect(editor.draft?.source?.id == source.id)
        #expect(await editor.canCloseWithoutConfirmation())
        await editor.change { $0.note = "Bus" }
        #expect(await !editor.canCloseWithoutConfirmation())
    }

    @Test func restoredInputUsesOriginalPrecisionAndRejectsStaleExternalReads() async throws {
        let (entry, _, _) = try await harness()
        let original = try #require(entry.ledger.financialRead)
        await entry.change { $0.amountText = "12.345" }
        #expect(entry.parsedAmounts() == nil)
        await entry.change {
            $0.kind = .income; $0.amountText = "12.34"
        }
        let valid = try #require(entry.parsedAmounts())
        #expect(valid.amount == (try Money("12.34", currency: .eur)))
        await entry.save(amounts: valid)
        #expect(entry.saved)
        let current = try #require(entry.ledger.financialRead)
        #expect(current.ledger.events.count == 1)
        #expect(current.ledger.events.first?.components.first?.purpose == .income)
        await #expect(throws: DomainValidationError.conflict) {
            try await entry.ledger.acceptExternalRead(original)
        }
        #expect(entry.ledger.financialRead == current)
    }
}
