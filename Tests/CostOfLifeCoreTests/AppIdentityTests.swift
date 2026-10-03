import CostOfLifeCore
import Testing

@Test("Shared identity matches the product and bundle contract")
func productIdentity() {
    #expect(AppIdentity.name == "Cost Of Life (CoL)")
    #expect(AppIdentity.developer == "po4yka")
    #expect(AppIdentity.bundleIdentifier == "dev.po4yka.costoflife")
}
