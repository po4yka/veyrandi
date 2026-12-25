#if os(iOS)
    import Foundation
    import Observation
    public import SwiftUI
    import UniformTypeIdentifiers
    public import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeInviteSheet: View {
        let session: NativeSharingSession
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var contact = ""
        @State private var role = NativeSpaceRole.viewer

        private var expiry: Date { session.now().addingTimeInterval(NativeSharingService.invitationLifetime) }

        var body: some View {
            NavigationStack {
                LumenList {
                    if let link = session.createdLink(for: nil) {
                        NativeCreatedInvitation(session: session, link: link)
                    } else {
                        form
                    }
                    if let failure = session.failure { Section { Text.shell(NativeSharingText.failure(failure)) } }
                }
                .lumenSheetTitle("Invite to \(NativeNameMask.name(session.bookName, hidden: hidden))")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell(session.createdLink(for: nil) == nil ? "Cancel" : "Done")
                        }
                    }
                }
            }
        }

        @ViewBuilder private var form: some View {
            Section {
                TextField(text: $contact) { Text.shell("Email or phone").foregroundStyle(Lumen.secondaryInk) }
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
                    Text(verbatim: NativeNameMask.name(session.bookName, hidden: hidden))
                        .font(Font.allo(.body, weight: .medium))
                    Text.shell(NativeSharingText.role(role))
                    Text.shell(NativeSharingText.rights(role)).font(Font.allo(.footnote)).foregroundStyle(
                        Lumen.secondaryInk)
                    Text.shell("Expires \(expiry, format: .dateTime.day().month().year())")
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                Button {
                    Task { await session.invite(contact: contact, role: role) }
                } label: {
                    Text.shell("Create invitation")
                }
                .buttonStyle(.actionCapsule)
                .disabled(contact.isEmpty || session.busy)
                .accessibilityIdentifier("native.members.create")
            }
        }
    }

    struct NativeCreatedInvitation: View {
        let session: NativeSharingSession
        let link: NativeSharingInvitationLink
        @Environment(\.amountsHidden) private var hidden
        @State private var copied = false

        private var name: String { NativeNameMask.name(session.bookName, hidden: hidden) }

        var body: some View {
            Section {
                ShareLink(item: link.text) { Text.shell("Share invitation") }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.members.share")
                Button {
                    UIPasteboard.general.setItems(
                        [[UTType.utf8PlainText.identifier: link.text]],
                        options: [.localOnly: true, .expirationDate: session.now().addingTimeInterval(120)])
                    copied = true
                } label: {
                    Text.shell(copied ? "Copied" : "Copy invitation")
                }
                .buttonStyle(.actionCapsule)
            } footer: {
                Text.shell(
                    """
                    Send it only to this person. It adds one device to \(name). To join, they paste it in \
                    Settings, Members and sharing.
                    """
                )
            }
        }
    }

    struct NativeJoinSheet: View {
        let session: NativeSharingSession
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var text = ""

        var body: some View {
            NavigationStack {
                LumenList {
                    if let joining = session.joining {
                        preview(joining.link, joining.preview)
                    } else {
                        Section {
                            TextField(text: $text) { Text.shell("Invitation").foregroundStyle(Lumen.secondaryInk) }
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .accessibilityIdentifier("native.members.joinLink")
                            Button {
                                Task { await session.prepareJoin(text: text) }
                            } label: {
                                Text.shell("Continue")
                            }
                            .buttonStyle(.actionCapsule)
                            .disabled(text.isEmpty || session.busy)
                        }
                    }
                    if let failure = session.failure {
                        Section { Text.shell(NativeSharingText.failure(failure)) }
                            .accessibilityIdentifier("native.members.joinFailure")
                    }
                }
                .lumenSheetTitle("Join with an invitation")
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
        }

        @ViewBuilder private func preview(
            _ link: NativeSharingInvitationLink, _ preview: NativeSharePreview
        ) -> some View {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: NativeNameMask.name(link.bookName, hidden: hidden)).font(
                        Font.allo(.body, weight: .medium))
                    if let owner = preview.ownerName { Text.shell("Invited by \(owner)") }
                    Text.shell(NativeSharingText.role(preview.role))
                    Text.shell(NativeSharingText.rights(preview.role)).font(Font.allo(.footnote)).foregroundStyle(
                        Lumen.secondaryInk)
                    Text.shell("Expires \(link.expiresAt, format: .dateTime.day().month().year())")
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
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
                .buttonStyle(.actionCapsule)
                .disabled(session.busy)
                .accessibilityIdentifier("native.members.joinConfirm")
            }
        }
    }
#endif
