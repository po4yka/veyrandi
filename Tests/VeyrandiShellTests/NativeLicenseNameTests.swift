import Testing

@testable import VeyrandiUI

@Suite("License names")
struct NativeLicenseNameTests {
    @Test("Each license has its own name and a unique identifier")
    func namesAndIdentifiers() {
        let names = NativeOpenSourceLicense.allCases.map(\.name)
        #expect(names == ["Geist", "Lucide", "Thinking Orbs"])
        let identifiers = NativeOpenSourceLicense.allCases.map(\.id)
        #expect(Set(identifiers).count == identifiers.count)
        #expect(NativeOpenSourceLicense.geist.id == "geist")
    }
}
