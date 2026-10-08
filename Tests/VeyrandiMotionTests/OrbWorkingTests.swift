import Testing
@testable import VeyrandiUI

@Suite("Working orb geometry")
struct OrbWorkingTests {
    @Test("Working changes with time and uses a smaller inline profile")
    func working() {
        let regular = OrbGeometry.frame(state: .working, size: .regular, time: 0)
        let inline = OrbGeometry.frame(state: .working, size: .inline, time: 0)
        #expect(regular.dots.count > inline.dots.count)
        #expect(regular != OrbGeometry.frame(state: .working, size: .regular, time: 1))
        #expect(regular == OrbGeometry.frame(state: .working, size: .regular, time: 0))
    }
}
