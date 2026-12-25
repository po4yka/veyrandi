#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionLetter: View {
        let id: EntityID<Subscription>?
        let letter: String
        let disc: CGFloat
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.amountsHidden) private var hidden

        private var service: NativeServiceBrand? {
            guard !hidden, let id,
                case .subscription(_, let service?) = NativeEntityIdentity.subscription(id, in: ledger?.book),
                service.mark != nil
            else { return nil }
            return service
        }

        var body: some View {
            if let service {
                NativeServiceGlyph(service: service, size: disc * 0.62, isGlass: false)
            } else {
                Text(verbatim: letter).lineLimit(1).fixedSize()
            }
        }
    }
#endif
