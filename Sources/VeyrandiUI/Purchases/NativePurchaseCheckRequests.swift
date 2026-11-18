#if os(iOS)
    public import Foundation
    public import Observation
    public import SwiftUI
    public import VeyrandiApplication
    public import VeyrandiCore

    /// The item, price, and category of a check that a system surface asked for.
    public struct NativePurchaseCheckPrefill: Hashable, Sendable, Identifiable {
        public let id = UUID()
        public let name: String
        public let price: Money?
        public let category: EntityID<VeyrandiCore.Category>?
        public init(name: String, price: Money?, category: EntityID<VeyrandiCore.Category>? = nil) {
            self.name = name; self.price = price; self.category = category
        }
    }

    /// Keeps the one check that the "Check a purchase" intent asked for until the app shows it. The request lives
    /// in memory only; a newer one replaces it.
    @MainActor
    @Observable
    public final class NativePurchaseCheckRequests {
        public static let shared = NativePurchaseCheckRequests()
        public var pending: NativePurchaseCheckPrefill?
        /// The preview of a request from the open book. Nil until the shell shows a book with its purchases; the
        /// intent then answers with generic text.
        @ObservationIgnored public var preview: ((NativePurchaseCheckPrefill) -> NativePurchaseSnippet)?
        /// The shell that set `preview`. A shell that leaves clears only its own preview, so the shell of the next
        /// book keeps the one that it set.
        @ObservationIgnored var previewOwner: UUID?
        public func receive(_ request: NativePurchaseCheckPrefill) { pending = request }
    }

    /// Sits inside the shell, below its environment, so the sheet has the ledger, the Hide amounts flag, and the
    /// currency settings of the open book.
    private struct NativePurchaseCheckRequestSheet: ViewModifier {
        @Bindable private var requests = NativePurchaseCheckRequests.shared
        @Environment(\.nativePurchases) private var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.applicationLockSession) private var lock
        @State private var owner = UUID()

        func body(content: Content) -> some View {
            content.sheet(item: purchases == nil ? .constant(nil) : $requests.pending) { request in
                if let purchases { NativePurchaseCheckForm(session: purchases, prefill: request) }
            }
            .onAppear(perform: register)
            .onChange(of: hidden) { register() }
            .onChange(of: referenceDate) { register() }
            .onChange(of: purchases.map(ObjectIdentifier.init)) { register() }
            .onChange(of: currency.map(ObjectIdentifier.init)) { register() }
            .onDisappear {
                guard requests.previewOwner == owner else { return }
                requests.preview = nil
                requests.previewOwner = nil
            }
        }

        private func register() {
            requests.preview = preview
            requests.previewOwner = owner
        }

        /// The check of a request with the values of now; the closure keeps the sessions, not their values.
        private var preview: ((NativePurchaseCheckPrefill) -> NativePurchaseSnippet)? {
            guard let purchases else { return nil }
            let (ledger, currency, hidden, referenceDate, lock) = (ledger, currency, hidden, referenceDate, lock)
            return { request in
                // The app lock covers the screen, so the answer names no amount either.
                guard lock?.isLocked != true, let price = request.price, let read = ledger.financialRead,
                    let today = NativeFinancialDay.current(referenceDate)
                else { return .generic }
                let input = NativePurchaseCheckInput(
                    price: price, category: request.category,
                    payees: NativePurchaseEnvelopes.payees(named: request.name, in: read.ledger),
                    reportingCurrency: currency?.value?.reportingCurrency)
                let check = try? NativePurchaseChecks.evaluate(
                    input, read: read, rates: currency?.value?.activeRates, book: purchases.book, today: today,
                    commitments: Date())
                return .init(check, amountsHidden: hidden)
            }
        }
    }

    extension View {
        /// Shows the check that a system surface asked for, over the current screen, once purchases have loaded.
        func nativePurchaseCheckRequests() -> some View { modifier(NativePurchaseCheckRequestSheet()) }
    }
#endif
