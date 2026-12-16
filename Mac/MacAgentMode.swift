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
        return NativeAutomationKeychain.device.seal
    }

    static func lockedAccess(root: URL) -> NativeAgentLockedAccess {
        NativeAgentLockedAccess(folder: root.appending(path: "Automation"))
    }

    static func imports(root: URL) -> NativeHistoryImportStore {
        NativeHistoryImportStore(proposals: proposals(root: root), now: Date.init)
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
    static func register() -> Int32 {
        _ = signal(SIGPIPE, SIG_IGN)
        do {
            guard let data = try FileHandle.standardInput.read(upToCount: 96), data.count < 96,
                let token = String(data: data, encoding: .utf8)
            else { return refuse(unknownToken) }
            _ = try NativeAutomationKeychain.device.seal.seal(Data(), as: "registration")
            let root = try MacBookStore.location().root
            let access = NativeAgentAccess(store: MacAgentFiles.grants(root: root), token: token, now: Date.init)
            let grant = try access.grant()
            guard grant.book != nil else { return refuse(unknownToken) }
            try NativeAutomationKeychain.device.saveRegistration(token, for: grant.id)
            try FileHandle.standardOutput.write(contentsOf: Data("\(grant.id.uuidString)\n".utf8))
            return 0
        } catch let error as NativeAgentRefusal {
            return refuse(error.reason == "token-unknown" ? unknownToken : error.message)
        } catch is NativeAutomationSealError {
            return refuse(
                "Veyrandi could not use the Keychain of this Mac. Unlock the Mac and run the command "
                    + "again. A build of Veyrandi without a developer signature cannot use this Keychain.")
        } catch {
            return refuse(NativeAgentRefusal(reason: "book-store").message)
        }
    }

    private static let unknownToken =
        "Veyrandi did not find this token. Copy the complete token, or make a new token in Agent access in Veyrandi."

    private static func refuse(_ message: String) -> Int32 {
        do {
            try FileHandle.standardError.write(contentsOf: Data((message + "\n").utf8))
        } catch {
            NativeFailureLog.record("Mac agent registration message", error)
        }
        return 1
    }

    static func run(arguments: [String]) async {
        _ = signal(SIGPIPE, SIG_IGN)
        let server: NativeAgentServer
        do {
            server = try await makeServer(arguments: arguments)
        } catch {
            server = refusing("book-store")
        }
        do {
            for try await line in NativeAgentLines(FileHandle.standardInput.bytes) where !line.isEmpty {
                if let reply = await server.handle(line) {
                    do { try FileHandle.standardOutput.write(contentsOf: reply + Data("\n".utf8)) } catch { return }
                }
            }
        } catch {
            do {
                try FileHandle.standardError.write(contentsOf: Data("veyrandi agent: input failed\n".utf8))
            } catch {
                NativeFailureLog.record("Mac agent diagnostic write", error)
            }
        }
    }

    private static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    private static func makeServer(arguments: [String]) async throws -> NativeAgentServer {
        let root = try MacBookStore.location().root
        let grants = MacAgentFiles.grants(root: root)
        let token: String?
        if arguments.isEmpty {
            token = ProcessInfo.processInfo.environment[NativeAgentAccess.tokenVariable]
        } else {
            guard arguments.count == 2, arguments[0] == "--grant", let id = UUID(uuidString: arguments[1]) else {
                return refusing("token-unknown")
            }
            do {
                let grant = try grants.grant(id: id)
                if grant.revokedAt != nil { return refusing("token-revoked") }
                if grant.expiresAt <= Date() { return refusing("token-expired") }
                token = try NativeAutomationKeychain.device.registeredToken(for: id)
            } catch {
                return refusing("token-unknown")
            }
        }
        let access = NativeAgentAccess(store: grants, token: token, now: Date.init)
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
            }, now: Date.init, rates: { await NativeAgentRates.stored(at: MacBookStore.currencyURL(root: root)) },
            changed: { MacAgentSignal.post() })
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

@MainActor
final class MacLedgerMonitoring {
    private var windows: Set<UUID> = []
    private var monitor: Task<Void, Never>?
    private var polling: Task<Void, Never>?
    private var schedule = NativeSyncSchedule.Foreground.inactive

    func openWindow(_ id: UUID, ledger: MacLedger) {
        windows.insert(id)
        guard monitor == nil else { return }
        monitor = Task { [weak ledger] in
            let changes = MacAgentSignal.changes()
            if ledger?.read == nil {
                await ledger?.open()
            } else {
                await ledger?.reload()
            }
            for await _ in changes { await ledger?.reload() }
        }
    }

    func closeWindow(_ id: UUID, ledger: MacLedger) {
        windows.remove(id)
        if ledger.syncPanel == id { ledger.syncPanel = nil }
        guard windows.isEmpty else { return }
        monitor?.cancel()
        monitor = nil
        scheduleSync(.inactive, lowPower: false, ledger: ledger)
    }

    func scheduleSync(_ next: NativeSyncSchedule.Foreground, lowPower: Bool, ledger: MacLedger) {
        guard schedule != next else { return }
        schedule = next
        polling?.cancel()
        guard next != .inactive else { polling = nil; return }
        polling = Task { [weak ledger] in
            while !Task.isCancelled {
                await ledger?.sync()
                guard let interval = NativeSyncSchedule.pollInterval(lowPower: lowPower) else { return }
                do { try await Task.sleep(for: interval) } catch { return }
            }
        }
    }
}
