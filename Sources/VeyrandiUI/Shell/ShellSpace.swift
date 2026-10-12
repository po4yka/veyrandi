public import Foundation

/// The space that the shell shows. It is a presentation value until spaces persist.
public struct ShellSpace: Hashable, Sendable {
    public let name: String

    public init(name: String) {
        self.name = name
    }

    /// The first character of the name without a change of case, or an empty string for an empty name.
    public var monogram: String { String(name.prefix(1)) }

    /// The one in-memory space. Its name comes from the package catalog for the locale.
    public static func personal(locale: Locale) -> ShellSpace {
        ShellSpace(name: Localizer(locale: locale)("Personal"))
    }
}
