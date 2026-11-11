#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The page of a route. The `switch` has one branch for each page, so the compiler checks that every route has a
    /// page.
    struct ShellRouteView: View {
        let route: ShellRoute
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots

        var body: some View {
            if let width = route.readableWidth {
                page.modifier(NativeReadableColumn(width: width))
            } else {
                page
            }
        }

        @ViewBuilder private var page: some View {
            switch route {
            case .analytics(.askAI): AskAIPage()
            case let .analytics(.historyRun(runID)): NativeAnalysisHistoryDetail(runID: .init(runID))
            case let .analytics(.monthStory(year, month)): NativeMonthStoryPage(year: year, month: month)
            case let .analytics(.overview(spaceID, overview)): OverviewRouteView(spaceID: spaceID, route: overview)
            case let .analytics(report): NativeAnalyticsRouteView(route: report)
            case .calendar: NativeCalendarPage()
            case let .accountUnit(_, spaceID, unitID):
                NativeAccountDetail(spaceID: spaceID, unitID: unitID)
            case let .transactionEvent(_, spaceID, eventID):
                NativeTransactionDetail(spaceID: spaceID, eventID: eventID)
            case let .trash(_, spaceID): NativeTrashList(spaceID: spaceID, context: .root)
            case let .trashedRecord(_, spaceID, groupID): NativeTrashDetail(spaceID: spaceID, groupID: groupID)
            case let .accounts(root, _):
                NativeAccountList(root: root, cutoff: root == .overview ? snapshots?.snapshot?.query.today : nil) {
                    EmptyView()
                }
            case let .budget(root, _, budgetID): NativeBudgetRoutePage(budgetID: .init(budgetID), root: root)
            case let .budgetDays(_, _, budgetID, periodID):
                NativeBudgetPaceDaysPage(budgetID: .init(budgetID), periodID: .init(periodID))
            case let .subscriptionCosts(root, spaceID):
                NativeSubscriptionCostsPage(root: root).nativeOpensInsight(.subscriptions, spaceID: spaceID)
            case .purchaseDecisions: NativePurchaseDecisionsPage()
            case .subscriptionReview: NativeSubscriptionReviewPage()
            case let .subscriptions(root, _): NativeSubscriptionListPage(root: root)
            case let .goal(_, _, goalID): NativeGoalDetail(goalID: .init(goalID))
            case let .subscription(_, _, ownerID): NativeSubscriptionDetail(ownerID: .init(ownerID))
            case let .debt(_, _, debtID): NativeDebtDetail(debtID: .init(debtID))
            case let .investment(_, _, positionID): NativeInvestmentDetail(positionID: .init(positionID))
            case let .noncash(_, _, positionID): NativeNoncashDetail(positionID: .init(positionID))
            case .portfolio: NativePortfolioReviewPage()
            case let .lifeTools(root, _): NativeLifeToolsPage(root: root)
            case let .shoppingList(_, _, listID): NativeShoppingListPage(listID: listID)
            case let .weekendWindow(_, _, windowID): NativeWeekendWindowPage(windowID: windowID)
            case let .business(_, _, businessID): NativeBusinessPage(businessID: businessID)
            case let .job(_, _, jobID): NativeJobPage(jobID: .init(jobID))
            case let .habit(_, _, habitID): NativeHabitPage(habitID: .init(habitID))
            case let .ownedItem(root, _, itemID): NativeOwnedItemPage(root: root, itemID: .init(itemID))
            case let .plans(root, _): NativePlansPage(root: root)
            case let .plan(_, _, planID): NativePlanPage(planID: planID)
            case let .overview(spaceID, overview): OverviewRouteView(spaceID: spaceID, route: overview)
            case let .planningOverview(spaceID, overview):
                OverviewRouteView(spaceID: spaceID, route: overview).environment(\.nativeOverviewRouteRoot, .planning)
            }
        }
    }

    /// The budget page by the saved mode of the budget. The route names the budget and the root of its stack.
    private struct NativeBudgetRoutePage: View {
        let budgetID: EntityID<Budget>
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger

        private var isCashAssignment: Bool {
            ledger.book?.planning.budgets.first { $0.budget.id == budgetID }?.budget.definition.mode == .cashAssignment
        }

        var body: some View {
            if isCashAssignment {
                NativeCashBudgetDetail(budgetID: budgetID)
            } else {
                NativeBudgetDetail(budgetID: budgetID, root: root)
            }
        }
    }
#endif
