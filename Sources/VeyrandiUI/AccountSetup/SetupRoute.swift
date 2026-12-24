import Foundation
import VeyrandiCore

enum SetupPage: Int, CaseIterable, Sendable {
    case color, currency, place, balance, opened, hour, price, country, birth, life, ready
}

struct SetupRoute: Hashable, Sendable {
    let personal: Bool
    var asksRate = true
    var asksLife = true

    var pages: [SetupPage] {
        guard personal else { return [.currency, .place, .balance] }
        return [.color, .currency, .place, .balance, .opened] + (asksRate ? [.hour, .price] : [])
            + (asksLife ? [.country, .birth, .life] : []) + [.ready]
    }

    func progress(of page: SetupPage) -> Double {
        let pages = pages
        return Double(pages.firstIndex(of: page) ?? 0) / Double(pages.count - 1)
    }

    func next(after page: SetupPage) -> SetupPage? {
        let pages = pages
        return pages.firstIndex(of: page).flatMap { pages.indices.contains($0 + 1) ? pages[$0 + 1] : nil }
    }

    func previous(before page: SetupPage, hasPrice: Bool) -> SetupPage? {
        let pages = pages
        guard page != .opened, page != .ready, let index = pages.firstIndex(of: page), index > 0,
            pages[index - 1] != .opened
        else { return nil }
        return pages[index - 1] == .price && !hasPrice ? .hour : pages[index - 1]
    }

    func skipped(_ page: SetupPage) -> SetupPage? {
        switch page {
        case .hour: next(after: .price)
        case .country, .birth, .life: .ready
        default: nil
        }
    }
}

struct SetupPrice: Hashable, Sendable {
    static let week = 40

    let rate: Money
    private let step: Money
    private let limit: Int
    private(set) var count = 1
    private(set) var amount: Money

    init?(rate: Money) {
        guard rate.isPositive else { return nil }
        let hourly = rate.amount.doubleApproximation
        let exponent = max(Int(floor(log10(hourly / 4))), -rate.currency.minorUnits)
        let unit = pow(10, Double(exponent))
        let digit = [1, 2, 5].first { Double($0) * unit >= hourly / 4 } ?? 10
        let size = Decimal(sign: .plus, exponent: exponent, significand: Decimal(digit))
        guard let step = Money(exactly: "\(size)", currency: rate.currency) else { return nil }
        self.rate = rate
        self.step = step
        amount = step
        var most = rate.amount.decimalValue * Decimal(Self.week) / step.amount.decimalValue
        var whole = Decimal()
        NSDecimalRound(&whole, &most, 0, .down)
        limit = NSDecimalNumber(decimal: whole).intValue
        move(toLines: 1.6)
    }

    var lines: Double { amount.amount.doubleApproximation / rate.amount.doubleApproximation }

    var hours: ExactRational? {
        do { return try ExactRational(numerator: amount.amount, denominator: rate.amount) } catch { return nil }
    }

    mutating func move(toLines lines: Double) {
        set(Int((lines * rate.amount.doubleApproximation / step.amount.doubleApproximation).rounded()))
    }

    mutating func move(by steps: Int) { set(count + steps) }

    private mutating func set(_ next: Int) {
        let next = min(max(next, 1), limit)
        do {
            amount = try step.multiplied(by: ExactDecimal(integer: Int64(next)))
            count = next
        } catch { return }
    }
}
