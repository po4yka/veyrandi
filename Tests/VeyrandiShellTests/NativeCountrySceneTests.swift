#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiIntegrations

    @testable import VeyrandiUI

    struct NativeCountrySceneTests {
        @Test func eachCountryWithALifeTableHasItsOwnScene() throws {
            let tables = try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release)
            #expect(tables.countries.subtracting(NativeCountryScene.all.keys) == [])
        }
    }
#endif
