import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

struct NativeOpeningPreference: Equatable {
    var appearance = NativeAppearancePreferences()
    var interface: NativeInterfacePreferences?
    var hasAccounts = false
    var cashFlowLeads = true

    static func stored(namespace: UUID?, in defaults: UserDefaults = .standard) -> Self {
        let values = defaults.dictionary(forKey: key(namespace: namespace)) ?? [:]
        func value<T: RawRepresentable>(_ field: Field) -> T? where T.RawValue == String {
            (values[field.rawValue] as? String).flatMap(T.init(rawValue:))
        }
        let interface: NativeInterfacePreferences?
        do {
            interface = try NativeInterfacePreferences(
                language: value(.language), regionCode: values[Field.region.rawValue] as? String,
                weekStart: value(.weekStart) ?? .system)
        } catch {
            interface = nil
        }
        return .init(
            appearance: .init(mode: value(.mode) ?? .system, palette: value(.palette) ?? .slate),
            interface: interface, hasAccounts: values[Field.hasAccounts.rawValue] as? Bool ?? false,
            cashFlowLeads: values[Field.cashFlowLeads.rawValue] as? Bool ?? true)
    }

    func persist(namespace: UUID?, in defaults: UserDefaults = .standard) {
        var values: [Field: Any] = [
            .mode: appearance.mode.rawValue, .palette: appearance.palette.rawValue, .hasAccounts: hasAccounts,
            .cashFlowLeads: cashFlowLeads,
        ]
        values[.language] = interface?.language?.rawValue
        values[.region] = interface?.regionCode
        values[.weekStart] = interface?.weekStart.rawValue
        defaults.set(
            Dictionary(uniqueKeysWithValues: values.map { ($0.key.rawValue, $0.value) }),
            forKey: Self.key(namespace: namespace))
    }

    private enum Field: String {
        case mode, palette, language, region, weekStart, hasAccounts, cashFlowLeads
    }

    static func key(namespace: UUID?) -> String {
        "dev.po4yka.veyrandi.opening" + (namespace.map { ".\($0.uuidString)" } ?? "")
    }
}

extension View {
    func nativeOpening(
        _ opening: NativeOpeningPreference, next: NativeOpeningPreference?, appearance: NativeAppearanceSession?,
        interface: NativeInterfaceSession?, namespace: UUID?
    ) -> some View {
        nativeAppearance(appearance, opening: opening.appearance)
            .nativeInterface(interface, opening: opening.interface)
            .environment(\.nativeOverviewOpensWithCashFlow, opening.cashFlowLeads)
            .onChange(of: next) { _, value in value?.persist(namespace: namespace) }
    }
}
