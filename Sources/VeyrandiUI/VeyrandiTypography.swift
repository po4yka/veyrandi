import CoreText
import SwiftUI

/// Product fonts that scale with native text styles.
///
/// Content styles use the system font. Display styles use the bundled Geist faces for
/// hero figures and summary sentences (DESIGN.md §2).
@MainActor
public enum VeyrandiTypography {
    public enum Style: Sendable {
        case title, headline, body, callout, caption
        case hero, summary, summaryChip

        fileprivate var display: (name: String, size: CGFloat)? {
            switch self {
            case .hero: ("Geist-Bold", 34)
            case .summary: ("Geist-SemiBold", 22)
            case .summaryChip: ("Geist-Medium", 17)
            case .title, .headline, .body, .callout, .caption: nil
            }
        }

        fileprivate var textStyle: Font.TextStyle {
            switch self {
            case .hero: .largeTitle
            case .title, .summary: .title2
            case .headline: .headline
            case .body, .summaryChip: .body
            case .callout: .callout
            case .caption: .caption
            }
        }

        fileprivate var systemWeight: Font.Weight {
            switch self {
            case .title, .hero: .bold
            case .headline, .summary: .semibold
            case .callout, .summaryChip: .medium
            case .body, .caption: .regular
            }
        }
    }

    static let faceNames = ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "Geist-Bold"]

    private static let availableFaces: Set<String> = register(names: faceNames, in: resourceBundle())

    private final class BundleToken {}

    /// The SwiftPM resource bundle of this module, or nil when it is not packaged.
    ///
    /// `Bundle.module` stops the process when the bundle is missing, so the lookup checks the places that
    /// SwiftPM and Xcode use: the app resources, the app bundle and the bundle that holds this code.
    static func resourceBundle(named name: String = "Veyrandi_VeyrandiUI") -> Bundle? {
        let own = Bundle(for: BundleToken.self)
        let roots = [
            Bundle.main.resourceURL, Bundle.main.bundleURL, own.resourceURL,
            own.bundleURL.deletingLastPathComponent(),
        ]
        for root in roots.compactMap({ $0 }) {
            if let bundle = Bundle(url: root.appendingPathComponent("\(name).bundle")) { return bundle }
        }
        return nil
    }

    /// The bundle that holds the string catalog: the module resources, or the main bundle when they are absent.
    /// Views use it instead of `Bundle.module`, which stops the process when the bundle is missing.
    static let localizationBundle: Bundle = localizationBundle(resourceBundle())

    static func localizationBundle(_ resources: Bundle?) -> Bundle { resources ?? .main }

    /// Registers every face and returns the names that are available. A face that is already registered
    /// counts as available, and a missing or failing face does not stop the others.
    static func register(names: [String], in bundle: Bundle?) -> Set<String> {
        guard let bundle else { return [] }
        var available: Set<String> = []
        for name in names {
            guard let url = bundle.url(forResource: name, withExtension: "ttf") else { continue }
            var error: Unmanaged<CFError>?
            let registered = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
            let failure = error?.takeRetainedValue()
            let alreadyRegistered = failure.map { CFErrorGetCode($0) == CTFontManagerError.alreadyRegistered.rawValue }
            if registered || alreadyRegistered == true { available.insert(name) }
        }
        return available
    }

    /// The selected face (nil for the system font), native text style, and weight of a style.
    public struct Specification: Equatable, Sendable {
        public let face: String?
        public let textStyle: Font.TextStyle
        public let weight: Font.Weight

        public init(face: String?, textStyle: Font.TextStyle, weight: Font.Weight) {
            self.face = face
            self.textStyle = textStyle
            self.weight = weight
        }
    }

    public nonisolated static func specification(of style: Style) -> Specification {
        Specification(face: style.display?.name, textStyle: style.textStyle, weight: style.systemWeight)
    }

    public static func font(_ style: Style) -> Font {
        let system = Font.system(style.textStyle, weight: style.systemWeight)
        guard let display = style.display, availableFaces.contains(display.name) else {
            return system
        }
        return .custom(display.name, size: display.size, relativeTo: style.textStyle)
    }
}
