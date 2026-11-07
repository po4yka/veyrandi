import SwiftUI
import VeyrandiCore

/// The summary sentence of a budget with an envelope over its limit (DESIGN.md section 4): one amount and one
/// category chip. Hidden mode has no sentence, because the category is chosen by rank.
struct NativeBudgetOverSentence: Hashable {
    let chip: SummaryChip
    let over: Money

    init?(
        categoryID: EntityID<VeyrandiCore.Category>, name: String, icon: CategoryIcon?, over: Money, color: Color,
        hidden: Bool
    ) {
        guard !hidden else { return nil }
        chip = .init(kind: .category(categoryID, color: color), name: name, glyph: icon?.rawValue)
        self.over = over
    }
}
