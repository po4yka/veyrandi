import Testing

@testable import VeyrandiUI

struct NativeLifeLineTests {
    @Test func placesFollowTheAges() {
        let scale = NativeLifeLineScale(age: 40, low: 20, median: 40, high: 60, independence: 10)
        #expect(scale.age == 0.4)
        #expect(scale.low == 0.6)
        #expect(scale.median == 0.8)
        #expect(scale.free == 0.5)
    }

    @Test func aScenarioBeyondTheLineHasNoFlag() {
        #expect(NativeLifeLineScale(age: 40, low: 20, median: 40, high: 60, independence: 61).free == nil)
        #expect(NativeLifeLineScale(age: 40, low: 20, median: 40, high: 60, independence: .infinity).free == nil)
        #expect(NativeLifeLineScale(age: 40, low: 20, median: 40, high: 60, independence: nil).free == nil)
    }
}
