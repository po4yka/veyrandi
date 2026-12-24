import VeyrandiApplication
import VeyrandiCore

struct FigureEntry {
    let figure: NativeFigure
    let money: ExactRational?
    let estimated: Bool
    let phrase: Bool
    var inWorkDays = false

    init(_ figure: NativeFigure, money: ExactRational?, estimated: Bool, phrase: Bool = false) {
        self.figure = figure
        self.money = money
        self.estimated = estimated
        self.phrase = phrase
    }

    init(
        hours: ExactRational?, money: ExactRational?, as meaning: NativeFigure.Meaning, estimated: Bool,
        phrase: Bool = false
    ) {
        self.init(NativeFigure(.hours(hours), as: meaning), money: money, estimated: estimated, phrase: phrase)
    }

    init(
        _ money: Money, on day: FinancialDate, as meaning: NativeFigure.Meaning, estimated: Bool,
        phrase: Bool = false
    ) {
        self.init(
            NativeFigure(.dated(money, day), as: meaning), money: ExactRational(money.amount), estimated: estimated,
            phrase: phrase)
    }

    static func sign(of amounts: [ExactRational]) -> ExactRational? {
        if amounts.allSatisfy(\.isZero) { return .zero }
        if amounts.allSatisfy({ !$0.isNegative }) { return .one }
        if amounts.allSatisfy({ !$0.isPositive }) { return NativeLifeTime.difference(.zero, .one) }
        return nil
    }
}

struct FigureState {
    let time: ExactRational?
    let money: ExactRational?
}

public struct FigureWords: Hashable, Sendable {
    public let shown: String
    public let spoken: String
}

struct FigureBlock {
    var entries: [FigureEntry]
    var states: [FigureState] = []
}

protocol FigureModel {}

extension NativeLifeTimeFlow: FigureModel {}
extension NativeBudgetTime: FigureModel {}
extension NativeCapTime: FigureModel {}
extension NativeOwnedItemTime: FigureModel {}
