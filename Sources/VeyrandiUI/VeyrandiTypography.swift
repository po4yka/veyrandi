public import CoreText
public import SwiftUI

/// Product fonts that scale with native text styles.
///
/// Content styles use the system font. Display styles use the bundled Geist faces for
/// hero figures and summary sentences (DESIGN.md §2): a hero is 48 pt on a lead sheet and
/// 34 pt on a card, with its currency at about 0.58 of the digits; a sentence is Title 2 on a
/// lead sheet and Title 3 on a card, with its chip at about 0.86 of the sentence. Each display style also has a
/// tracking in em that scales with its size.
@MainActor
public enum VeyrandiTypography {
    public enum Style: Sendable {
        case title, headline, body, callout, caption
        case hero, summary, summaryChip
        case cardCaption, stateWordLead, stateWord
        case heroLead, heroLeadSymbol, heroSymbol, summaryCard, summaryCardChip

        fileprivate var display: (name: String, size: CGFloat, tracking: CGFloat)? {
            switch self {
            case .heroLead: ("Geist-Bold", 48, -0.03)
            case .hero: ("Geist-Bold", 34, -0.02)
            case .heroLeadSymbol: ("Geist-Medium", 28, 0)
            case .heroSymbol: ("Geist-Medium", 20, 0)
            case .summary: ("Geist-SemiBold", 22, -0.012)
            case .summaryCard: ("Geist-SemiBold", 20, -0.012)
            case .summaryChip: ("Geist-Medium", 19, 0)
            case .summaryCardChip: ("Geist-Medium", 17, 0)
            case .title, .headline, .body, .callout, .caption, .cardCaption, .stateWordLead, .stateWord: nil
            }
        }

        fileprivate var textStyle: Font.TextStyle {
            switch self {
            case .heroLead, .hero, .heroLeadSymbol, .heroSymbol: .largeTitle
            case .stateWordLead: .title
            case .title, .summary, .summaryChip, .stateWord: .title2
            case .summaryCard, .summaryCardChip: .title3
            case .headline: .headline
            case .body: .body
            case .callout: .callout
            case .cardCaption: .subheadline
            case .caption: .caption
            }
        }

        fileprivate var systemWeight: Font.Weight {
            switch self {
            case .title, .heroLead, .hero: .bold
            case .headline, .summary, .summaryCard, .stateWordLead, .stateWord: .semibold
            case .callout, .summaryChip, .summaryCardChip, .heroLeadSymbol, .heroSymbol: .medium
            case .body, .caption, .cardCaption: .regular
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
    public static let localizationBundle: Bundle = localizationBundle(resourceBundle())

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

    /// The selected face and size (nil for the system font), tracking in em, native text style, and weight of a style.
    public struct Specification: Equatable, Sendable {
        public let face: String?
        public let size: CGFloat?
        public let tracking: CGFloat
        public let textStyle: Font.TextStyle
        public let weight: Font.Weight

        public init(
            face: String?, size: CGFloat? = nil, tracking: CGFloat = 0, textStyle: Font.TextStyle, weight: Font.Weight
        ) {
            self.face = face
            self.size = size
            self.tracking = tracking
            self.textStyle = textStyle
            self.weight = weight
        }
    }

    public nonisolated static func specification(of style: Style) -> Specification {
        Specification(
            face: style.display?.name, size: style.display?.size, tracking: style.display?.tracking ?? 0,
            textStyle: style.textStyle, weight: style.systemWeight
        )
    }

    /// The tracking of a style in points: its em value times its size times `scale`, the Dynamic Type factor of its
    /// text style (for example `@ScaledMetric(relativeTo: .largeTitle) var scale: CGFloat = 1`), so it grows with
    /// the font. It is 0 when Geist is missing, because the system font keeps its own tracking.
    public static func tracking(_ style: Style, scale: CGFloat) -> CGFloat {
        guard let display = style.display, availableFaces.contains(display.name) else { return 0 }
        return display.tracking * display.size * scale
    }

    public static func font(_ style: Style) -> Font {
        let system = Font.system(style.textStyle, weight: style.systemWeight)
        guard let display = style.display, availableFaces.contains(display.name) else {
            return system
        }
        return .custom(display.name, size: display.size, relativeTo: style.textStyle)
    }
}
