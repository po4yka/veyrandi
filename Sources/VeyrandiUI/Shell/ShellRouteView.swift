#if os(iOS)
    import SwiftUI

    /// The page of a route. The `switch` has one branch for each page, so the compiler checks that every route has a
    /// page.
    struct ShellRouteView: View {
        let route: ShellRoute

        var body: some View {
            switch route {
            case .analytics(.askAI): AskAIPage()
            case let .accountUnit(_, spaceID, unitID):
                NativeAccountDetail(spaceID: spaceID, unitID: unitID)
            case let .transactionEvent(_, spaceID, eventID):
                NativeTransactionDetail(spaceID: spaceID, eventID: eventID)
            case let .trash(_, spaceID): NativeTrashList(spaceID: spaceID)
            case let .trashedRecord(_, spaceID, groupID): NativeTrashDetail(spaceID: spaceID, groupID: groupID)
            }
        }
    }
#endif
