public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeSharingSession {
    public private(set) var overview: NativeSharingOverview = .privateBook
    public private(set) var access: NativeSpaceAccessRecord?
    public private(set) var busy = false
    public private(set) var failure: NativeSharingError?
    public private(set) var createdLink: NativeSharingInvitationLink?
    private var createdLinkMember: String?
    public private(set) var joining: (link: NativeSharingInvitationLink, preview: NativeSharePreview)?

    public let spaceID: SpaceID
    public let bookName: String
    private let service: NativeSharingService
    private let joinBook: @MainActor (NativeSharingInvitationLink) async -> NativeSharingError?
    private let clock: @Sendable () -> Date

    public init(
        spaceID: SpaceID, bookName: String, service: NativeSharingService, now: @escaping @Sendable () -> Date,
        joinBook: @escaping @MainActor (NativeSharingInvitationLink) async -> NativeSharingError?
    ) {
        self.spaceID = spaceID
        self.bookName = bookName
        self.service = service
        self.clock = now
        self.joinBook = joinBook
    }

    func now() -> Date { clock() }

    public func reloadAccess() async {
        do {
            access = try await service.access(spaceID: spaceID)
        } catch {
            access = nil
        }
    }

    public func load() async {
        await run { overview = try await service.overview(spaceID: spaceID, at: now()) }
        await reloadAccess()
    }

    public func invite(contact text: String, role: NativeSpaceRole) async {
        let invited = await run {
            createdLink = try await service.invite(
                try NativeSharingContact(text), role: role, bookName: bookName, spaceID: spaceID, at: now())
            createdLinkMember = nil
        }
        if invited { await refreshOverview() }
        await reloadAccess()
    }

    public func inviteDevice(of member: NativeShareParticipant) async {
        let invited = await run {
            createdLink = try await service.inviteDevice(
                of: member.id, bookName: bookName, spaceID: spaceID, at: now())
            createdLinkMember = member.id
        }
        if invited { await refreshOverview() }
    }

    public func createdLink(for participantID: String?) -> NativeSharingInvitationLink? {
        createdLinkMember == participantID ? createdLink : nil
    }

    public func clearCreatedLink() { createdLink = nil }

    public func revoke(_ invitation: NativeSharingOverview.Invitation) async {
        let revoked = await run {
            try await service.revoke(invitationID: invitation.id, spaceID: spaceID, at: now())
        }
        if revoked { await refreshOverview() }
    }

    public func setRole(_ role: NativeSpaceRole, member: NativeShareParticipant) async {
        let changed = await run {
            try await service.setRole(role, participantID: member.id, spaceID: spaceID, at: now())
        }
        if changed { await refreshOverview() }
    }

    @discardableResult
    public func remove(_ member: NativeShareParticipant) async -> Bool {
        let removed = await run {
            try await service.remove(participantID: member.id, spaceID: spaceID, at: now())
        }
        if removed { await refreshOverview() }
        return removed
    }

    private func refreshOverview() async {
        if let current = await service.overviewIfReadable(spaceID: spaceID, at: now()) { overview = current }
    }

    public func leave() async {
        await run { try await service.leave(spaceID: spaceID, at: now()) }
        await reloadAccess()
    }

    public func acknowledgeChange() async {
        await service.acknowledgeChangeIfPossible(spaceID: spaceID)
        await reloadAccess()
    }

    public func prepareJoin(text: String) async {
        await run {
            let link = try NativeSharingInvitationLink(text: text)
            joining = (link, try await service.preview(link, at: now()))
        }
    }

    public func cancelJoin() {
        joining = nil
        failure = nil
    }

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
            return false
        } catch {
            failure = error as? NativeSharingError ?? .transport
            return false
        }
    }
}
