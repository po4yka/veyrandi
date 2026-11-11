import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A budget warning names one over envelope and its overspend, once for each envelope and period (DESIGN.md §12).
struct SystemSurfaceBudgetWarningTests {
    private let space = UUID()
    private let budgetID = UUID()
    private let transport = UUID()

    private func budget(over: Bool?, remaining: String?) throws -> SystemSurfaceBudget {
        let start = try FinancialDate(year: 2026, month: 9, day: 1)
        let end = try FinancialDate(year: 2026, month: 9, day: 30)
        let amount = try remaining.map { SystemSurfaceAmount(try Money($0, currency: .eur)) }
        return .init(
            budgetID: budgetID, name: "Monthly", period: try FinancialDateRange(start: start, end: end), daysLeft: 6,
            limit: nil, spent: nil, remaining: nil, isOver: over == true ? false : over, cumulative: [],
            envelopes: [.init(id: transport, name: "Transport", remaining: amount, isOver: over)])
    }

    @Test func anOverEnvelopeWarnsWithItsOverspend() throws {
        let warnings = SystemSurfaceBudgetWarning.warnings(
            [try budget(over: true, remaining: "-66.22")], spaceID: space, appLocked: false, showAmounts: true)
        let warning = try #require(warnings.first)
        #expect(warnings.count == 1)
        #expect(warning.disclosure == .shown(envelope: "Transport", over: try Money("66.22", currency: .eur)))
        #expect(warning.id == "warn.\(budgetID.uuidString).\(transport.uuidString).2026-9-1")
        #expect(warning.link == .budget(spaceID: space, budgetID: budgetID))
    }

    @Test func withoutPermissionOrBehindTheLockTheWarningIsGeneric() throws {
        let over = [try budget(over: true, remaining: "-1")]
        let locked = SystemSurfaceBudgetWarning.warnings(over, spaceID: space, appLocked: true, showAmounts: true)
        let generic = SystemSurfaceBudgetWarning.warnings(over, spaceID: space, appLocked: false, showAmounts: false)
        #expect(locked.map(\.disclosure) == [.generic])
        #expect(generic.map(\.disclosure) == [.generic])
    }

    @Test func aWithinOrUnknownEnvelopeDoesNotWarn() throws {
        for value in [try budget(over: false, remaining: "5"), try budget(over: nil, remaining: nil)] {
            #expect(
                SystemSurfaceBudgetWarning.warnings([value], spaceID: space, appLocked: false, showAmounts: true)
                    .isEmpty)
        }
    }
}
