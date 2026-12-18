public import SwiftUI
public import VeyrandiApplication
import VeyrandiCore

public struct NativeEntityMark: View {
    public enum Form: Sendable {
        case tile
        case lead
        case ring
        case disc
    }

    let identity: NativeEntityIdentity
    let form: Form
    let discSize: CGFloat
    @Environment(\.amountsHidden) private var hidden

    public init(identity: NativeEntityIdentity, form: Form = .tile, discSize: CGFloat = 30) {
        self.identity = identity
        self.form = form
        self.discSize = discSize
    }

    public var body: some View {
        let style = NativeEntityStyle(hidden ? .uncategorized : identity, hideCategory: hidden)
        ZStack {
            surface(style)
            Image(style.glyph, bundle: .presentation)
                .resizable().scaledToFit()
                .frame(width: glyphSize, height: glyphSize)
                .foregroundStyle(form == .disc ? style.onDisc : style.color)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func surface(_ style: NativeEntityStyle) -> some View {
        switch form {
        case .tile, .lead:
            RoundedRectangle(cornerRadius: size * 0.32, style: .continuous).fill(style.tile)
        case .ring:
            Circle().strokeBorder(style.disc, lineWidth: 1.5)
        case .disc:
            Circle().fill(style.disc)
        }
    }

    private var size: CGFloat {
        switch form {
        case .tile, .ring: 40
        case .lead: 56
        case .disc: discSize
        }
    }

    private var glyphSize: CGFloat {
        switch form {
        case .tile, .ring: 22
        case .lead: 28
        case .disc: discSize * 16 / 30
        }
    }
}

public struct NativeEntityStyle {
    public let glyph: String
    public let color: Color
    public let tile: AnyShapeStyle
    public let disc: Color
    public let onDisc = Color("OverviewOnIdentity", bundle: .presentation)

    public init(_ identity: NativeEntityIdentity, hideCategory: Bool = false) {
        switch identity {
        case .category(_, let icon, let color):
            self.init(colored: icon.rawValue, Lumen.category(color))
        case .income: self.init(colored: "wallet", Color("OverviewPositive", bundle: .presentation))
        case .uncategorized: self.init(neutral: hideCategory ? "tag" : "circle-dashed")
        case .transfer: self.init(neutral: "wallet")
        case .subscription(let color?): self.init(colored: "calendar-sync", Lumen.category(color))
        case .subscription(nil): self.init(neutral: "calendar-sync")
        }
    }

    private init(colored glyph: String, _ color: Color) {
        self.glyph = glyph
        self.color = color
        tile = AnyShapeStyle(NativeTileMix(color))
        disc = color
    }

    private init(neutral glyph: String) {
        self.glyph = glyph
        color = .primary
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
