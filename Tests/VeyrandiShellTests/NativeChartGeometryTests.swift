import Testing
@testable import VeyrandiUI

struct NativeChartGeometryTests {
    @Test func axisStepFollowsTheOneTwoTwoAndAHalfFiveRule() {
        #expect(NativeChartGeometry.axisStep(span: 4109) == 2000)
        #expect(NativeChartGeometry.axisStep(span: 320) == 100)
        #expect(NativeChartGeometry.axisStep(span: 640) == 200)
        #expect(NativeChartGeometry.axisStep(span: 800) == 250)
        #expect(NativeChartGeometry.axisStep(span: 1600) == 500)
        #expect(NativeChartGeometry.axisStep(span: 0) == 1)
        #expect(NativeChartGeometry.axisStep(span: .nan) == 1)
    }

    @Test func axisTicksAreEvenFromTheFloorToTheCeiling() {
        let axis = NativeChartGeometry.axis(values: [6950, 7480, 7990, 8420, 8760, 8983.22, 11059])
        #expect(axis.domain == 6000...12000)
        #expect(axis.ticks == [6000, 8000, 10000, 12000])
        let flat = NativeChartGeometry.axis(values: [1920, 1920])
        #expect(flat.domain == 1919...1921)
        #expect(flat.ticks == [1919, 1920, 1921])
        let flatZero = NativeChartGeometry.axis(values: [0, 0])
        #expect(flatZero.domain == -1...1)
        #expect(NativeChartGeometry.axisStep(span: 2) == 1)
        #expect(NativeChartGeometry.axisStep(span: 2, minimum: 0) == 1)
        #expect(NativeChartGeometry.axisStep(span: 0.32, minimum: 0) == 0.1)
        #expect(NativeChartGeometry.axis(values: []).domain == 0...1)
    }

    @Test func largeCoordinatesKeepFiniteAscendingTicks() {
        let low = 1e16
        let close = NativeChartGeometry.axis(values: [low, low.nextUp])
        #expect(close.ticks == [low, low.nextUp])

        let limit = Double.greatestFiniteMagnitude
        let wide = NativeChartGeometry.axis(values: [-limit, limit])
        #expect(wide.ticks == [-limit, limit])
        let flat = NativeChartGeometry.axis(values: [limit])
        #expect(flat.domain.lowerBound < limit)
        #expect(flat.ticks == [limit.nextDown, limit])
    }

    @Test func axisIncludesZeroForAChartWithAZeroLine() {
        let axis = NativeChartGeometry.axis(values: [-1334.22, 2075.78], includeZero: true)
        #expect(axis.domain.lowerBound <= -1334.22)
        #expect(axis.domain.upperBound >= 2075.78)
        #expect(axis.ticks.contains(0))
        let positive = NativeChartGeometry.axis(values: [500, 900], includeZero: true)
        #expect(positive.domain.lowerBound == 0)
    }

    @Test func missingValuesBreakRunsAndNoChangeIsInferredAcrossThem() {
        let runs = NativeChartGeometry.runs([1, 2, nil, nil, 3, nil]) { $0 != nil }
        #expect(runs == [[1, 2], [3]])
        #expect(NativeChartGeometry.runs([nil, nil]) { $0 != nil }.isEmpty)
        #expect(NativeChartGeometry.runs([Int]()) { $0 != 0 }.isEmpty)
    }

    @Test func theNearestPointWithAValueWinsAndAMissingValueIsNeverChosen() {
        let positions: [Double?] = [0, 10, nil, 30, 40]
        let indices = Array(positions.indices)
        func nearest(_ target: Double) -> Int? {
            NativeChartGeometry.nearest(to: target, in: indices) { positions[$0] }
        }
        #expect(nearest(12) == 1)
        #expect(nearest(21) == 3)
        #expect(nearest(-50) == 0)
        #expect(nearest(99) == 4)
    }

    @Test func aTieKeepsTheEarlierPointAndNothingIsNearestWithoutAValue() {
        let positions: [Double?] = [0, 10]
        #expect(NativeChartGeometry.nearest(to: 5, in: [0, 1]) { positions[$0] } == 0)
        let missing: [Double?] = [nil, nil]
        #expect(NativeChartGeometry.nearest(to: 5, in: [0, 1]) { missing[$0] } == nil)
        #expect(NativeChartGeometry.nearest(to: 5, in: [Int]()) { _ in 1 } == nil)
        #expect(NativeChartGeometry.nearest(to: 5, in: [0]) { _ in Double.nan } == nil)
    }
}
