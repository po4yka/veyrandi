import Foundation
import Testing
import VeyrandiApplication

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

    @Test("Only a join link of the app is an invitation")
    func invitationURL() throws {
        let scheme = NativeSharingInvitationLink.scheme
        let host = NativeSharingInvitationLink.host
        #expect(NativeSharingInvitationLink.isInvitation(try #require(URL(string: "\(scheme)://\(host)#payload"))))
        #expect(!NativeSharingInvitationLink.isInvitation(try #require(URL(string: "\(scheme)://open"))))
        #expect(!NativeSharingInvitationLink.isInvitation(try #require(URL(string: "https://\(host)"))))
    }
}
