public import VeyrandiCore

public struct NativeFigure: Sendable {
    public enum Meaning: Hashable, Sendable {
        case cost
        case income
        case level
        case change
    }

    public enum Valuation: Sendable {
        case dated(Money, FinancialDate)
        case hours(ExactRational?)
        case refund(EventComponent, FinancialDate, NativeLifeTimeRefunds)
        case parts(Result<[NativeLifeTimePart], any Error>)
    }

    public let valuation: Valuation
    public let meaning: Meaning

    public init(_ valuation: Valuation, as meaning: Meaning) {
        self.valuation = valuation
        self.meaning = meaning
    }

    public func time(in lifeTime: NativeLifeTime) -> NativeLifeTimeValue? {
        switch valuation {
        case .dated(let amount, let date):
            return lifeTime.value(of: amount, on: date)
        case .hours(let hours):
            return NativeLifeTimeValue.shown(hours)
        case .refund(let component, let date, let refunds):
            do {
                guard
                    case .success(let value) = try lifeTime.refundValue(
                        component: component, on: date, refunds: refunds)
                else { return nil }
                return value
            } catch {
                NativeFailureLog.record("life time refund figure", error)
                return nil
            }
        case .parts(let parts):
            do {
                guard case .success(let value) = try lifeTime.value(of: parts.get()) else { return nil }
                return value
            } catch {
                NativeFailureLog.record("life time parts figure", error)
                return nil
            }
        }
    }

    public static func block(_ figures: [NativeFigure], in lifeTime: NativeLifeTime) -> [NativeLifeTimeValue]? {
        var values: [NativeLifeTimeValue] = []
        for figure in figures {
            guard let value = figure.time(in: lifeTime) else { return nil }
            values.append(value)
        }
        return values
    }
}
