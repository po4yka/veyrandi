public import CoreGraphics
public import Foundation
public import Observation
import VeyrandiApplication
public import VeyrandiCore

public enum ShellSheet: String, Identifiable, Hashable, Sendable {
    case add
    case settings

    public var id: String { rawValue }
}

public struct ShellAIReviewRequest: Hashable, Sendable {
    public let policy: UUID
    public let period: FinancialDate
    public let monthly: Bool
    public init(policy: UUID, period: FinancialDate, monthly: Bool) {
        self.policy = policy; self.period = period; self.monthly = monthly
    }
}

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
    public private(set) var addDate: FinancialDate?
    public internal(set) var reviewDraftID: UUID?
    var droppedReceipt: ShellDroppedReceipt?
    public var pendingAIReview: ShellAIReviewRequest?
    public var pendingAIScope: ShellAIScopeRequest?

    public func askAbout(_ scope: ShellAIScopeRequest) {
        pendingAIReview = nil
        if scope.repeatedQuestion != nil { sheet = nil }
        pendingAIScope = scope
        open(.analytics(.askAI))
    }
    public private(set) var now: Date

    public func setClock(_ date: Date) {
        if let selectedMonth,
            Calendar(identifier: .gregorian).isDate(selectedMonth, equalTo: now, toGranularity: .month)
        {
            self.selectedMonth = nil
        }
        now = date
    }
    public private(set) var selectedMonth: Date?

    public func month(reference: Date?) -> Date { selectedMonth ?? reference ?? now }

    public func selectMonth(_ date: Date) {
        selectedMonth = date
        transactions.clearDays()
    }

    public func followCurrentMonth() {
        selectedMonth = nil
        transactions.clearDays()
    }
    public var transactions: TransactionsPresentation
    public private(set) var amountsHidden: Bool
    public var lifeTimeUnit = false {
        didSet {
            guard lifeTimeUnit != oldValue else { return }
            withMutation(keyPath: \.lifeTimeUnit) {}
            lifeTimeUnitDidChange?(lifeTimeUnit)
        }
    }
    @ObservationIgnored public var lifeTimeUnitDidChange: (@MainActor (Bool) -> Void)?
    @ObservationIgnored public private(set) var unitRingOrigin: CGPoint?
    private(set) var unitRingStarted: Date?
    @ObservationIgnored public var unitRingFrame = CGRect.zero
    private var originalSpace: ShellSpace
    public var space: ShellSpace { originalSpace.projected(hidden: amountsHidden) }
    public var capturedSpace: ShellSpace { originalSpace }
    private(set) var sheetFocusReturn: ShellSheetFocusReturn?
    private var pendingSheetFocusReturn: ShellSheetFocusReturn?

    func startUnitRing(at origin: CGPoint, animated: Bool, now: Date) {
        unitRingOrigin = origin
        unitRingStarted = animated ? now : nil
    }

    func endUnitRing(started: Date? = nil) {
        guard started == nil || unitRingStarted == started else { return }
        unitRingStarted = nil
    }

    func dismiss(_ shown: ShellSheet) { if sheet == shown { sheet = nil } }

    func sheetDidDismiss() {
        guard sheet == nil, let target = pendingSheetFocusReturn else { return }
        pendingSheetFocusReturn = nil
        guard selection == target.destination, path(for: target.destination).last == target.route else { return }
        sheetFocusReturn = target
    }

    func claimSheetFocusReturn(
        _ request: ShellSheetFocusReturn, destination: RootDestination, route: ShellRoute?, origin: String
    ) -> Bool {
        guard sheetFocusReturn == request, request.destination == destination, request.route == route,
            request.origin == origin, selection == destination, path(for: destination).last == route, sheet == nil
        else { return false }
        sheetFocusReturn = nil
        return true
    }

    public init(space: ShellSpace, now: Date, selection: RootDestination? = nil, amountsHidden: Bool = false) {
        #if DEBUG && os(iOS)
            self.selection =
                selection ?? LumenLaunchArgument.string("overview-probe-root").flatMap(RootDestination.init(rawValue:))
                ?? .overview
        #else
            self.selection = selection ?? .overview
        #endif
        self.paths = [:]
        self.sheet = nil
        self.amountsHidden = amountsHidden
        self.originalSpace = space
        self.now = now
        self.transactions = TransactionsPresentation()
    }

    public func refreshSpace(locale: Locale) {
        originalSpace = originalSpace.localized(locale: locale)
    }

    public func path(for destination: RootDestination) -> [ShellRoute] {
        paths[destination] ?? []
    }

    public func setPath(_ path: [ShellRoute], for destination: RootDestination) {
        let previous = self.path(for: destination)
        let filtered = path.filter { $0.destination == destination }
        paths[destination] = filtered
        if previous != filtered, sheetFocusReturn?.destination == destination { sheetFocusReturn = nil }
    }

    public func open(_ route: ShellRoute) {
        let destination = route.destination
        selection = destination
        let stack = path(for: destination)
        if stack.last != route {
            setPath(stack + [route], for: destination)
        }
    }

    public func showRecords(on day: FinancialDate) {
        selectedMonth = NativeStoryMonth(containing: day).displayDate(in: .current)
        transactions.selectDay(day)
        selection = .transactions
        setPath([], for: .transactions)
    }

    public func present(_ sheet: ShellSheet, from origin: String) {
        pendingSheetFocusReturn = ShellSheetFocusReturn(
            destination: selection, sheet: sheet, route: path(for: selection).last, origin: origin)
        self.sheet = sheet
    }

    public func presentAdd(on day: FinancialDate, from origin: String) {
        present(.add, from: origin)
        addDate = day
    }

    @ObservationIgnored public var willHideAmounts: (@MainActor () -> Void)?

    public func setAmountsHidden(_ hidden: Bool) {
        if hidden, !amountsHidden { willHideAmounts?() }
        amountsHidden = hidden
    }

    public func toggleAmounts() {
        setAmountsHidden(!amountsHidden)
    }
}

enum ShellDroppedReceipt: Hashable, Sendable {
    case image(Data)
    case pdf(Data, name: String)
    case failed(NativeCaptureFailure)
}

extension ShellState {
    func receiveDrop(_ receipt: ShellDroppedReceipt) {
        guard sheet == nil else { return }
        droppedReceipt = receipt
        present(.add, from: "shell.drop")
    }

    func takeDroppedReceipt() -> ShellDroppedReceipt? {
        defer { droppedReceipt = nil }
        return droppedReceipt
    }
}
