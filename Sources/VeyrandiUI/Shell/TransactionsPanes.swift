import Foundation
import SwiftUI
import VeyrandiCore

/// What the Record details pane of Transactions shows at a regular width.
enum TransactionsRecordPane: Equatable {
    case record(spaceID: UUID, eventID: UUID)
    /// The record page prints its amount, so hidden mode shows no record.
    case amountsHidden
    case noRecord

    /// The panes need a regular width. Accessibility text sizes keep one column, like the Overview blocks.
    static func shown(widthClass: UserInterfaceSizeClass?, textSize: DynamicTypeSize) -> Bool {
        widthClass == .regular && !textSize.isAccessibilitySize
    }
}

/// The Transactions stack stays the one truth for the open record, so a width change needs no conversion: a first
/// route that opens a Transactions record is the pushed page at a compact width and the detail pane at a regular width.
/// The default record of the pane is not stored, so it leaves with the panes and a compact window shows the list.
extension ShellState {
    /// The record that the person opened in Transactions. Nil while the pane shows its default.
    var openRecordID: UUID? {
        guard case let .transactionEvent(.transactions, _, eventID) = path(for: .transactions).first else { return nil }
        return eventID
    }

    /// The record that the pane shows and the list marks. Hidden mode shows none, and Select mode has no default.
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

    /// Opens a record from its row. The list shows only at the root or beside the pane, so this replaces the stack.
    func openRecord(spaceID: UUID, eventID: UUID) {
        selection = .transactions
        setPath([.transactionEvent(root: .transactions, spaceID: spaceID, eventID: eventID)], for: .transactions)
    }

    /// Opens a linked record. In the pane, a default record first becomes the open one, so Back returns to it as it
    /// does after a row opened the record.
    func openLinkedRecord(_ route: ShellRoute, inRecordPane: Bool) {
        if inRecordPane, selection == .transactions, path(for: .transactions).isEmpty,
            let shown = shownRecordID, case let .transactionEvent(_, spaceID, _) = route
        {
            setPath([.transactionEvent(root: .transactions, spaceID: spaceID, eventID: shown)], for: .transactions)
        }
        open(route)
    }

    /// The pages above the record in the detail pane.
    var recordPanePath: [ShellRoute] {
        let stack = path(for: .transactions)
        return openRecordID == nil ? stack : Array(stack.dropFirst())
    }

    func setRecordPanePath(_ pages: [ShellRoute]) {
        let root = openRecordID == nil ? [] : Array(path(for: .transactions).prefix(1))
        setPath(root + pages, for: .transactions)
    }

    /// Closes an open record that left the current records, so the pane moves to the newest one.
    func closeOpenRecord(unlessActive active: Set<UUID>) {
        guard let openRecordID, !active.contains(openRecordID) else { return }
        setPath(recordPanePath, for: .transactions)
    }
}

extension EnvironmentValues {
    /// True inside the Record details pane of Transactions.
    @Entry var inRecordPane = false
}
