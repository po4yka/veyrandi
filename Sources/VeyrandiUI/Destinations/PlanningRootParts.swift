#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication

    struct PlanningDraftRoute: Identifiable {
        let value: NativePlanningDraft
        var id: UUID { value.id }
    }
#endif
