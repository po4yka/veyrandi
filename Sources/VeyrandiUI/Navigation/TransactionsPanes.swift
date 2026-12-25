import Foundation
import SwiftUI
import VeyrandiCore

enum TransactionsRecordPane: Equatable {
    case record(spaceID: UUID, eventID: UUID)
    case amountsHidden
    case noRecord

    static func shown(widthClass: UserInterfaceSizeClass?, textSize: DynamicTypeSize) -> Bool {
        widthClass == .regular && !textSize.isAccessibilitySize
    }
}

extension ShellState {
    var openRecordID: UUID? {
        guard case let .transactionEvent(.transactions, _, eventID) = path(for: .transactions).first else { return nil }
        return eventID
    }

    var shownRecordID: UUID? {
        if amountsHidden { return nil }
        return openRecordID ?? (transactions.selecting ? nil : transactions.firstRecord?.rawValue)
    }

    func recordPane(spaceID: UUID) -> TransactionsRecordPane {
        if amountsHidden { return .amountsHidden }
        guard let eventID = shownRecordID else { return .noRecord }
        if case let .transactionEvent(.transactions, openSpaceID, openID) = path(for: .transactions).first,
            openID == eventID
        {
            return .record(spaceID: openSpaceID, eventID: eventID)
        }
        return .record(spaceID: spaceID, eventID: eventID)
    }

    func emptyMonthFillsWindow(
        _ month: FinancialDateRange?, listIsEmpty: Bool?, events: @autoclosure () -> [LedgerEvent]
    ) -> Bool {
        guard let month, path(for: .transactions).isEmpty,
            transactions.showsWholeMonth(month, amountsHidden: amountsHidden)
        else { return false }
        return listIsEmpty
            ?? !events().contains { $0.metadata.state.isActive && month.contains($0.dates.financialDate) }
    }

    func openRecord(spaceID: UUID, eventID: UUID) {
        selection = .transactions
        setPath([.transactionEvent(root: .transactions, spaceID: spaceID, eventID: eventID)], for: .transactions)
    }

    func openLinkedRecord(_ route: ShellRoute, inRecordPane: Bool) {
        if inRecordPane, selection == .transactions, path(for: .transactions).isEmpty,
            let shown = shownRecordID, case let .transactionEvent(_, spaceID, _) = route
        {
            setPath([.transactionEvent(root: .transactions, spaceID: spaceID, eventID: shown)], for: .transactions)
        }
        open(route)
    }

    var recordPanePath: [ShellRoute] {
        let stack = path(for: .transactions)
        return openRecordID == nil ? stack : Array(stack.dropFirst())
    }

    func setRecordPanePath(_ pages: [ShellRoute]) {
        let root = openRecordID == nil ? [] : Array(path(for: .transactions).prefix(1))
        setPath(root + pages, for: .transactions)
    }

    func closeOpenRecord(unlessActive isActive: (UUID) -> Bool) {
        guard let openRecordID, !isActive(openRecordID) else { return }
        setPath(recordPanePath, for: .transactions)
    }
}

extension EnvironmentValues {
    @Entry var inRecordPane = false
}
