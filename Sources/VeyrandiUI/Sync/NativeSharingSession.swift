import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Main-actor state of members and access for the open book.
@MainActor @Observable
public final class NativeSharingSession {
    public private(set) var overview: NativeSharingOverview = .privateBook
    public private(set) var access: NativeSpaceAccessRecord?
    public private(set) var busy = false
    public private(set) var failure: NativeSharingError?
    /// The link of the latest invitation. It stays only in memory and only while its page is open.
    public private(set) var createdLink: NativeSharingInvitationLink?
    public private(set) var joining: (link: NativeSharingInvitationLink, preview: NativeSharePreview)?

    public let spaceID: SpaceID
    public let bookName: String
    private let service: NativeSharingService
    private let joinBook: @MainActor (NativeSharingInvitationLink) async -> NativeSharingError?

    /// `joinBook` joins the book in the link, opens it as a new local book, and returns nil on success.
    public init(
        spaceID: SpaceID, bookName: String, service: NativeSharingService,
        joinBook: @escaping @MainActor (NativeSharingInvitationLink) async -> NativeSharingError?
    ) {
        self.spaceID = spaceID
        self.bookName = bookName
        self.service = service
        self.joinBook = joinBook
    }

    /// Reads only this device, so it is safe after every sync and at each launch.
    public func reloadAccess() async {
        access = try? await service.access(spaceID: spaceID)
    }

    /// Reads the members from iCloud when the Members page opens.
    public func load() async {
        await run { overview = try await service.overview(spaceID: spaceID, at: Date()) }
        await reloadAccess()
    }

    public func invite(contact text: String, role: NativeSpaceRole) async {
        await run {
            createdLink = try await service.invite(
                try NativeSharingContact(text), role: role, bookName: bookName, spaceID: spaceID, at: Date())
            await refreshOverview()
        }
        await reloadAccess()
    }

    public func clearCreatedLink() { createdLink = nil }

    public func revoke(_ invitation: NativeSharingOverview.Invitation) async {
        await run {
            try await service.revoke(invitationID: invitation.id, spaceID: spaceID, at: Date())
            await refreshOverview()
        }
    }

    public func setRole(_ role: NativeSpaceRole, member: NativeShareParticipant) async {
        await run {
            try await service.setRole(role, participantID: member.id, spaceID: spaceID, at: Date())
            await refreshOverview()
        }
    }

    /// Returns true when the person is removed. False also when another action was in progress.
    @discardableResult
    public func remove(_ member: NativeShareParticipant) async -> Bool {
        await run {
            try await service.remove(participantID: member.id, spaceID: spaceID, at: Date())
            await refreshOverview()
        }
    }

    /// The action before this read is done. A read that fails keeps the earlier list and is not a failure of the
    /// action, so the page never says that nothing changed after a change.
    private func refreshOverview() async {
        if let current = try? await service.overview(spaceID: spaceID, at: Date()) { overview = current }
    }

    public func leave() async {
        await run { try await service.leave(spaceID: spaceID, at: Date()) }
        await reloadAccess()
    }

    public func acknowledgeChange() async {
        try? await service.acknowledgeChange(spaceID: spaceID)
        await reloadAccess()
    }

    /// Reads an untrusted link and asks iCloud what it grants. Nothing joins until `confirmJoin`.
    public func prepareJoin(text: String) async {
        await run {
            let link = try NativeSharingInvitationLink(text: text)
            joining = (link, try await service.preview(link, at: Date()))
        }
    }

    public func cancelJoin() {
        joining = nil
        failure = nil
    }

    /// Returns true when the book in the link is open as a new local book.
    public func confirmJoin() async -> Bool {
        guard let link = joining?.link, !busy else { return false }
        busy = true
        defer { busy = false }
        failure = await joinBook(link)
        guard failure == nil else { return false }
        joining = nil
        return true
    }

    @discardableResult
    private func run(_ work: () async throws -> Void) async -> Bool {
        guard !busy else { return false }
        busy = true
        defer { busy = false }
        do {
            try await work()
            failure = nil
            return true
        } catch is CancellationError {
            // The page closed; nothing changed on this device.
            return false
        } catch {
            failure = error as? NativeSharingError ?? .transport
            return false
        }
    }
}
