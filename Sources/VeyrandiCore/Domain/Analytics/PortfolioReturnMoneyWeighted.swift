import Foundation

public struct InvestorCashFlow: Hashable, Sendable {
    public let date: FinancialDate
    public let amount: Money
    public init(date: FinancialDate, amount: Money) throws {
        try amount.requireNonzero()
        self.date = date
        self.amount = amount
    }
}

/// The caller asserts this absolute bound covers normalized coefficient rounding,
/// libm power evaluation and accumulation. It is not statistical uncertainty.
public struct MoneyWeightedPolicy: Hashable, Sendable {
    public let bracket: NumericalInterval
    public let tolerance: NumericalTolerance
    public let maximumIterations: Int
    public let normalizedEvaluationError: Double
    /// A caller-asserted lower bound on `|NPV'(r)|` of the normalized evaluator over the bracket.
    /// NPV' is negative for a negative-first flow pattern, so the bound is on the magnitude.
    public let derivativeMagnitudeLowerBound: AnalyticScalar?
    public init(
        bracket: NumericalInterval, tolerance: NumericalTolerance,
        maximumIterations: Int = 256, normalizedEvaluationError: Double,
        derivativeMagnitudeLowerBound: AnalyticScalar? = nil
    ) throws {
        // A relative-only budget shrinks with the root, so it cannot locate a return of zero.
        guard tolerance.absolute > 0 else { throw AnalyticError.invalidTolerance }
        guard bracket.lower.rawValue > -1 else { throw AnalyticError.invalidInterval }
        guard (1...4096).contains(maximumIterations) else { throw AnalyticError.invalidIterationLimit }
        guard normalizedEvaluationError.isFinite, normalizedEvaluationError > 0 else {
            throw AnalyticError.invalidErrorBound
        }
        guard derivativeMagnitudeLowerBound.map({ $0.rawValue > 0 }) ?? true else {
            throw AnalyticError.invalidDerivativeBound
        }
        self.derivativeMagnitudeLowerBound = derivativeMagnitudeLowerBound
        self.bracket = bracket
        self.tolerance = tolerance
        self.maximumIterations = maximumIterations
        self.normalizedEvaluationError = normalizedEvaluationError
    }
}

public enum MoneyWeightedOutcome: Hashable, Sendable {
    case conditionallyUnique(RootEstimate)
    case ambiguousSignPattern
    case noOppositeCashFlows
    case numericalFailure(AnalyticError)
}

public struct MoneyWeightedReturn: Hashable, Sendable {
    public let flows: [InvestorCashFlow]
    public let policy: MoneyWeightedPolicy
    public let outcome: MoneyWeightedOutcome
    public let yearFractionDenominator: Int
}

extension PortfolioReturnEngine {
    public static func moneyWeighted(
        context: FinancialCalculationContext, current: CalculationReadBasis,
        flows: [InvestorCashFlow], policy: MoneyWeightedPolicy
    ) throws -> FinancialCalculationResult<MoneyWeightedReturn> {
        try context.requireCurrent(current)
        guard !flows.isEmpty, flows.count <= 4096 else { throw DomainValidationError.outOfRange("return flows") }
        guard flows.allSatisfy({ $0.date <= context.cutoff }) else {
            return try .init(context: context, formula: "portfolio.mwr", value: nil, gaps: ["cash flow after cutoff"])
        }
        guard let values = try aggregate(flows, context: context) else {
            return try .init(context: context, formula: "portfolio.mwr", value: nil, gaps: ["cash flow FX"])
        }
        let outcome = try moneyWeightedOutcome(values, policy: policy)
        return try .init(
            context: context, formula: "portfolio.mwr",
            value: MoneyWeightedReturn(
                flows: flows, policy: policy, outcome: outcome, yearFractionDenominator: 365))
    }

