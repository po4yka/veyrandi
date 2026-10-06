import Testing
import VeyrandiCore

@Test("Shared identity matches the product and bundle contract")
func productIdentity() {
    #expect(AppIdentity.name == "Veyrandi")
    #expect(AppIdentity.developer == "po4yka")
    #expect(AppIdentity.bundleIdentifier == "dev.po4yka.veyrandi")
}
