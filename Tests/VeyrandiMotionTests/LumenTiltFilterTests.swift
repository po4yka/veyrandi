import Testing
@testable import VeyrandiUI

@Suite("Tilt filter of the light optics")
struct LumenTiltFilterTests {
    private static let interval = 1.0 / 60.0

    @Test("A steady tilt stays the same")
    func steady() {
        var filter = LumenTiltFilter()
        var last = 0.0
        for _ in 0..<60 { last = filter.next(0.2, after: Self.interval) }
        #expect(abs(last - 0.2) < 1e-12)
    }

    @Test("A hand that shakes moves the value much less than the samples move")
    func jitter() {
        var filter = LumenTiltFilter()
        var low = Double.infinity
        var high = -Double.infinity
        for index in 0..<240 {
            let sample = 0.002 * (index.isMultiple(of: 2) ? 1.0 : -1.0)
            let value = filter.next(sample, after: Self.interval)
            if index >= 60 {
                low = min(low, value)
                high = max(high, value)
            }
        }
        #expect(high - low < 0.25 * 0.004)
    }

    @Test("A quick tilt arrives in a short time")
    func follows() {
        var filter = LumenTiltFilter()
        var value = 0.0
        for index in 0..<21 {
            let sample = index < 12 ? 0.3 * Double(index) / 12 : 0.3
            value = filter.next(sample, after: Self.interval)
        }
        #expect(abs(value - 0.3) < 0.03)
    }
}
