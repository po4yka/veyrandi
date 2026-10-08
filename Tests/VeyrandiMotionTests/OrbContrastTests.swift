import Testing
@testable import VeyrandiUI

@Suite("Orb mark contrast")
struct OrbContrastTests {
    @Test("Standard contrast keeps a visible floor and frame order", arguments: ThinkingOrbState.allCases)
    func standard(state: ThinkingOrbState) {
        for size in ThinkingOrbSize.allCases {
            for mark in OrbGeometry.frame(state: state, size: size, time: 0.6).marks {
                let drawn = OrbContrast.opacity(mark.opacity, increased: false)
                #expect(drawn >= OrbContrast.standardMinimum && drawn <= 1)
            }
        }
        #expect(OrbContrast.opacity(0.5, increased: false) == 0.5)
        #expect(OrbContrast.opacity(0.7, increased: false) > OrbContrast.opacity(0.5, increased: false))
    }

    @Test("Increased contrast raises every mark and keeps depth cues")
    func increased() {
        for value in [0.0, 0.135, 0.3, 0.65, 0.95, 1.0] {
            let drawn = OrbContrast.opacity(value, increased: true)
            #expect(drawn >= OrbContrast.increasedMinimum && drawn <= 1)
            #expect(drawn >= OrbContrast.opacity(value, increased: false))
        }
        #expect(OrbContrast.opacity(0.9, increased: true) > OrbContrast.opacity(0.3, increased: true))
    }
}
