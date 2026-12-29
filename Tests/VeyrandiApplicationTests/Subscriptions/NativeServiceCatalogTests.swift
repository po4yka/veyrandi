import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native service catalog")
struct NativeServiceCatalogTests {
    @Test("Each service of the bundle can be stored in a subscription")
    func bundle() throws {
        #expect(NativeServiceCatalog.all.count > 1_000)
        for brand in NativeServiceCatalog.all {
            #expect(try SubscriptionProfile(kind: brand.kind, service: brand.id).service == brand.id)
            #expect(NativeServiceCatalog.brand(brand.id) == brand)
        }
    }

    @Test("A search finds a service by its name in another script and puts the exact name first")
    func search() {
        #expect(NativeServiceCatalog.search("нетфликс").first?.id == "netflix")
        #expect(NativeServiceCatalog.search(" SPOTI ").first?.id == "spotify")
        #expect(NativeServiceCatalog.search("youtube").first?.id == "youtube-premium")
        #expect(NativeServiceCatalog.search("  ").isEmpty)
        #expect(NativeServiceCatalog.search("no such service").isEmpty)
    }

    @Test("The common services have a mark and add the services of the region")
    func common() {
        let world = NativeServiceCatalog.common(in: nil)
        let local = NativeServiceCatalog.common(in: .init("RU"))
        #expect(world.first?.id == "netflix")
        #expect(world.allSatisfy { $0.mark != nil && $0.regions.isEmpty })
        #expect(Set(world).isSubset(of: local))
        #expect(local.contains { $0.id == "yandex-plus" })
    }

    @Test("A payee with the exact name of one service gets that service")
    func named() {
        #expect(NativeServiceCatalog.named("Netflix")?.id == "netflix")
        #expect(NativeServiceCatalog.named("Netflix gift card") == nil)
        #expect(NativeServiceCatalog.named("Shop") == nil)
        #expect(NativeServiceCatalog.named("Copilot") == nil)
    }

    @Test("A stored service accepts only a plain identifier", arguments: ["", "Netflix", "a b", "https://x.com"])
    func invalid(_ service: String) {
        #expect(throws: DomainValidationError.self) { try SubscriptionProfile(service: service) }
    }
}
