import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP

@testable import VeyrandiPersistence

#if os(macOS)
    struct NativeAgentLockedAccessTests {
        private static func add(_ server: NativeAgentServer, account: UUID) async throws {
            let row = #"{"kind":"expense","date":"2026-11-20","amount":"5","account":"\#(account.uuidString)"}"#
            let reply = try await NativeAgentFixture.call(
                server, "add_records",
                #"{"operationId":"\#(UUID().uuidString)","reason":"Synthetic check","records":[\#(row)]}"#)
            #expect(reply.value?["status"] == "proposed")
        }

        private static func levels(_ folder: URL) throws -> [String: URLFileProtection] {
            var levels: [String: URLFileProtection] = [:]
            for part in ["api-grants.json", "Usage", "Proposals", "Imports", "AgentOperations"] {
                let url = folder.appending(path: part)
                guard FileManager.default.fileExists(atPath: url.path) else { continue }
                let below = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil)
                for case let file as URL in [url] + (below?.allObjects ?? []) {
                    let values = try file.resourceValues(forKeys: [.isRegularFileKey, .fileProtectionKey])
                    guard values.isRegularFile == true, !file.lastPathComponent.hasSuffix(".lock") else { continue }
                    let path = file.pathComponents.drop { $0 != part }.joined(separator: "/")
                    let level = try #require(values.fileProtection)
                    levels[path] = level
                }
            }
            return levels
        }

        @Test func theSettingChangesTheProtectionOfStoredAndNewAgentFiles() async throws {
            let fixture = try NativeAgentFixture()
            defer { fixture.remove() }
            guard try NativeBookDirectory.supportsFileProtection(at: fixture.folder) else { return }
            let account = try await fixture.setUp().unit.account.id.rawValue
            let server = fixture.writer(level: .propose)
            let access = NativeAgentLockedAccess(folder: fixture.folder)
            let operations = NativeAgentOperationFiles(book: fixture.book)
            try FileManager.default.createDirectory(at: operations.folder, withIntermediateDirectories: true)

            func write() async throws {
                try await Self.add(server, account: account)
                try fixture.grants.recordUse(fixture.grant, at: NativeAgentFixture.instant)
                try operations.record(.init(grant: fixture.grant, digest: "synthetic"), for: UUID())
                try fixture.book.imports.save(
                    NativeHistoryDecision(state: .rejected, resolvedAt: NativeAgentFixture.instant), in: UUID())
            }

            #expect(!access.isAllowed)
            try await write()
            let closed = try Self.levels(fixture.folder)
            #expect(closed.count == 5 && closed.values.allSatisfy { $0 == .complete })

            try access.allow(true)
            #expect(access.isAllowed)
            try await write()
            let opened = try Self.levels(fixture.folder)
            #expect(opened.count == 8)
            #expect(opened.values.allSatisfy { $0 == .completeUntilFirstUserAuthentication })
            #expect(try fixture.grants.grant(id: fixture.grant).id == fixture.grant)

            try access.allow(false)
            #expect(!access.isAllowed)
            try await write()
            let restored = try Self.levels(fixture.folder)
            #expect(restored.count == 11 && restored.values.allSatisfy { $0 == .complete })
        }

        @Test func theSettingStaysOnWhenAStoredFileCannotChange() throws {
            let fixture = try NativeAgentFixture()
            defer { fixture.remove() }
            guard try NativeBookDirectory.supportsFileProtection(at: fixture.folder) else { return }
            try fixture.grants.recordUse(fixture.grant, at: NativeAgentFixture.instant)
            let access = NativeAgentLockedAccess(folder: fixture.folder)
            try access.allow(true)
            var usage = fixture.folder.appending(path: "Usage").appending(path: fixture.grant.uuidString)
            var values = URLResourceValues()
            values.isUserImmutable = true
            try usage.setResourceValues(values)
            #expect(throws: (any Error).self) { try access.allow(false) }
            values.isUserImmutable = false
            try usage.setResourceValues(values)
            #expect(access.isAllowed)
            #expect(try Self.levels(fixture.folder)["Usage/" + usage.lastPathComponent] != .complete)
        }

        @Test func theSettingIsOffBeforeTheFirstGrant() throws {
            let folder = FileManager.default.temporaryDirectory.appending(path: "locked-\(UUID().uuidString)")
            defer { try? FileManager.default.removeItem(at: folder) }
            let access = NativeAgentLockedAccess(folder: folder)
            try access.allow(false)
            #expect(!access.isAllowed && !FileManager.default.fileExists(atPath: folder.path))
            try access.allow(true)
            #expect(access.isAllowed)
        }
    }
#endif
