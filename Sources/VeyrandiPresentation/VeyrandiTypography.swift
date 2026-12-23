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
            case .heroLead: ("Allo-Bold", 48, -0.03)
            case .hero: ("Allo-Bold", 34, -0.02)
            case .heroLeadSymbol: ("Allo-Medium", 28, 0)
            case .heroSymbol: ("Allo-Medium", 20, 0)
            case .summary: ("Allo-SemiBold", 22, -0.012)
            case .summaryCard: ("Allo-SemiBold", 20, -0.012)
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

    nonisolated static let faceNames = ["Allo-Regular", "Allo-Medium", "Allo-SemiBold", "Allo-Bold"]

    nonisolated static let availableFaces: Set<String> = register(names: faceNames, in: resourceBundle())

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

    nonisolated static func register(names: [String], in bundle: Bundle?) -> Set<String> {
        guard let bundle else { return [] }
        var available: Set<String> = []
        for name in names {
            guard let url = bundle.url(forResource: name, withExtension: "otf") else { continue }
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

    public static func tracking(_ style: Style, scale: CGFloat, locale: Locale) -> CGFloat {
        guard let display = style.display, availableFaces.contains(display.name),
            let script = locale.language.script, [.latin, .cyrillic].contains(script)
        else { return 0 }
        return display.tracking * display.size * scale
    }

    public static func font(_ style: Style) -> Font {
        guard let display = style.display, availableFaces.contains(display.name) else {
            return allo(style.textStyle, weight: style.systemWeight)
        }
        return .custom(display.name, size: display.size, relativeTo: style.textStyle)
    }

    nonisolated static func face(for weight: Font.Weight) -> String {
        switch weight {
        case .ultraLight, .thin, .light, .regular: "Allo-Regular"
        case .medium: "Allo-Medium"
        case .semibold: "Allo-SemiBold"
        default: "Allo-Bold"
        }
    }

    private nonisolated static let baseSizes: [Font.TextStyle: CGFloat] = [
        .largeTitle: 34, .title: 28, .title2: 22, .title3: 20, .headline: 17, .body: 17,
        .callout: 16, .subheadline: 15, .footnote: 13, .caption: 12, .caption2: 11,
    ]

    nonisolated static func baseSize(of textStyle: Font.TextStyle) -> CGFloat { baseSizes[textStyle] ?? 17 }

    public nonisolated static func allo(_ textStyle: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        let name = face(for: weight)
        guard availableFaces.contains(name) else { return .system(textStyle, weight: weight) }
        return .custom(name, size: baseSize(of: textStyle), relativeTo: textStyle)
    }
}

extension Font {
    public nonisolated static func allo(_ textStyle: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        VeyrandiTypography.allo(textStyle, weight: weight)
    }
}

extension Bundle {
    public static let presentation: Bundle = VeyrandiTypography.presentationBundle(VeyrandiTypography.resourceBundle())
}
