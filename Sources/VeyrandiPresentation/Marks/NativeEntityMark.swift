public import SwiftUI
public import VeyrandiApplication
import VeyrandiCore

public struct NativeEntityMark: View {
    public enum Form: Sendable {
        case row
        case lead
        case ring
        case disc
    }

    let identity: NativeEntityIdentity
    let form: Form
    let discSize: CGFloat
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    public init(identity: NativeEntityIdentity, form: Form = .row, discSize: CGFloat = 30) {
        self.identity = identity
        self.form = form
        self.discSize = discSize
    }

    public var body: some View {
        let style = NativeEntityStyle(hidden ? .uncategorized : identity, hideCategory: hidden)
        ZStack {
            surface(style)
            glyph(style)
                .foregroundStyle(form == .disc ? style.onDisc : .primary)
                .opacity(isGlass ? 0.88 : 1)
        }
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func glyph(_ style: NativeEntityStyle) -> some View {
        if let service = style.service {
            NativeServiceGlyph(service: service, size: glyphSize, isGlass: isGlass)
        } else {
            Image(style.glyph, bundle: .presentation)
                .font(.system(size: glyphSize / Self.glyphBox))
                .imageScale(.small)
                .symbolRenderingMode(isGlass ? .hierarchical : .monochrome)
        }
    }

    @ViewBuilder private func surface(_ style: NativeEntityStyle) -> some View {
        switch form {
        case .row, .lead: EmptyView()
        case .ring: Circle().strokeBorder(style.disc, lineWidth: 1.5)
        case .disc: Circle().fill(style.disc)
        }
    }

    private static let glyphBox: CGFloat = 0.864

    private var isGlass: Bool { form != .disc && contrast == .standard }

    private var size: CGSize {
        switch form {
        case .row: CGSize(width: 24 * min(scale, 1.4), height: 40)
        case .lead: CGSize(width: 32 * min(scale, 1.4), height: 40)
        case .ring: CGSize(width: 40, height: 40)
        case .disc: CGSize(width: discSize, height: discSize)
        }
    }

    private var glyphSize: CGFloat {
        switch form {
        case .row: 20 * min(scale, 1.4)
        case .lead: 28 * min(scale, 1.4)
        case .ring: 20
        case .disc: discSize * 16 / 30
        }
    }
}

public struct NativeEntityStyle {
    public let glyph: String
    public let service: NativeServiceBrand?
    public let tile: AnyShapeStyle
    public let disc: Color
    public let onDisc = Color("OverviewOnIdentity", bundle: .presentation)

    public init(_ identity: NativeEntityIdentity, hideCategory: Bool = false) {
        switch identity {
        case .category(_, let icon, let color):
            self.init(colored: icon.rawValue, Lumen.category(color))
        case .income: self.init(colored: "wallet", Color("OverviewPositive", bundle: .presentation))
        case .uncategorized: self.init(neutral: hideCategory ? "tag" : "circle-question-mark")
        case .transfer: self.init(neutral: "arrow-left-right")
        case .subscription(let color?, let service):
            self.init(colored: "refresh-cw", Lumen.category(color), service: service)
        case .subscription(nil, let service): self.init(neutral: "refresh-cw", service: service)
        }
    }

    private init(colored glyph: String, _ color: Color, service: NativeServiceBrand? = nil) {
        self.glyph = glyph
        self.service = service
        tile = AnyShapeStyle(NativeTileMix(color))
        disc = color
    }

    private init(neutral glyph: String, service: NativeServiceBrand? = nil) {
        self.glyph = glyph
        self.service = service
        tile = AnyShapeStyle(.fill.tertiary)
        disc = Color("OverviewCategoryUncat", bundle: .presentation)
    }
}

public struct NativeTileMix: ShapeStyle {
    public let color: Color
    public init(_ color: Color) { self.color = color }

    public func resolve(in environment: EnvironmentValues) -> Color {
        color.opacity(environment.colorScheme == .dark ? 0.22 : 0.14)
    }
}
