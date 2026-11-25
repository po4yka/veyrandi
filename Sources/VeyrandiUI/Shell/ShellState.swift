public import Foundation
public import Observation
public import VeyrandiCore

/// A sheet that the shell can present. At most one is open.
public enum ShellSheet: String, Identifiable, Hashable, Sendable {
    case add
    case settings

    public var id: String { rawValue }
}

/// A periodic review that Ask AI sends next, through its normal request.
public struct ShellAIReviewRequest: Hashable, Sendable {
    public let policy: UUID
    public let period: FinancialDate
    public let monthly: Bool
    public init(policy: UUID, period: FinancialDate, monthly: Bool) {
        self.policy = policy; self.period = period; self.monthly = monthly
    }
}

/// The scope that a card hands to Ask AI: its first day, or nil for the default month; every account.
public struct ShellAIScopeRequest: Hashable, Sendable {
    public let start: FinancialDate?
    public init(start: FinancialDate?) { self.start = start }
}

/// The in-memory state of the shell: the selected destination, one stack for each destination, the open sheet, and
/// the Hide amounts flag. Nothing here persists.
@MainActor @Observable
public final class ShellState {
    public var selection: RootDestination {
        didSet { if selection != oldValue { sheetFocusReturn = nil } }
    }
    public private(set) var paths: [RootDestination: [ShellRoute]]
    public var sheet: ShellSheet? {
        didSet {
            if sheet != nil { sheetFocusReturn = nil }
            if sheet != .add { addDate = nil }
        }
    }
    /// The day that the open Add sheet starts with. Nil means today. It clears when Add closes.
    public private(set) var addDate: FinancialDate?
    /// The saved draft that the next Add sheet opens for review, after a Record action.
    public internal(set) var reviewDraftID: UUID?
    /// The periodic review that Ask AI takes when it opens. Ask AI clears it.
    public var pendingAIReview: ShellAIReviewRequest?
    /// The scope of an "Ask about this" card. Ask AI takes it, with an empty composer, and sends nothing.
    public var pendingAIScope: ShellAIScopeRequest?

    /// The question of a run that Ask again sends from its detail page. Ask AI takes it and clears it.
    public var pendingAIQuestion: String?

    /// Opens Ask AI and sends the question of an earlier run as a new request over the current records.
    public func askAgain(_ question: String) {
        pendingAIQuestion = question
        sheet = nil
        open(.analytics(.askAI))
    }

    /// Opens Ask AI in Analytics with the scope of a card.
    public func askAbout(start: FinancialDate?) {
        pendingAIScope = .init(start: start)
        open(.analytics(.askAI))
    }
    public private(set) var now = Date()

    public func setClock(_ date: Date) {
        let followed = Calendar.current.isDate(overviewMonth, equalTo: now, toGranularity: .month)
        now = date
        if followed { overviewMonth = date }
    }
    /// The month that Overview shows. A relaunch returns to the current month.
    public var overviewMonth: Date
    /// The query, filters, search presentation, and selection of Transactions.
    public var transactions: TransactionsPresentation
    public private(set) var amountsHidden: Bool
    private var originalSpace: ShellSpace
    /// Generic chrome and scope labels always read the current privacy projection.
    public var space: ShellSpace { originalSpace.projected(hidden: amountsHidden) }
    /// Review facts capture original presentation and retain their existing hidden-mode guard.
    public var capturedSpace: ShellSpace { originalSpace }
    private(set) var sheetFocusReturn: ShellSheetFocusReturn?
    private var pendingSheetFocusReturn: ShellSheetFocusReturn?

    /// Requests the presenting control only after the native sheet finishes dismissing, and only while the page
    /// that presented the sheet is still on top of the selected destination.
    func sheetDidDismiss() {
        guard sheet == nil, let target = pendingSheetFocusReturn else { return }
        pendingSheetFocusReturn = nil
        guard selection == target.destination, path(for: target.destination).last == target.route else { return }
        sheetFocusReturn = target
    }

    /// Delivers one completed presentation to its exact currently selected origin.
    func claimSheetFocusReturn(
        _ request: ShellSheetFocusReturn, destination: RootDestination, route: ShellRoute?, origin: String
    ) -> Bool {
        guard sheetFocusReturn == request, request.destination == destination, request.route == route,
            request.origin == origin, selection == destination, path(for: destination).last == route, sheet == nil
        else { return false }
        sheetFocusReturn = nil
        return true
    }

    /// Starts on Overview with no stack, no sheet, and amounts shown.
    public init(space: ShellSpace) {
        self.selection = .overview
        self.paths = [:]
        self.sheet = nil
        self.amountsHidden = false
        self.originalSpace = space
        self.overviewMonth = Date()
        self.transactions = TransactionsPresentation()
    }

    /// Refreshes localized presentation while preserving accepted identity, navigation and privacy.
    public func refreshSpace(locale: Locale) {
        originalSpace = originalSpace.localized(locale: locale)
    }

    /// The stack of one destination.
    public func path(for destination: RootDestination) -> [ShellRoute] {
        paths[destination] ?? []
    }

    /// Replaces the stack of one destination. It keeps only the routes that belong to the destination.
    public func setPath(_ path: [ShellRoute], for destination: RootDestination) {
        let previous = self.path(for: destination)
        let filtered = path.filter { $0.destination == destination }
        paths[destination] = filtered
        if previous != filtered, sheetFocusReturn?.destination == destination { sheetFocusReturn = nil }
    }

    /// Selects the destination of the route and pushes the route there, unless it is already on top.
    public func open(_ route: ShellRoute) {
        let destination = route.destination
        selection = destination
        let stack = path(for: destination)
        if stack.last != route {
            setPath(stack + [route], for: destination)
        }
    }

    /// Shows Transactions at its root with the records of one day.
    public func showRecords(on day: FinancialDate) {
        transactions.query.day = day
        selection = .transactions
        setPath([], for: .transactions)
    }

    /// Presents a sheet from the control with the accessibility identifier `origin`. The control receives
    /// accessibility focus after the sheet closes, if its page is still on top.
    public func present(_ sheet: ShellSheet, from origin: String) {
        pendingSheetFocusReturn = ShellSheetFocusReturn(
            destination: selection, sheet: sheet, route: path(for: selection).last, origin: origin)
        self.sheet = sheet
    }

    /// Presents Add with a record dated `day`.
    public func presentAdd(on day: FinancialDate, from origin: String) {
        present(.add, from: origin)
        addDate = day
    }

    /// Runs before Hide changes the flag, so the system surfaces are hidden before the screen changes (DESIGN.md
    /// section 12). Show runs no hook: the surfaces follow the screen.
    @ObservationIgnored public var willHideAmounts: (@MainActor () -> Void)?

    /// The one writer of the Hide amounts flag.
    public func setAmountsHidden(_ hidden: Bool) {
        if hidden, !amountsHidden { willHideAmounts?() }
        amountsHidden = hidden
    }

    /// Flips the Hide amounts flag.
    public func toggleAmounts() {
        setAmountsHidden(!amountsHidden)
    }
}
