#if os(iOS)
    public import Foundation
    public import Observation
    public import SwiftUI
    public import VeyrandiApplication
    public import VeyrandiCore

    public struct NativePurchaseCheckPrefill: Hashable, Sendable, Identifiable {
        public let id = UUID()
        public let name: String
        public let price: Money?
        public let category: EntityID<VeyrandiCore.Category>?
        public init(name: String, price: Money?, category: EntityID<VeyrandiCore.Category>? = nil) {
            self.name = name; self.price = price; self.category = category
        }
    }

    @MainActor
    @Observable
    public final class NativePurchaseCheckRequests {
        public static let shared = NativePurchaseCheckRequests()
        public var pending: NativePurchaseCheckPrefill?
        @ObservationIgnored public var preview: ((NativePurchaseCheckPrefill) -> NativePurchaseSnippet)?
        @ObservationIgnored var previewOwner: UUID?
        public func receive(_ request: NativePurchaseCheckPrefill) { pending = request }
    }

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

        private var preview: ((NativePurchaseCheckPrefill) -> NativePurchaseSnippet)? {
            guard let purchases else { return nil }
            let (ledger, currency, hidden, referenceDate, lock) = (ledger, currency, hidden, referenceDate, lock)
            return { request in
                guard lock?.preference.isEnabled != true, let price = request.price, let read = ledger.financialRead,
                    let today = NativeFinancialDay.current(referenceDate)
                else { return .generic }
                let input = NativePurchaseCheckInput(
                    price: price, category: request.category,
                    payees: NativePurchaseEnvelopes.payees(named: request.name, in: read.ledger),
                    reportingCurrency: currency?.value?.reportingCurrency)
                do {
                    let check = try NativePurchaseChecks.evaluate(
                        input, read: read, rates: currency?.value?.activeRates, book: purchases.book, today: today,
                        commitments: Date())
                    return .init(check, amountsHidden: hidden)
                } catch {
                    NativeFailureLog.record("purchase check preview", error)
                    return .init(nil, amountsHidden: hidden)
                }
            }
        }
    }

    extension View {
        func nativePurchaseCheckRequests() -> some View { modifier(NativePurchaseCheckRequestSheet()) }
    }
#endif
