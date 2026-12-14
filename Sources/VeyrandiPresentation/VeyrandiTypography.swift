public import CoreText
public import SwiftUI

@MainActor
public enum VeyrandiTypography {
    public enum Style: Sendable {
        case title, headline, body, callout, caption
        case hero, summary
        case cardCaption, stateWordLead, stateWord
        case heroLead, heroLeadSymbol, heroSymbol, summaryCard

        fileprivate var display: (name: String, size: CGFloat, tracking: CGFloat)? {
            switch self {
            case .heroLead: ("Geist-Bold", 48, -0.03)
            case .hero: ("Geist-Bold", 34, -0.02)
            case .heroLeadSymbol: ("Geist-Medium", 28, 0)
            case .heroSymbol: ("Geist-Medium", 20, 0)
            case .summary: ("Geist-SemiBold", 22, -0.012)
            case .summaryCard: ("Geist-SemiBold", 20, -0.012)
            case .title, .headline, .body, .callout, .caption, .cardCaption, .stateWordLead, .stateWord: nil
            }
        }

        fileprivate var textStyle: Font.TextStyle {
            switch self {
            case .heroLead, .hero, .heroLeadSymbol, .heroSymbol: .largeTitle
            case .stateWordLead: .title
            case .title, .summary, .stateWord: .title2
            case .summaryCard: .title3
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
            case .callout, .heroLeadSymbol, .heroSymbol: .medium
            case .body, .caption, .cardCaption: .regular
            }
        }
    }

    static let faceNames = ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "Geist-Bold"]

    static let availableFaces: Set<String> = register(names: faceNames, in: resourceBundle())

    private final class BundleToken {}

    nonisolated static func resourceBundle() -> Bundle? {
        #if VEYRANDI_WIDGET
            Bundle(for: BundleToken.self)
        #else
            resourceBundle(named: "Veyrandi_VeyrandiPresentation", near: BundleToken.self)
        #endif
    }

    public nonisolated static func resourceBundle(named name: String, near anchor: AnyClass) -> Bundle? {
        let own = Bundle(for: anchor)
        let roots = [
            Bundle.main.resourceURL, Bundle.main.bundleURL, own.resourceURL,
            own.bundleURL.deletingLastPathComponent(),
        ]
        for root in roots.compactMap({ $0 }) {
            if let bundle = Bundle(url: root.appendingPathComponent("\(name).bundle")) { return bundle }
        }
        return nil
    }

    nonisolated static func presentationBundle(_ resources: Bundle?) -> Bundle { resources ?? .main }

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

extension Bundle {
    public static let presentation: Bundle = VeyrandiTypography.presentationBundle(VeyrandiTypography.resourceBundle())
}
