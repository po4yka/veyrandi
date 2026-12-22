import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Sharing contacts and invitation links")
struct NativeSharingContactTests {
    @Test("A phone number with separators is a phone contact, and the value keeps no outer space")
    func phoneContact() throws {
        let contact = try NativeSharingContact("  +1 (555) 010-0199 ")
        #expect(contact.kind == .phone)
        #expect(contact.value == "+1 (555) 010-0199")
    }

    @Test(
        "Text that is not an email address or a phone number is refused",
        arguments: ["", "@synthetic.test", "synthetic@", "person name", "555-01", "+1 555 010 01x9"])
    func invalidContact(text: String) {
        #expect(throws: NativeSharingError.invalidContact) { try NativeSharingContact(text) }
    }

    @Test("Each text form of a contact hides the address")
    func contactIsRedacted() throws {
        let contact = try NativeSharingContact("+1 555 010 0199")
        #expect(String(reflecting: contact) == "<redacted contact>")
        #expect(Mirror(reflecting: contact).children.map { "\($0.value)" } == ["<redacted>"])
    }

    @Test("Invitation text is not a URL that a tap can open")
    func invitationTextIsNotALink() throws {
        let link = try invitation()
        #expect(try NativeSharingInvitationLink(text: link.text) == link)
        #expect(URL(string: link.text)?.scheme == nil)
    }

    @Test(
        "An invitation with a web address that is not HTTPS or a wrong owner key is refused",
        arguments: [("http://example.com", 32), ("https://example.com", 31)])
    func invitationParts(reply: String, keyLength: Int) throws {
        let link = try invitation(reply: reply, ownerKey: Data(repeating: 4, count: keyLength))
        #expect(throws: NativeSharingError.invalidLink) { try NativeSharingInvitationLink(text: link.text) }
    }

    private func invitation(
        reply: String = "https://example.com/reply", ownerKey: Data = Data(repeating: 4, count: 32)
    ) throws -> NativeSharingInvitationLink {
        .init(
            invitationID: UUID(), shareURL: try #require(URL(string: "https://example.com/share")),
            replyURL: try #require(URL(string: reply)),
            secret: try NativeSyncRecoveryKit(spaceID: SpaceID(), code: Data(repeating: 3, count: 32)),
            ownerKey: ownerKey, bookName: "Synthetic book", role: .viewer,
            expiresAt: Date(timeIntervalSince1970: 1_790_208_000))
    }
}
