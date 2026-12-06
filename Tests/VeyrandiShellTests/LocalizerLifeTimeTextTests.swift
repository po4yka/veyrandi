import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

struct LocalizerLifeTimeTextTests {
    private let english = Localizer(locale: Locale(identifier: "en_US"))
    private let russian = Localizer(locale: Locale(identifier: "ru_RU"))

    private func time(_ hours: String) throws -> NativeLifeTimeValue {
        try NativeLifeTimeValue(hours: ExactRational(ExactDecimal(hours)))
    }

    @Test(
        "The short English time names minutes, hours and days, keeps a minus and signs a gain only when asked",
        arguments: [
            ("0.75", false, "45 min"), ("-0.5", false, "\u{2212}30 min"), ("1.5", false, "1.5 h"),
            ("5", false, "5 h"), ("72", false, "3 d"), ("60", true, "+2.5 d"), ("-1.5", true, "\u{2212}1.5 h"),
            ("0", true, "0 h"), ("0.75", true, "+45 min"),
        ])
    func shortEnglish(hours: String, signed: Bool, expected: String) throws {
        #expect(try english.lifeTime(time(hours), signed: signed) == expected)
    }

    @Test(
        "The short Russian time joins the unit with the abbreviations of the catalog and a decimal comma",
        arguments: [
            ("0.75", false, "45\u{00A0}мин"), ("-0.5", false, "\u{2212}30\u{00A0}мин"), ("1.5", false, "1,5 ч"),
            ("72", false, "3\u{00A0}дн."), ("60", true, "+2,5\u{00A0}дн."), ("0", true, "0 ч"),
        ])
    func shortRussian(hours: String, signed: Bool, expected: String) throws {
        #expect(try russian.lifeTime(time(hours), signed: signed) == expected)
    }

    @Test(
        "The long English time uses the plural of a whole count and the fraction form of a fraction",
        arguments: [
            ("0.0167", false, "1 minute"), ("0.75", false, "45 minutes"), ("1", false, "1 hour"),
            ("5", false, "5 hours"), ("48", false, "2 days"), ("72", false, "3 days"), ("1.5", false, "1.5 hours"),
            ("60", false, "2.5 days"), ("-60", false, "\u{2212}2.5 days"), ("60", true, "+2.5 days"),
            ("-0.5", true, "\u{2212}30 minutes"), ("0", true, "0 hours"), ("-1.5", false, "\u{2212}1.5 hours"),
            ("5", true, "+5 hours"),
        ])
    func longEnglish(hours: String, signed: Bool, expected: String) throws {
        #expect(try english.lifeTimeLong(time(hours), signed: signed) == expected)
    }

    @Test(
        "The long Russian time declines the unit by the count and keeps a decimal comma",
        arguments: [
            ("0.0167", false, "1\u{00A0}минута"), ("0.0334", false, "2\u{00A0}минуты"),
            ("0.75", false, "45\u{00A0}минут"), ("1", false, "1\u{00A0}час"), ("3", false, "3\u{00A0}часа"),
            ("5", false, "5\u{00A0}часов"), ("72", false, "3 дня"), ("120", false, "5 дней"),
            ("1.5", false, "1,5\u{00A0}часа"), ("60", false, "2,5\u{00A0}дня"),
            ("-60", true, "\u{2212}2,5\u{00A0}дня"), ("60", true, "+2,5\u{00A0}дня"),
        ])
    func longRussian(hours: String, signed: Bool, expected: String) throws {
        #expect(try russian.lifeTimeLong(time(hours), signed: signed) == expected)
    }

    @Test(
        "The English limit is a whole phrase for a count of minutes, hours or days, whole or fractional",
        arguments: [
            ("0.5", "30\u{2011}minute"), ("20", "20\u{2011}hour"), ("1.5", "1.5\u{2011}hour"), ("72", "3\u{2011}day"),
            ("60", "2.5\u{2011}day"), ("-20", "\u{2212}20\u{2011}hour"), ("-60", "\u{2212}2.5\u{2011}day"),
            ("-0.5", "\u{2212}30\u{2011}minute"),
        ])
    func limitEnglish(hours: String, expected: String) throws {
        #expect(try english.lifeTimeLimit(time(hours)) == expected)
    }

    @Test(
        "The Russian limit declines the unit by the count",
        arguments: [
            ("0.0167", "1 минута"), ("0.5", "30 минут"), ("1", "1 час"), ("20", "20 часов"), ("1.5", "1,5 часа"),
            ("72", "3 дня"), ("120", "5 дней"), ("60", "2,5 дня"), ("-20", "\u{2212}20 часов"),
        ])
    func limitRussian(hours: String, expected: String) throws {
        #expect(try russian.lifeTimeLimit(time(hours)) == expected)
    }