    private static func aggregate(
        _ flows: [InvestorCashFlow], context: FinancialCalculationContext
    ) throws -> [(date: FinancialDate, value: ExactRational)]? {
        var totals: [FinancialDate: ExactRational] = [:]
        for flow in flows {
            guard let amount = try PortfolioReturnExchange.convert(flow.amount, on: flow.date, context: context) else {
                return nil
            }
            totals[flow.date] = try (totals[flow.date] ?? .zero).adding(amount.value)
        }
        return totals.filter { !$0.value.isZero }.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    private static func moneyWeightedOutcome(
        _ values: [(date: FinancialDate, value: ExactRational)], policy: MoneyWeightedPolicy
    ) throws -> MoneyWeightedOutcome {
        guard let first = values.first,
            values.contains(where: { $0.value.isNegative }), values.contains(where: { $0.value.isPositive })
        else {
            return .noOppositeCashFlows
        }
        // One sign change in the date-ordered net flows leaves at most one positive root for r > -1.
        let signChanges = zip(values, values.dropFirst()).filter { $0.value.isNegative != $1.value.isNegative }.count
        guard signChanges == 1 else { return .ambiguousSignPattern }
        let coefficients = try normalizedCoefficients(values, start: first.date)
        // Quantizing to 15 decimals can drop the only flow of one sign; no root can then be bracketed.
        guard coefficients.contains(where: { $0.value < 0 }), coefficients.contains(where: { $0.value > 0 }) else {
            return .numericalFailure(.coefficientUnderflow)
        }
        do {
            let root = try BracketedRootSolver.solve(
                bracket: policy.bracket, tolerance: policy.tolerance,
                maximumIterations: policy.maximumIterations
            ) { rate in
                var total = 0.0
                for coefficient in coefficients {
                    total += coefficient.value / pow(1 + rate.rawValue, coefficient.years)
                }
                return try NumericalEstimate(
                    value: AnalyticScalar(total),
                    absoluteError: policy.normalizedEvaluationError)
            }
            return .conditionallyUnique(root)
        } catch let error as AnalyticError {
            if case .uncertainEvaluation(let evidence) = error {
                // A throw from the helper keeps the original solver failure.
                if let estimate = try? boundedResidual(evidence, policy: policy) {
                    return .conditionallyUnique(estimate)
                }
            }
            return .numericalFailure(error)
        }
    }

    private static func boundedResidual(
        _ evidence: RootFailureEvidence, policy: MoneyWeightedPolicy
    ) throws -> RootEstimate? {
        guard evidence.evaluations >= 3, let derivative = policy.derivativeMagnitudeLowerBound,
            let point = evidence.lastPoint, let evaluation = evidence.lastEvaluation
        else { return nil }
        let radius = ((abs(evaluation.value.rawValue) + evaluation.absoluteError) / derivative.rawValue).nextUp
        guard radius.isFinite, radius <= (try policy.tolerance.threshold(at: point)) else { return nil }
        let lower = max(evidence.finalBracket.lower.rawValue, (point.rawValue - radius).nextDown)
        let upper = min(evidence.finalBracket.upper.rawValue, (point.rawValue + radius).nextUp)
        let bracket = try NumericalInterval(lower: AnalyticScalar(lower), upper: AnalyticScalar(upper))
        let error = max(point.rawValue - lower, upper - point.rawValue).nextUp
        guard error <= (try policy.tolerance.threshold(at: point)) else { return nil }
        return RootEstimate(
            value: point, finalBracket: bracket, absoluteError: error,
            residual: evaluation, iterations: evidence.iterations, evaluations: evidence.evaluations,
            convergence: .bracketTolerance, method: "bisection with asserted derivative bound", methodVersion: 1,
            conditionalAssumptions: [.continuousFunctionOnInitialBracket, .suppliedErrorsBoundTrueValues])
    }

    private static func normalizedCoefficients(
        _ values: [(date: FinancialDate, value: ExactRational)], start: FinancialDate
    ) throws -> [(value: Double, years: Double)] {
        let magnitudes = try values.map { $0.value.isNegative ? try $0.value.negated() : $0.value }
        let scale = try magnitudes.sorted { try $0.compared(to: $1) == .orderedAscending }.last ?? .one
        return try values.map { entry in
            let normalized = try entry.value.divided(by: scale).quantized(using: DecimalQuantization(scale: 15))
            guard let scalar = Double(normalized.value.canonicalString), scalar.isFinite else {
                throw AnalyticError.nonfiniteValue
            }
            return (scalar, Double(start.days(to: entry.date)) / 365)
        }
    }
}
