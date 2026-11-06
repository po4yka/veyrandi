#if os(iOS)
    public import Foundation
    public import Observation
    public import SwiftUI
    import UniformTypeIdentifiers
    public import VeyrandiApplication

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
            case .owner: "Full control, including members and deletion of the space."
            case .editor: "Can add records and edit any record. Cannot invite or export."
            case .viewer: "Can read records. Cannot change them."
            }
        }

        // swiftlint:disable:next cyclomatic_complexity
        static func failure(_ failure: NativeSharingError) -> LocalizedStringKey {
            switch failure {
            case .syncRequired: "Turn on iCloud sync to invite someone."
            case .notAllowed: "Your role does not allow this."
            case .contactNotFound: "iCloud found no account for this email or phone number."
            case .alreadyOnShare: "This person is already on this space. Change their role on the Members page."
            case .directoryChanged: "iCloud is not available. Nothing changed. Try again."
            case .invalidContact: "Enter an email address or a phone number."
            case .invalidLink: "This is not a Veyrandi invitation link."
            case .expired: "This invitation has expired."
            case .revoked: "This invitation is no longer available."
            case .alreadyJoined: "You already joined this space."
            case .mismatch: "This invitation does not match what iCloud grants. Nothing changed."
            case .accountUnavailable: "Sign in to iCloud to continue."
            case .transport: "iCloud is not available. Nothing changed. Try again."
            }
        }
    }

    /// Members and invitations of the open book.
    struct NativeMembersSettings: View {
        let session: NativeSharingSession
        @Environment(\.nativeSyncSession) private var sync
        @State private var inviting = false
        @State private var joining = false
        @State private var confirmingLeave = false
        @State private var revoking: NativeSharingOverview.Invitation?

        private var role: NativeSpaceRole { session.access?.role ?? .owner }
        private var isOwner: Bool { session.access?.isMember != true }
        private var isActive: Bool { session.access?.standing != .removed && session.access?.standing != .left }

        var body: some View {
            List {
                Section {
                    LabeledContent {
                        Text.shell(NativeSharingText.role(role))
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
                if isOwner || !isActive { join }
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
            .sheet(isPresented: $joining) { NativeJoinSheet(session: session, initial: "") }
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
                Text.shell("The link stops working. This person gets no access.")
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
                Text.shell(NativeSharingText.role(member.role))
            } label: {
                if let name = member.name { Text(verbatim: name) } else { Text.shell("Member") }
            }
        }

        @ViewBuilder private var invitations: some View {
            Section {
                ForEach(session.overview.invitations) { invitation in
                    Button {
                        revoking = invitation
                    } label: {
                        LabeledContent {
                            Text.shell(NativeSharingText.role(invitation.role))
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
                .accessibilityIdentifier("native.members.join")
            }
        }

        private var leave: some View {
            Section {
                Button(role: .destructive) {
                    confirmingLeave = true
                } label: {
                    Text.shell("Leave \(session.bookName)")
                }
                .accessibilityIdentifier("native.members.leave")
            }
        }
    }

    private struct NativeMemberRolePage: View {
        let session: NativeSharingSession
        let member: NativeShareParticipant
        @Environment(\.dismiss) private var dismiss
        @State private var confirmingRemove = false

        private var current: NativeSpaceRole {
            session.overview.members.first { $0.id == member.id }?.role ?? member.role
        }

        var body: some View {
            List {
                Section {
                    ForEach(NativeSpaceRole.invitable.reversed(), id: \.self) { role in
                        Button {
                            Task { await session.setRole(role, member: member) }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text.shell(NativeSharingText.role(role))
                                    Text.shell(NativeSharingText.rights(role))
                                        .font(.footnote).foregroundStyle(.secondary)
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
                Section {
                    Button(role: .destructive) {
                        confirmingRemove = true
                    } label: {
                        Text.shell("Remove from \(session.bookName)")
                    }
                }
                if let failure = session.failure { Section { Text.shell(NativeSharingText.failure(failure)) } }
            }
            .navigationTitle(member.name.map { Text(verbatim: $0) } ?? Text.shell("Member"))
            .confirmationDialog(
                Text.shell("Remove this person?"), isPresented: $confirmingRemove, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task {
                        await session.remove(member)
                        if session.failure == nil { dismiss() }
                    }
                } label: {
                    Text.shell("Remove")
                }
            } message: {
                Text.shell("New records stop reaching this person. The copy that they already have stays with them.")
            }
        }
    }

    /// The preview names the space, role, rights and expiry before a link exists.
    private struct NativeInviteSheet: View {
        let session: NativeSharingSession
        @Environment(\.dismiss) private var dismiss
        @State private var contact = ""
        @State private var role = NativeSpaceRole.viewer
        @State private var copied = false

        private var expiry: Date { Date().addingTimeInterval(NativeSharingService.invitationLifetime) }

        var body: some View {
            NavigationStack {
                List {
                    if let link = session.createdLink { created(link) } else { form }
                    if let failure = session.failure { Section { Text.shell(NativeSharingText.failure(failure)) } }
                }
                .navigationTitle(Text.shell("Invite to \(session.bookName)"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell(session.createdLink == nil ? "Cancel" : "Done")
                        }
                    }
                }
            }
        }

        @ViewBuilder private var form: some View {
            Section {
                TextField(text: $contact) { Text.shell("Email or phone") }
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("native.members.contact")
            } footer: {
                Text.shell("iCloud uses this to find the account. Veyrandi does not keep it.")
            }
            Section {
                Picker(selection: $role) {
                    ForEach(NativeSpaceRole.invitable, id: \.self) { value in
                        Text.shell(NativeSharingText.role(value)).tag(value)
                    }
                } label: {
                    Text.shell("Role")
                }
                .pickerStyle(.inline)
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: session.bookName).font(.headline)
                    Text.shell(NativeSharingText.role(role))
                    Text.shell(NativeSharingText.rights(role)).font(.footnote).foregroundStyle(.secondary)
                    Text.shell("Expires \(expiry, format: .dateTime.day().month().year())")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button {
                    Task { await session.invite(contact: contact, role: role) }
                } label: {
                    Text.shell("Create invitation link")
                }
                .disabled(contact.isEmpty || session.busy)
                .accessibilityIdentifier("native.members.create")
            }
        }

        @ViewBuilder private func created(_ link: NativeSharingInvitationLink) -> some View {
            Section {
                ShareLink(item: link.text) { Text.shell("Share the link") }
                Button {
                    // The link holds the secret of this invitation, so it stays on this device and leaves soon.
                    UIPasteboard.general.setItems(
                        [[UTType.utf8PlainText.identifier: link.text]],
                        options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
                    copied = true
                } label: {
                    Text.shell(copied ? "Copied" : "Copy link")
                }
            } footer: {
                Text.shell("The link opens only \(session.bookName). Send it only to this person.")
            }
        }
    }

    /// Shows what iCloud grants before the person joins. Nothing changes until Join.
    struct NativeJoinSheet: View {
        let session: NativeSharingSession
        let initial: String
        @Environment(\.dismiss) private var dismiss
        @State private var text = ""

        var body: some View {
            NavigationStack {
                List {
                    if let joining = session.joining {
                        preview(joining.link, joining.preview)
                    } else {
                        Section {
                            TextField(text: $text) { Text.shell("Invitation link") }
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .accessibilityIdentifier("native.members.joinLink")
                            Button {
                                Task { await session.prepareJoin(text: text) }
                            } label: {
                                Text.shell("Continue")
                            }
                            .disabled(text.isEmpty || session.busy)
                        }
                    }
                    if let failure = session.failure {
                        Section { Text.shell(NativeSharingText.failure(failure)) }
                            .accessibilityIdentifier("native.members.joinFailure")
                    }
                }
                .navigationTitle(Text.shell("Join with an invitation"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            session.cancelJoin()
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
            .task {
                guard !initial.isEmpty else { return }
                text = initial
                await session.prepareJoin(text: initial)
            }
        }

        @ViewBuilder private func preview(
            _ link: NativeSharingInvitationLink, _ preview: NativeSharePreview
        ) -> some View {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: link.bookName).font(.headline)
                    if let owner = preview.ownerName { Text.shell("Invited by \(owner)") }
                    Text.shell(NativeSharingText.role(preview.role))
                    Text.shell(NativeSharingText.rights(preview.role)).font(.footnote).foregroundStyle(.secondary)
                    Text.shell("Expires \(link.expiresAt, format: .dateTime.day().month().year())")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            } footer: {
                Text.shell("Your other spaces stay private.")
            }
            Section {
                Button {
                    Task {
                        if await session.confirmJoin() { dismiss() }
                    }
                } label: {
                    Text.shell("Join")
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.members.joinConfirm")
            }
        }
    }
#endif