    @Test(
        "An English figure shows the sign and the wording that its meaning needs, on screen and in VoiceOver",
        arguments: [
            ("0.75", NativeFigure.Meaning.income, "equivalent of +45 min", "equivalent of +45 minutes"),
            ("0.75", NativeFigure.Meaning.cost, "45 min", "45 minutes"),
            ("-30.5", NativeFigure.Meaning.cost, "30.5 h", "30.5 hours"),
            ("60", NativeFigure.Meaning.change, "+2.5 d", "+2.5 days"),
            ("-60", NativeFigure.Meaning.change, "\u{2212}2.5 d", "\u{2212}2.5 days"),
            ("0.75", NativeFigure.Meaning.level, "45 min", "45 minutes"),
            ("-1.5", NativeFigure.Meaning.level, "\u{2212}1.5 h", "\u{2212}1.5 hours"),
        ])
    func figureEnglish(hours: String, meaning: NativeFigure.Meaning, shown: String, spoken: String) throws {
        let figure = try english.figure(time(hours), as: meaning)
        #expect(figure.shown == shown)
        #expect(figure.spoken == spoken)
    }

    @Test(
        "A Russian figure shows the sign and the wording that its meaning needs, on screen and in VoiceOver",
        arguments: [
            ("0.75", NativeFigure.Meaning.income, "эквивалент +45\u{00A0}мин", "эквивалент +45\u{00A0}минут"),
            ("-30.5", NativeFigure.Meaning.cost, "30,5 ч", "30,5\u{00A0}часа"),
            ("-60", NativeFigure.Meaning.change, "\u{2212}2,5\u{00A0}дн.", "\u{2212}2,5\u{00A0}дня"),
            ("72", NativeFigure.Meaning.level, "3\u{00A0}дн.", "3 дня"),
        ])
    func figureRussian(hours: String, meaning: NativeFigure.Meaning, shown: String, spoken: String) throws {
        let figure = try russian.figure(time(hours), as: meaning)
        #expect(figure.shown == shown)
        #expect(figure.spoken == spoken)
    }

    @Test("An estimated English time gets an approximate mark on screen and the word About for VoiceOver")
    func estimatedEnglish() {
        let estimated = english.estimate((shown: "5 h", spoken: "5 hours"), if: true)
        #expect(estimated.shown == "\u{2248}\u{00A0}5 h")
        #expect(estimated.spoken == "About 5 hours")
    }

    @Test("An estimated Russian time gets an approximate mark on screen and the word for VoiceOver")
    func estimatedRussian() {
        let estimated = russian.estimate((shown: "5 ч", spoken: "5\u{00A0}часов"), if: true)
        #expect(estimated.shown == "\u{2248}\u{00A0}5 ч")
        #expect(estimated.spoken == "Примерно 5\u{00A0}часов")
    }

    @Test("An exact time and a time that already has the approximate mark stay as they are")
    func estimateKeepsTime() {
        let exact = english.estimate((shown: "5 h", spoken: "5 hours"), if: false)
        #expect(exact.shown == "5 h")
        #expect(exact.spoken == "5 hours")
        let marked = english.estimate((shown: "\u{2248}\u{00A0}5 h", spoken: "About 5 hours"), if: true)
        #expect(marked.shown == "\u{2248}\u{00A0}5 h")
        #expect(marked.spoken == "About 5 hours")
    }

    @Test(
        "The English cost detail names minutes, hours and days of life with their plural and sign",
        arguments: [
            ("0.0167", "1 minute of your life"), ("0.75", "45 minutes of your life"),
            ("1", "1 hour of your life"), ("5", "5 hours of your life"), ("1.5", "1.5 hours of your life"),
            ("72", "3 days of your life"), ("60", "2.5 days of your life"),
            ("-60", "\u{2212}2.5 days of your life"), ("-1", "\u{2212}1 hour of your life"),
        ])
    func lifeOfYoursEnglish(hours: String, expected: String) throws {
        #expect(try english.lifeOfYours(time(hours)) == expected)
    }

    @Test(
        "The Russian cost detail declines whole counts of minutes, hours and days",
        arguments: [
            ("0.0167", "1\u{00A0}минута вашей жизни"), ("0.75", "45\u{00A0}минут вашей жизни"),
            ("5", "5\u{00A0}часов вашей жизни"), ("72", "3\u{00A0}дня вашей жизни"),
            ("120", "5\u{00A0}дней вашей жизни"), ("1.5", "1,5\u{00A0}часа вашей жизни"),
            ("-60", "\u{2212}2,5\u{00A0}дня вашей жизни"),
        ])
    func lifeOfYoursRussian(hours: String, expected: String) throws {
        #expect(try russian.lifeOfYours(time(hours)) == expected)
    }
}
