import Foundation
import notify
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

enum MacAgentSignal {
    private static let name = "dev.po4yka.veyrandi.mac.agent-change"

    static func post() { notify_post(name) }

    static func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            var token: Int32 = 0
            notify_register_dispatch(name, &token, .main) { _ in continuation.yield() }
            let registered = token
            continuation.onTermination = { _ in notify_cancel(registered) }
        }
    }
}

enum MacAgentFiles {
    static func grants(root: URL) -> NativePersonalAPIStore {
        NativePersonalAPIStore(
            url: root.appending(path: "Automation").appending(path: "api-grants.json"), seal: seal)
    }

    private static var seal: NativeAutomationSeal {
        #if DEBUG
            if ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] != nil {
                return NativeAutomationSeal { Data(repeating: 7, count: 32) }
            }
        #endif
        return NativeAutomationKeychain.seal
    }

    static func imports(root: URL) -> NativeHistoryImportStore {
        NativeHistoryImportStore(folder: root.appending(path: "Automation").appending(path: "Imports"))
    }

    static func proposals(root: URL) -> NativeAgentProposalStore {
        NativeAgentProposalStore(
            folder: root.appending(path: "Automation").appending(path: "Proposals"), grants: grants(root: root)
        ) { space in
            let store = try await MacBookStore.open()
            guard store.root.standardizedFileURL == root.standardizedFileURL else {
                throw DomainValidationError.scopeMismatch
            }
            let books = try await store.registry.read().books
            guard let book = books.first(where: { $0.spaceID == space }) else { return nil }
            return try await store.repository(for: book).read(spaceID: space).ledger
        }
    }
}

enum MacAgentMode {
    static func run() async {
        let server: NativeAgentServer
        do {
            server = try await makeServer()
        } catch {
            server = refusing("book-store")
        }
        do {
            for try await line in FileHandle.standardInput.bytes.lines where !line.isEmpty {
                if let reply = await server.handle(Data(line.utf8)) {
                    FileHandle.standardOutput.write(reply + Data("\n".utf8))
                }
            }
        } catch {
            FileHandle.standardError.write(Data("veyrandi agent: input failed\n".utf8))
        }
    }

    private static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    private static func makeServer() async throws -> NativeAgentServer {
        let root = try MacBookStore.location().root
        let access = NativeAgentAccess(
            store: MacAgentFiles.grants(root: root),
            token: ProcessInfo.processInfo.environment[NativeAgentAccess.tokenVariable], now: Date.init)
        let grant: NativePersonalAPIGrant
        do throws(NativeAgentRefusal) {
            grant = try access.grant()
        } catch {
            return refusing(error.reason)
        }
        let store = try await MacBookStore.open()
        let books = try await store.registry.read().books
        guard let id = grant.book, let book = books.first(where: { $0.spaceID.rawValue == id }) else {
            return refusing("book-absent")
        }
        let context = NativeAgentBook(
            repository: try await store.repository(for: book), space: book.spaceID, grant: grant.id,
            agent: grant.name, device: store.deviceID, proposals: MacAgentFiles.proposals(root: root),
            today: {
                guard let day = try DomainTimeZone.day(of: Date(), in: TimeZone.current) else {
                    throw DomainValidationError.invalidValue("financial date")
                }
                return day
            }, now: Date.init, changed: { MacAgentSignal.post() })
        return NativeAgentServer(
            version: version, instructions: NativeAgentGuidance.instructions,
            skills: [NativeAgentGuidance.bookkeeping, NativeAgentGuidance.historyImport],
            tools: NativeAgentReadTools.tools(context) + NativeAgentWriteTools.tools(context)
                + NativeHistoryTools.tools(context)
        ) { () async throws(NativeAgentRefusal) in try await access.level(serving: id, in: store.registry) }
    }

    private static func refusing(_ reason: String) -> NativeAgentServer {
        NativeAgentServer(version: version, instructions: NativeAgentGuidance.instructions, tools: []) {
            () throws(NativeAgentRefusal) in throw NativeAgentRefusal(reason: reason)
        }
    }
}
