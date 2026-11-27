public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public struct NativeAgentAccess: Sendable {
    public static let tokenVariable = "VEYRANDI_AGENT_TOKEN"

    private let store: NativePersonalAPIStore
    private let token: String?
    private let now: @Sendable () -> Date

    public init(store: NativePersonalAPIStore, token: String?, now: @escaping @Sendable () -> Date = { Date() }) {
        self.store = store
        self.token = token
        self.now = now
    }

    public func grant() throws(NativeAgentRefusal) -> NativePersonalAPIGrant {
        guard let token, !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NativeAgentRefusal(reason: "token-absent")
        }
        let instant = now()
        let grant: NativePersonalAPIGrant
        do {
            grant = try store.authorize(token, for: .read, at: instant)
        } catch NativePersonalAPIError.expired {
            throw NativeAgentRefusal(reason: "token-expired")
        } catch NativePersonalAPIError.revoked {
            throw NativeAgentRefusal(reason: "token-revoked")
        } catch {
            throw NativeAgentRefusal(reason: "token-unknown")
        }
        do {
            try store.recordUse(grant.id, at: instant)
        } catch {
            throw NativeAgentRefusal(reason: "usage-not-recorded")
        }
        return grant
    }

    public func level(serving book: UUID, in registry: any NativeLocalDataRegistry) async throws(NativeAgentRefusal)
        -> NativeAgentLevel
    {
        let level = try level(serving: book)
        let books: [NativeLocalBook]
        do {
            books = try await registry.read().books
        } catch {
            throw NativeAgentRefusal(reason: "book-store")
        }
        guard books.contains(where: { $0.spaceID.rawValue == book }) else {
            throw NativeAgentRefusal(reason: "book-absent")
        }
        return level
    }

    public func level(serving book: UUID) throws(NativeAgentRefusal) -> NativeAgentLevel {
        let grant = try grant()
        guard grant.book == book else { throw NativeAgentRefusal(reason: "book-absent") }
        return switch grant.scope {
        case .read, .readAndAdd: .read
        case .readAndPropose: .propose
        case .readAndEdit: .edit
        }
    }
}
