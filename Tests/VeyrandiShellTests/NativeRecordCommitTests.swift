#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    @testable import VeyrandiUI

    @MainActor
    struct NativeRecordCommitTests {
        private func tagCommand(_ ledger: NativeLedgerSession, _ instant: Date) throws -> LedgerCommand {
            let tag = try VeyrandiCore.Tag(
                metadata: RecordMetadata(spaceID: ledger.spaceID, createdAt: instant), name: "Work")
            return try LedgerCommand(
                identity: .init(payloadDigest: UUID().uuidString, expectedRevisions: []), operations: [.tag(tag)],
                authorDeviceID: ledger.deviceID)
        }

        /// After an unknown outcome only the original operation can go on, and it writes one record.
        @Test func unknownOutcomeRetriesTheSamePreparedCommandOnce() async throws {
            let (entry, repository, _) = try await NativeEntrySessionTests().harness()
            let ledger = entry.ledger
            let commit = NativeRecordCommit()
            var prepared = 0
            await repository.setFailures(acknowledgement: true, read: true)
            let first = await commit.submit(ledger: ledger) { _, instant, _ in
                prepared += 1
                return try tagCommand(ledger, instant)
            }
            #expect(!first)
            #expect(commit.failure == .unknownOutcome)
            #expect(commit.locked)

            // A second Done goes to the original operation and prepares nothing new.
            await repository.setFailures(acknowledgement: false, read: false)
            let second = await commit.submit(ledger: ledger) { _, instant, _ in
                prepared += 1
                return try tagCommand(ledger, instant)
            }
            #expect(second)
            #expect(prepared == 1)
            #expect(commit.failure == nil)
            #expect(!commit.locked)
            let book = await repository.book
            #expect(book.catalog.tags.count == 1)
            let commands = await repository.commands
            #expect(Set(commands.map(\.identity.operationID)).count == 1)
        }

        /// Nothing was saved, so Retry sends the prepared command and the record appears.
        @Test func aFailedSaveKeepsTheCommandForRetry() async throws {
            let (entry, repository, _) = try await NativeEntrySessionTests().harness()
            let ledger = entry.ledger
            let commit = NativeRecordCommit()
            await repository.rejectOriginalSave(true)
            let first = await commit.submit(ledger: ledger) { _, instant, _ in try tagCommand(ledger, instant) }
            #expect(!first)
            let failure = try #require(commit.failure)
            #expect(failure != .conflict)
            #expect(await repository.book.catalog.tags.isEmpty)
            await repository.rejectOriginalSave(false)
            #expect(await commit.retry(ledger: ledger))
            #expect(commit.failure == nil)
            #expect(await repository.book.catalog.tags.count == 1)
        }

        /// A later edit replaces the failed input, so Retry cannot save the older value.
        @Test func anEditAfterAFailedSaveDropsTheOlderCommand() async throws {
            let (entry, repository, _) = try await NativeEntrySessionTests().harness()
            let ledger = entry.ledger
            let commit = NativeRecordCommit()
            await repository.rejectOriginalSave(true)
            _ = await commit.submit(ledger: ledger) { _, instant, _ in try tagCommand(ledger, instant) }
            #expect(commit.failure != nil)
            await repository.rejectOriginalSave(false)
            commit.inputChanged()
            #expect(commit.failure == nil)
            #expect(!(await commit.retry(ledger: ledger)))
            #expect(await repository.book.catalog.tags.isEmpty)
        }

        /// While the outcome is unknown, the original operation stays.
        @Test func anEditCannotDropAnUnknownOutcome() async throws {
            let (entry, repository, _) = try await NativeEntrySessionTests().harness()
            let ledger = entry.ledger
            let commit = NativeRecordCommit()
            await repository.setFailures(acknowledgement: true, read: true)
            _ = await commit.submit(ledger: ledger) { _, instant, _ in try tagCommand(ledger, instant) }
            commit.inputChanged()
            #expect(commit.failure == .unknownOutcome)
            #expect(commit.locked)
        }

        @Test func aRejectedPreparationSavesNothing() async throws {
            let (entry, repository, _) = try await NativeEntrySessionTests().harness()
            let commit = NativeRecordCommit()
            let accepted = await commit.submit(ledger: entry.ledger) { _, _, _ in throw DomainValidationError.conflict }
            #expect(!accepted)
            #expect(commit.rejected)
            #expect(commit.failure == nil)
            #expect(await repository.commands.isEmpty)
        }

        @Test func noChangeIsDoneWithoutAWrite() async throws {
            let (entry, repository, _) = try await NativeEntrySessionTests().harness()
            let commit = NativeRecordCommit()
            #expect(await commit.submit(ledger: entry.ledger) { _, _, _ in nil })
            #expect(await repository.commands.isEmpty)
        }
    }
#endif
