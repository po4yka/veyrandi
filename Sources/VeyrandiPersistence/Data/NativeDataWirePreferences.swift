import VeyrandiApplication

struct NativeDataWirePreferences: Codable {
    let entry: EntryWireDefaults
    let currency: NativeCurrencyWirePreferences
    let notifications: NotificationWirePreferences
    let appearance: AppearanceWirePreferences
    let interface: InterfaceWirePreferences
    let deviceAuthenticationEnabled: Bool
    init(_ value: NativeDataPersonalPreferences) {
        entry = .init(value.entry)
        currency = .init(value.currency)
        notifications = .init(value.notifications)
        appearance = .init(value.presentation.appearance)
        interface = .init(value.presentation.interface)
        deviceAuthenticationEnabled = value.presentation.deviceAuthenticationEnabled
    }
    func value() throws -> NativeDataPersonalPreferences {
        try .init(
            entry: entry.value(), currency: currency.value(), notifications: notifications.value(),
            presentation: .init(
                appearance: appearance.value(), interface: interface.value(),
                deviceAuthenticationEnabled: deviceAuthenticationEnabled))
    }
}
