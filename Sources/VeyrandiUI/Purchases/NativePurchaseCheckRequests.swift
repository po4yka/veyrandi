#if os(iOS)
    public import Foundation
    public import Observation
    public import SwiftUI
    public import VeyrandiCore

    /// The item and price of a check that a system surface asked for.
    public struct NativePurchaseCheckPrefill: Hashable, Sendable, Identifiable {
        public let id = UUID()
        public let name: String
        public let price: Money?
        public init(name: String, price: Money?) { self.name = name; self.price = price }
    }

    /// Keeps the one check that the "Check a purchase" intent asked for until the app shows it. The request lives
    /// in memory only; a newer one replaces it.
    @MainActor
    @Observable
    public final class NativePurchaseCheckRequests {
        public static let shared = NativePurchaseCheckRequests()
        public var pending: NativePurchaseCheckPrefill?
        public func receive(_ request: NativePurchaseCheckPrefill) { pending = request }
    }

    private struct NativePurchaseCheckRequestSheet: ViewModifier {
        let purchases: NativePurchaseSession?
        @Bindable private var requests = NativePurchaseCheckRequests.shared

        func body(content: Content) -> some View {
            content.sheet(item: purchases == nil ? .constant(nil) : $requests.pending) { request in
                if let purchases { NativePurchaseCheckForm(session: purchases, prefill: request) }
            }
        }
    }

    public extension View {
        /// Shows the check that a system surface asked for, over the current screen, once purchases have loaded.
        func nativePurchaseCheckRequests(_ purchases: NativePurchaseSession?) -> some View {
            modifier(NativePurchaseCheckRequestSheet(purchases: purchases))
        }
    }
#endif
