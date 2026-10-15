#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct NativeOverviewTripCostKey: Hashable, Sendable {
        let trip: NativeOverviewTrip
        let basis: CalculationReadBasis
        let cutoff: FinancialDate
        let rates: [ExchangeRateBasis]
        let attempt: UInt
    }

    private struct NativeOverviewTripCostInput: Sendable {
        let key: NativeOverviewTripCostKey
        let read: FinancialEngineRead
    }

    /// A card and its detail share this bounded read-only background projection.
    struct NativeOverviewTripCostView<Content: View>: View {
        let trip: NativeOverviewTrip?
        let attempt: UInt
        let content: (NativeOverviewTripProjection?, Bool) -> Content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewContentSession) private var overview
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var acceptedKey: NativeOverviewTripCostKey?
        @State private var result: NativeOverviewTripProjection?

        init(
            trip: NativeOverviewTrip?, attempt: UInt = 0,
            @ViewBuilder content: @escaping (NativeOverviewTripProjection?, Bool) -> Content
        ) {
            self.trip = trip; self.attempt = attempt; self.content = content
        }

        private var input: NativeOverviewTripCostInput? {
            guard !hidden, let trip, let read = ledger.financialRead, let overview,
                (try? overview.scope.require(read)) != nil,
                let today = NativeFinancialDay.from(referenceDate ?? .now)
            else { return nil }
            return .init(
                key: .init(
                    trip: trip, basis: read.basis, cutoff: today,
                    rates: currency?.value?.activeRates ?? [], attempt: attempt), read: read)
        }

        var body: some View {
            let request = input
            let matching = acceptedKey == request?.key
            content(matching ? result : nil, request != nil && !matching)
                .task(id: request?.key) {
                    guard !Task.isCancelled else { return }
                    guard let request else { acceptedKey = nil; result = nil; return }
                    await calculate(request)
                }
        }

        private func calculate(_ request: NativeOverviewTripCostInput) async {
            let calculation = Task.detached(priority: .userInitiated) {
                try Task.checkCancellation()
                return try NativeOverviewTripProjection.calculate(
                    trip: request.key.trip, read: request.read, today: request.key.cutoff, rates: request.key.rates)
            }
            let projection = try? await withTaskCancellationHandler {
                try await calculation.value
            } onCancel: {
                calculation.cancel()
            }
            guard !Task.isCancelled, input?.key == request.key else { return }
            result = projection; acceptedKey = request.key
        }
    }
#endif
