#if os(iOS)
    import VeyrandiApplication

    enum NativeSubscriptionStart: Hashable {
        case service(NativeSubscriptionService, name: String)
        case brand(NativeServiceBrand)
        case custom(String)
    }
#endif
