import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

struct NativeIndependenceSceneTests {
    private func inputs(
        spending: Double = 24_000, saving: Double = 20_000, savings: Double = 100_000, rate: Double = 0.04,
        real: Double = 0
    ) -> IndependenceInputs {
        IndependenceInputs(spending: spending, saving: saving, savings: savings, withdrawalRate: rate, realReturn: real)
    }

    private func scene(
        _ inputs: IndependenceInputs, cost: IndependenceCost? = nil, after previous: NativeIndependenceScene? = nil
    ) -> NativeIndependenceScene {
        let target = NativeIndependencePreview.target(
            spending: inputs.spending, withdrawalRate: inputs.withdrawalRate)
        return NativeIndependenceScene(.init(target: target, inputs: inputs, cost: cost), after: previous)
    }

    @Test(arguments: [
        (0.0, 25.0), (0.05, 14.206_699_083), (-0.02, 40.139_680_463),
    ])
    func theLinesMeetAtTheTimeOfTheScenario(real: Double, years: Double) throws {
        let scene = scene(inputs(real: real))
        let place = try #require(scene.meeting)
        #expect(abs(place * scene.years - years) < 1e-6)
        #expect(abs(scene.saved.level(at: place) * scene.amount - 600_000) < 1e-3)
        #expect(scene.known == 1 && scene.aimed == 1 && scene.forked == 0)
    }

    @Test func anUnreachableTargetKeepsItsLineAndHasNoMeeting() {
        let scene = scene(inputs(real: -0.1))
        #expect(scene.known == 1 && scene.aimed == 1)
        #expect(scene.meeting == nil)
        #expect(scene.saved.level(at: 1) < scene.target)
    }

    @Test func aReachedTargetMeetsAtTheStart() {
        let scene = scene(inputs(savings: 650_000))
        #expect(scene.meeting == 0 && scene.passed == 1)
        #expect(scene.saved.start > scene.target && scene.saved.start <= 0.8)
    }

    @Test func missingInputsDrawNoSavingsLine() {
        let empty = NativeIndependenceScene(.init(target: nil, inputs: nil, cost: nil))
        #expect(empty.known == 0 && empty.aimed == 0 && empty.meeting == nil)
        let aimed = NativeIndependenceScene(.init(target: 600_000, inputs: nil, cost: nil))
        #expect(aimed.known == 0 && aimed.aimed == 1 && aimed.meeting == nil)
        #expect(scene(inputs(saving: 0)).known == 0)
    }

    @Test func aYearlyCostMovesTheTargetAndTheMeeting() throws {
        let scene = scene(inputs(), cost: .yearly(1_000))
        let later = try #require(scene.spentMeeting)
        #expect(abs(scene.raised * scene.amount - 625_000) < 1e-3)
        #expect(abs(later * scene.years - 525_000.0 / 19_000) < 1e-6)
        #expect(self.scene(inputs(), cost: .yearly(20_000)).forked == 0)
    }

    @Test func aCostThatTheEngineRefusesDrawsNoFork() {
        #expect(scene(inputs(), cost: .once(-2_000)) == scene(inputs()))
    }

    @Test(arguments: [
        ("en_US", "24000.5", "2.31", "2.31%"), ("ru_RU", "24000,5", "2,31", "2,31\u{202F}%"),
        ("de_DE", "24000,5", "2,31", "2,31\u{202F}%"),
    ])
    func aDraftKeepsTheStoredValues(identifier: String, spending: String, rate: String, share: String) throws {
        let locale = Locale(identifier: identifier)
        let currency = try Currency(code: "EUR")
        var draft = NativeIndependenceDraft(nil, locale: locale)
        #expect(draft.inputs(currency: currency, locale: locale) == nil)
        (draft.spending, draft.saving, draft.savings) = (spending, "20000", "100000")
        (draft.withdrawal, draft.real) = (rate, "0" + String(try #require(locale.decimalSeparator)))
        let inputs = try #require(draft.inputs(currency: currency, locale: locale))
        #expect(inputs.spending.amount == ExactDecimal(exactly: "24000.5"))
        let shown = NativeIndependenceDraft(inputs, locale: locale)
        #expect(shown.inputs(currency: currency, locale: locale) == inputs)
        #expect(NativeIndependenceText.share(inputs.withdrawalPercent, locale: locale) == share)
        #expect(
            !draft.hasInvalidAmount(currency: currency, locale: locale)
                && !NativeIndependenceDraft.rejectsPercent(draft.real, locale))
    }

    @Test func theFirstInputWithoutAValueIsNamedOnceAnInputIsGiven() throws {
        let currency = try Currency(code: "EUR")
        let locale = Locale(identifier: "en_US")
        var draft = NativeIndependenceDraft(nil, locale: locale)
        #expect(draft.missing(currency: currency, locale: locale) == nil)
        draft.withdrawal = "4"
        #expect(draft.missing(currency: currency, locale: locale) == "Yearly spending")
        (draft.spending, draft.saving, draft.savings) = ("24000", "20000", "abc")
        #expect(draft.missing(currency: currency, locale: locale) == "Current savings")
        (draft.savings, draft.real) = ("0", "0")
        #expect(draft.missing(currency: currency, locale: locale) == nil)
        #expect(draft.missing(currency: nil, locale: locale) == nil)
    }

    @Test func aWholeAmountRoundsUpWithoutBinaryNoise() throws {
        let currency = try Currency(code: "EUR")
        let locale = Locale(identifier: "en_US")
        #expect(28_000 / (2.8 / 100) > 1_000_000.0)
        #expect(NativeIndependenceText.whole(28_000 / (2.8 / 100), currency: currency, locale: locale) == "€1,000,000")
        #expect(NativeIndependenceText.whole(1_038_961.04, currency: currency, locale: locale) == "€1,038,962")
        #expect(NativeIndependenceText.whole(.infinity, currency: currency, locale: locale) == nil)
    }

    @Test func aLowerRateRaisesTheLineAndMovesTheMeetingLater() throws {
        let four = scene(inputs())
        let lower = scene(inputs(rate: 0.0231), after: four)
        #expect(lower.target > four.target)
        #expect(try #require(lower.meeting) > (try #require(four.meeting)))
        let back = scene(inputs(), after: lower)
        #expect(back.target < lower.target)
        #expect(try #require(back.meeting) < (try #require(lower.meeting)))
    }
}
