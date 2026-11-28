import Foundation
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
    public private(set) var joining: (link: NativeSharingInvitationLink, preview: NativeSharePreview)?

    public let spaceID: SpaceID
    public let bookName: String
    private let service: NativeSharingService
    private let joinBook: @MainActor (NativeSharingInvitationLink) async -> NativeSharingError?

    public init(
        spaceID: SpaceID, bookName: String, service: NativeSharingService,
        joinBook: @escaping @MainActor (NativeSharingInvitationLink) async -> NativeSharingError?
    ) {
        self.spaceID = spaceID
        self.bookName = bookName
        self.service = service
        self.joinBook = joinBook
    }

    public func reloadAccess() async {
        do { access = try await service.access(spaceID: spaceID) } catch {
            NativeFailureLog.record("Read space access", error)
            access = nil
            failure = error as? NativeSharingError ?? .transport
        }
    }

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

    @discardableResult
    public func remove(_ member: NativeShareParticipant) async -> Bool {
        await run {
            try await service.remove(participantID: member.id, spaceID: spaceID, at: Date())
            await refreshOverview()
        }
    }

    private func refreshOverview() async {
        do { overview = try await service.overview(spaceID: spaceID, at: Date()) } catch {
            NativeFailureLog.record("Refresh sharing overview", error)
        }
    }

    public func leave() async {
        await run { try await service.leave(spaceID: spaceID, at: Date()) }
        await reloadAccess()
    }

    public func acknowledgeChange() async {
        do { try await service.acknowledgeChange(spaceID: spaceID) } catch {
            NativeFailureLog.record("Acknowledge sharing change", error)
            failure = error as? NativeSharingError ?? .transport
        }
        await reloadAccess()
    }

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
