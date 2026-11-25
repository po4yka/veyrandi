public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct ShellSpace: Hashable, Sendable {
    public let name: String
    public let monogram: String
    private let accepted: NativeAcceptedSpaceLabel?
    private let locale: Locale

    private init(accepted: NativeAcceptedSpaceLabel?, locale: Locale, hidden: Bool) {
        self.accepted = accepted; self.locale = locale
        name = accepted?.name(hidden: hidden, locale: locale) ?? Localizer(locale: locale)("Personal")
        monogram = accepted?.monogram(hidden: hidden, locale: locale) ?? String(name.prefix(1))
    }

    public static func personal(locale: Locale) -> ShellSpace {
        ShellSpace(accepted: nil, locale: locale, hidden: false)
    }

    public static func accepted(
        registry: NativeLocalRegistryRead, source: FinancialEngineRead, locale: Locale
    ) throws -> ShellSpace {
        try ShellSpace(
            accepted: NativeAcceptedSpaceLabel(registry: registry, source: source), locale: locale, hidden: false)
    }

    var isPersonal: Bool { accepted?.isPersonal ?? true }

    func projected(hidden: Bool) -> ShellSpace {
        ShellSpace(accepted: accepted, locale: locale, hidden: hidden)
    }

    func localized(locale: Locale) -> ShellSpace {
        ShellSpace(accepted: accepted, locale: locale, hidden: false)
    }
}
