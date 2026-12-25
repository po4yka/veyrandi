#if os(iOS)
    import Foundation
    import Observation
    public import SwiftUI
    import UniformTypeIdentifiers
    public import VeyrandiApplication
    import VeyrandiPresentation

    enum NativeSharingText {
        static func role(_ role: NativeSpaceRole) -> LocalizedStringKey {
            switch role {
            case .owner: "Owner"
            case .editor: "Editor"
            case .viewer: "Viewer"
            }
        }

        static func rights(_ role: NativeSpaceRole) -> LocalizedStringKey {
            switch role {
            case .owner: "Full control, including managing members and deleting the space."
            case .editor: "Can add records and edit any record. Cannot invite or export."
            case .viewer: "Can read records. Cannot change them."
            }
        }

        static func failure(_ failure: NativeSharingError) -> LocalizedStringKey {
            switch failure {
            case .syncRequired, .notAllowed, .accountUnavailable, .directoryChanged, .transport:
                accessFailure(failure)
            case .contactNotFound, .alreadyOnShare, .invalidContact:
                contactFailure(failure)
            case .invalidLink, .expired, .revoked, .alreadyJoined, .mismatch:
                invitationFailure(failure)
            }
        }

        private static func accessFailure(_ failure: NativeSharingError) -> LocalizedStringKey {
            switch failure {
            case .syncRequired: "Turn on iCloud sync to invite someone."
            case .notAllowed: "Your role does not allow this."
            case .accountUnavailable: "Sign in to iCloud to continue."
            default: "iCloud is not available. Nothing changed. Try again."
            }
        }

        private static func contactFailure(_ failure: NativeSharingError) -> LocalizedStringKey {
            switch failure {
            case .contactNotFound: "iCloud found no account for this email or phone number."
            case .alreadyOnShare:
                "This person is already on this space. Tap their name to change the role or add a device."
            default: "Enter an email address or a phone number."
            }
        }

        private static func invitationFailure(_ failure: NativeSharingError) -> LocalizedStringKey {
            switch failure {
            case .invalidLink: "This is not a Veyrandi invitation."
            case .expired: "This invitation has expired."
            case .revoked: "This invitation is no longer available."
            case .alreadyJoined: "You already joined this space."
            default: "This invitation does not match what iCloud grants. Nothing changed."
            }
        }
    }

    struct NativeMembersSettings: View {
        let session: NativeSharingSession
        @Environment(\.nativeSyncSession) private var sync
        @Environment(\.amountsHidden) private var hidden
        @State private var inviting = false
        @State private var joining = false
        @State private var confirmingLeave = false
        @State private var revoking: NativeSharingOverview.Invitation?

        private var role: NativeSpaceRole { session.access?.role ?? .owner }
        private var isOwner: Bool { session.access?.isMember != true }
        private var isActive: Bool { session.access?.standing != .removed && session.access?.standing != .left }
        private var needsKey: Bool { sync?.failure == .missingKey }

        var body: some View {
            LumenList {
                Section {
                    LabeledContent {
                        Text.shell(NativeSharingText.role(role)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("You")
                    }
                    ForEach(session.overview.members) { member in
                        if isOwner {
                            NavigationLink {
                                NativeMemberRolePage(session: session, member: member)
                            } label: {
                                row(member)
                            }
                        } else {
                            row(member)
                        }
                    }
                } header: {
                    Text.shell("Members")
                } footer: {
                    if !isOwner || session.overview.members.isEmpty {
                        Text.shell("Members see only this space. Their personal spaces stay private.")
                    }
                }
                if isOwner { invitations }
                if isOwner || !isActive || needsKey { join }
                if session.access?.isMember == true, isActive { leave }
                if let failure = session.failure {
                    Section { Text.shell(NativeSharingText.failure(failure)) }
                        .accessibilityIdentifier("native.members.failure")
                }
            }
            .navigationTitle(Text.shell("Members and sharing"))
            .accessibilityIdentifier("native.members")
            .task { await session.load() }
            .sheet(
                isPresented: $inviting, onDismiss: { session.clearCreatedLink() },
                content: { NativeInviteSheet(session: session) }
            )
            .sheet(isPresented: $joining) { NativeJoinSheet(session: session) }
            .confirmationDialog(
                Text.shell("Revoke this invitation?"), isPresented: revokeShown, titleVisibility: .visible,
                presenting: revoking
            ) { invitation in
                Button(role: .destructive) {
                    Task { await session.revoke(invitation) }
                } label: {
                    Text.shell("Revoke")
                }
            } message: { _ in
                Text.shell("The invitation stops working.")
            }
            .confirmationDialog(
                Text.shell("Leave this space?"), isPresented: $confirmingLeave, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task { await session.leave() }
                } label: {
                    Text.shell("Leave")
                }
            } message: {
                let waiting = sync?.status.waitingCommands ?? 0
                if waiting > 0 {
                    Text.shell(
                        """
                        Changes not delivered: \(waiting). They stay on this device and do not reach the space. \
                        Your copy stays on this device and stops updating.
                        """
                    )
                } else {
                    Text.shell("Your copy stays on this device and stops updating. The space does not change.")
                }
            }
        }

        private var revokeShown: Binding<Bool> {
            Binding(get: { revoking != nil }, set: { if !$0 { revoking = nil } })
        }

        private func row(_ member: NativeShareParticipant) -> some View {
            LabeledContent {
                Text.shell(NativeSharingText.role(member.role)).foregroundStyle(Lumen.secondaryInk)
            } label: {
                if let name = member.name { Text(verbatim: name) } else { Text.shell("Member") }
                if session.overview.needsInvitation.contains(member.id) { Text.shell("Needs a new invitation") }
            }
        }

        @ViewBuilder private var invitations: some View {
            Section {
                ForEach(session.overview.invitations) { invitation in
                    Button {
                        revoking = invitation
                    } label: {
                        LabeledContent {
                            Text.shell(NativeSharingText.role(invitation.role)).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            if let name = invitation.name { Text(verbatim: name) }
                            Text.shell("Expires \(invitation.expiresAt, format: .dateTime.day().month().year())")
                        }
                    }
                    .foregroundStyle(.primary)
                }
                Button {
                    inviting = true
                } label: {
                    Text.shell("Invite someone")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.busy || sync == nil)
                .accessibilityIdentifier("native.members.invite")
            } header: {
                Text.shell("Invitations")
            } footer: {
                if !session.overview.members.isEmpty {
                    Text.shell("Members see only this space. Their personal spaces stay private.")
                }
            }
        }

        private var join: some View {
            Section {
                Button {
                    joining = true
                } label: {
                    Text.shell("Join with an invitation")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.members.join")
            }
        }

        private var leave: some View {
            Section {
                Button(role: .destructive) {
                    confirmingLeave = true
                } label: {
                    Text.shell("Leave \(NativeNameMask.name(session.bookName, hidden: hidden))")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.members.leave")
            }
        }
    }

    private struct NativeMemberRolePage: View {
        let session: NativeSharingSession
        let member: NativeShareParticipant
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var confirmingRemove = false

        private var current: NativeSpaceRole {
            session.overview.members.first { $0.id == member.id }?.role ?? member.role
        }

        var body: some View {
            LumenList {
                Section {
                    ForEach(NativeSpaceRole.invitable.reversed(), id: \.self) { role in
                        Button {
                            Task { await session.setRole(role, member: member) }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text.shell(NativeSharingText.role(role))
                                    Text.shell(NativeSharingText.rights(role))
                                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                                }
                                Spacer()
                                if current == role {
                                    Image(systemName: "checkmark").accessibilityLabel(Text.shell("Selected"))
                                }
                            }
                        }
                        .foregroundStyle(.primary)
                        .disabled(session.busy)
                    }
                }
                invitation
                Section {
                    Button(role: .destructive) {
                        confirmingRemove = true
                    } label: {
                        Text.shell("Remove from \(NativeNameMask.name(session.bookName, hidden: hidden))")
                    }
                    .buttonStyle(.actionCapsule)
                }
                if let failure = session.failure { Section { Text.shell(NativeSharingText.failure(failure)) } }
            }
            .navigationTitle(member.name.map { Text(verbatim: $0) } ?? Text.shell("Member"))
            .onDisappear { session.clearCreatedLink() }
            .confirmationDialog(
                Text.shell("Remove this person?"), isPresented: $confirmingRemove, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task {
                        if await session.remove(member) { dismiss() }
                    }
                } label: {
                    Text.shell("Remove")
                }
            } message: {
                Text.shell("New records stop reaching this person. The copy that they already have stays with them.")
            }
        }

        @ViewBuilder private var invitation: some View {
            if let link = session.createdLink(for: member.id) {
                NativeCreatedInvitation(session: session, link: link)
            } else {
                Section {
                    Button {
                        Task { await session.inviteDevice(of: member) }
                    } label: {
                        Text.shell("Invite another device")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.busy)
                    .accessibilityIdentifier("native.members.inviteDevice")
                } footer: {
                    if session.overview.needsInvitation.contains(member.id) {
                        Text.shell("The device of this person has no key. It needs a new invitation.")
                    }
                }
            }
        }
    }
#endif
