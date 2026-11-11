import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

/// A widget category row shows the stored glyph of its category (DESIGN.md section 2).
struct SystemSurfaceCategoryGlyphTests {
    private func category(icon: CategoryIcon?, id: Bool = true) throws -> NativeOverviewCategory {
        NativeOverviewCategory(
            categoryID: id ? EntityID(UUID()) : nil, isOther: false, name: id ? "Transport" : nil,
            amount: ExactQuantity(value: ExactRational(try ExactDecimal("12.50")), unit: .money(.eur)), share: nil,
            percent: nil,
            compactPercent: nil, eventIDs: [], complete: true, isEstimated: false, icon: icon, color: nil)
    }

    @Test func aCategoryCarriesItsStoredGlyph() throws {
        let row = SystemSurfaceCashFlow.Category(try category(icon: .bus), amount: nil)
        #expect(row.icon == "bus")
    }

    @Test func uncategorizedHasNoGlyph() throws {
        let row = SystemSurfaceCashFlow.Category(try category(icon: nil, id: false), amount: nil)
        #expect(row.icon == nil)
    }
}
