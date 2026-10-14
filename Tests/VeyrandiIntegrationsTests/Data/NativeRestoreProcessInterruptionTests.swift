#if os(macOS)
    import Darwin
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiIntegrations
    import VeyrandiPersistence

    struct NativeRestoreProcessInterruptionTests {
        @Test("Process death after destination staging resumes the same protected restore and publishes one receipt")
        func processDeathPreservesOriginalStagedRestore() async throws {
            let fixture = try await RestoreRestartFixture.make()
            defer { fixture.disk.dispose() }
            let registry = try fixture.registry()
            let original = try await fixture.retain(registry)
            try await RestoreProcessCrash.interrupt(fixture)
            let destination = fixture.review.destinations[0].book
            #expect(FileManager.default.fileExists(atPath: destination.ledgerURL(in: fixture.disk.root).path))
            let reopened = try fixture.registry()
            #expect(try await reopened.read() == fixture.review.registry)
            #expect(try await reopened.pendingRestore(operationID: fixture.review.operationID) == original)
            let recovered = try await fixture.service(reopened).recover(
                operationID: fixture.review.operationID, recoveryCode: fixture.backup.recoveryCode)
            #expect(recovered.review == fixture.review && recovered.intent == original)
            let accepted = try await fixture.service(reopened).execute(
                review: recovered.review, intent: recovered.intent, at: Date())
            #expect(accepted.receipt.operationID == fixture.review.operationID)
            #expect(accepted.receipt.destinations == fixture.review.destinations)
            #expect(try await reopened.restoreResults() == [.accepted(accepted.receipt)])
            #expect(try await reopened.pendingRestores().isEmpty)
            #expect(accepted.registry.books.count == fixture.review.registry.books.count + 1)
        }
    }

    extension NativeRestoreProcessInterruptionTests {
        @Test("Cancelling a staged interrupted restore cleans only its owned private destinations")
        func cancellationRetiresStagedFilesAfterProcessDeath() async throws {
            let fixture = try await RestoreRestartFixture.make()
            defer { fixture.disk.dispose() }
            let registry = try fixture.registry()
            _ = try await fixture.retain(registry)
            let preserved = fixture.disk.root.appending(path: "separate-backup.backup")
            try fixture.backup.bytes.write(to: preserved)
            try await RestoreProcessCrash.interrupt(fixture)
            let directory = fixture.review.destinations[0].book.directoryURL(in: fixture.disk.root)
            #expect(FileManager.default.fileExists(atPath: directory.path))
            let readonly = try fixture.registry(allowsSave: false)
            await #expect(throws: (any Error).self) {
                try await readonly.abandonRestore(
                    operationID: fixture.review.operationID, expected: fixture.review.registry.basis)
            }
            #expect(FileManager.default.fileExists(atPath: directory.path))
            #expect(
                try await registry.abandonRestore(
                    operationID: fixture.review.operationID, expected: fixture.review.registry.basis) == nil)
            #expect(!FileManager.default.fileExists(atPath: directory.path))
            #expect(try Data(contentsOf: preserved) == fixture.backup.bytes)
            #expect(try await registry.read() == fixture.review.registry)
            await #expect(throws: DomainValidationError.conflict) {
                try await registry.restore(fixture.review, at: Date())
            }
        }

        @Test("Source deletion retires interrupted private staging and preserves separately retained backup")
        func sourceDeletionRetiresStagingAfterProcessDeath() async throws {
            let fixture = try await RestoreRestartFixture.make()
            defer { fixture.disk.dispose() }
            let registry = try fixture.registry()
            _ = try await fixture.retain(registry)
            let preserved = fixture.disk.root.appending(path: "separate-backup.backup")
            try fixture.backup.bytes.write(to: preserved)
            try await RestoreProcessCrash.interrupt(fixture)
            let directory = fixture.review.destinations[0].book.directoryURL(in: fixture.disk.root)
            let review = try await registry.prepareDeletion(source: fixture.source.basis, replacementSpaceID: nil)
            let deleted = try await registry.delete(review, at: Date())
            #expect(deleted.cleanup == .complete)
            #expect(!FileManager.default.fileExists(atPath: directory.path))
            #expect(try await registry.pendingRestores().isEmpty)
            #expect(try Data(contentsOf: preserved) == fixture.backup.bytes)
        }

        @Test(
            "Foreign staged files or a changed ownership proof cannot be removed or accepted",
            arguments: ["foreign-file", "changed-proof", "unreserved"])
        func foreignStagingIsPreserved(kind: String) async throws {
            let fixture = try await RestoreRestartFixture.make()
            defer { fixture.disk.dispose() }
            let registry = try fixture.registry()
            let intent = try await fixture.retain(registry)
            let directory = fixture.review.destinations[0].book.directoryURL(in: fixture.disk.root)
            if kind == "unreserved" {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            } else {
                try await RestoreProcessCrash.interrupt(fixture)
            }
            let filename = kind == "changed-proof" ? ".restore-reservation.json" : "unrelated-original.txt"
            let preserved = directory.appending(path: filename)
            let original = Data("Unrelated synthetic original 78234".utf8)
            try original.write(to: preserved)
            await #expect(throws: DomainValidationError.conflict) {
                try await registry.executeRetained(fixture.review, intent: intent, at: Date())
            }
            #expect(try Data(contentsOf: preserved) == original)
            #expect(try await registry.read() == fixture.review.registry)
        }
    }

    private enum RestoreProcessCrash {
        static func interrupt(_ fixture: RestoreRestartFixture) async throws {
            let crashContext = [
                fixture.disk.root.path, fixture.source.basis.spaceID.rawValue.uuidString,
                fixture.owner.id.rawValue.uuidString, fixture.owner.displayName,
                fixture.review.operationID.uuidString, fixture.backup.recoveryCode.displayText,
            ]
            try await #require(processExitsWith: .exitCode(73)) { [crashContext = crashContext as [String]] in
                try await RestoreProcessCrash.run(crashContext)
            }
        }
        static func run(_ values: [String]) async throws {
            let root = URL(fileURLWithPath: values[0], isDirectory: true)
            let space = SpaceID(try #require(UUID(uuidString: values[1])))
            let owner = try LocalIdentity(
                id: .init(#require(UUID(uuidString: values[2]))), displayName: values[3])
            let operationID = try #require(UUID(uuidString: values[4]))
            let registry = try SwiftDataLocalDataRegistry(
                rootURL: root, currentLedgerURL: root.appending(path: "ledger.sqlite"),
                currentSpaceID: space, owner: owner,
                commitObserver: { stage in
                    if stage == .beforeSave { _exit(73) }
                })
            let service = NativeLocalRestoreRecovery(
                store: registry, encoding: NativeLocalRestoreIntentCodec(), archives: NativeDataArchiveEncoder(),
                backup: CryptoKitNativeBackupProtection(), protection: CryptoKitRestoreIntentProtection())
            let code = try NativeBackupRecoveryCode(displayText: values[5])
            let recovered = try await service.recover(operationID: operationID, recoveryCode: code)
            _ = try await service.execute(review: recovered.review, intent: recovered.intent, at: Date())
        }
    }
#endif
