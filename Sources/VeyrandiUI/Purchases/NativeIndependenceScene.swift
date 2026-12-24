import Foundation
import SwiftUI
import VeyrandiCore

struct NativeIndependenceCurve: Equatable, Animatable {
    var start: Double
    var flow: Double
    var bend: Double

    var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
        get { .init(start, .init(flow, bend)) }
        set { (start, flow, bend) = (newValue.first, newValue.second.first, newValue.second.second) }
    }

    static let loose = Self(start: 0.2, flow: 0, bend: 0)

    func level(at place: Double) -> Double {
        start + flow * (abs(bend) < 1e-9 ? place : expm1(bend * place) / bend)
    }

    func meeting(_ target: Double) -> Double? {
        guard start < target else { return 0 }
        guard flow > 0 else { return nil }
        let rise = (target - start) / flow
        let place = abs(bend) < 1e-9 ? rise : log1p(bend * rise) / bend
        return place.isFinite ? place : nil
    }
}

extension NativeIndependenceCurve {
    init(_ inputs: IndependenceInputs, years: Double, amount: Double) {
        let growth = log1p(inputs.realReturn)
        let pace = inputs.realReturn == 0 ? 1 : growth / inputs.realReturn
        self.init(
            start: inputs.savings / amount,
            flow: (inputs.saving + inputs.realReturn * inputs.savings) * pace * years / amount,
            bend: growth * years)
    }
}

struct NativeIndependencePreview: Equatable {
    let target: Double?
    let inputs: IndependenceInputs?
    let cost: IndependenceCost?

    var scenario: Result<IndependenceScenario, IndependenceGap>? { inputs.map(IndependenceEngine.scenario) }

    var after: IndependenceInputs? {
        guard let inputs, let cost else { return nil }
        switch IndependenceEngine.delay(inputs: inputs, cost: cost) {
        case .success, .failure(.unreachable): return inputs.after(cost)
        case .failure: return nil
        }
    }

    var raised: Double? {
        after.flatMap { Self.target(spending: $0.spending, withdrawalRate: $0.withdrawalRate) }
    }

    static func target(spending: Double, withdrawalRate: Double) -> Double? {
        let steady = IndependenceInputs(
            spending: spending, saving: 1, savings: 0, withdrawalRate: withdrawalRate, realReturn: 0)
        guard case .success(let scenario) = IndependenceEngine.scenario(steady) else { return nil }
        return scenario.target
    }
}

@Animatable
struct NativeIndependenceScene: Equatable {
    var saved = NativeIndependenceCurve.loose
    var spent = NativeIndependenceCurve.loose
    var target = Self.rest
    var raised = Self.rest
    var years = 10.0
    var known = 0.0
    var aimed = 0.0
    var forked = 0.0
    var passed = 0.0
    @AnimatableIgnored var amount = 1.0

    static let rest = 0.62
    private static let height = 0.35...0.8
    private static let width = 0.45...0.88
    private static let longest = 100.0
}

extension NativeIndependenceScene {
    var meeting: Double? { known > 0 ? saved.meeting(target) : nil }
    var spentMeeting: Double? { forked > 0 ? spent.meeting(raised) : nil }

    init(_ preview: NativeIndependencePreview, after previous: Self? = nil) {
        self.init()
        guard let aim = preview.target else { return }
        aimed = 1
        let after = preview.after
        let raisedAim = preview.raised
        let held = preview.inputs?.savings ?? 0
        amount = Self.span(
            max(aim, held, min(raisedAim ?? 0, aim * 2)), previous: previous?.aimed == 1 ? previous?.amount : nil,
            room: Self.height)
        target = aim / amount
        raised = target
        guard let inputs = preview.inputs, let scenario = preview.scenario, let time = Self.time(scenario) else {
            return
        }
        known = 1
        passed = time == 0 ? 1 : 0
        let afterTime = after.flatMap { Self.time(IndependenceEngine.scenario($0)) }
        years = Self.years(time, after: afterTime, inputs: inputs, previous: previous?.known == 1 ? previous : nil)
        saved = NativeIndependenceCurve(inputs, years: years, amount: amount)
        spent = saved
        guard let after, let raisedAim, afterTime != nil else { return }
        forked = 1
        spent = NativeIndependenceCurve(after, years: years, amount: amount)
        raised = raisedAim / amount
    }

    private static func time(_ scenario: Result<IndependenceScenario, IndependenceGap>) -> Double? {
        switch scenario {
        case .success(let scenario): scenario.years
        case .failure(.unreachable): .infinity
        case .failure: nil
        }
    }

    private static func years(_ time: Double, after: Double?, inputs: IndependenceInputs, previous: Self?) -> Double {
        guard time.isFinite else {
            return inputs.realReturn < 0 ? min(max(-3 / log1p(inputs.realReturn), 5), longest) : 30
        }
        let later = after.flatMap { $0.isFinite ? $0 : nil } ?? 0
        guard time > 0 || later > 0 else { return min(previous?.years ?? 10, 30) }
        let shown = span(time > 0 ? time : later, previous: previous?.years, room: width)
        return time > 0 && later <= time * 1.9 ? max(shown, later / 0.95) : shown
    }

    private static func span(_ value: Double, previous: Double?, room: ClosedRange<Double>) -> Double {
        guard value > 0 else { return previous ?? 1 }
        guard let previous, previous > 0 else { return value / rest }
        let share = value / previous
        guard share > room.lowerBound / 2, share < room.upperBound * 2 else { return value / rest }
        return value / min(max(share, room.lowerBound), room.upperBound)
    }
}
