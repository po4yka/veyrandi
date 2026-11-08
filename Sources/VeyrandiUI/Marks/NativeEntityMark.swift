#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The leading mark of a row and the disc of a calendar tile (DESIGN.md sections 5 and 9). The mark is decoration:
    /// the row names the category. In hidden mode a mark has no color and shows no category.
    struct NativeEntityMark: View {
        enum Form {
            /// A recorded row: the identity color on the tile color, 40 pt.
            case tile
            /// The lead of a record page: the tile at 56 pt.
            case lead
            /// A planned occurrence: a solid ring with no fill, 40 pt.
            case ring
            /// A day of the calendar: the on-identity color on a disc of the identity color, 30 pt.
            case disc
        }

        let identity: NativeEntityIdentity
        var form = Form.tile
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            let style = NativeEntityStyle(hidden ? .uncategorized : identity, hideCategory: hidden)
            ZStack {
                surface(style)
                Image(style.glyph, bundle: .module)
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
            case .disc: 30
            }
        }

        private var glyphSize: CGFloat {
            switch form {
            case .tile, .ring: 22
            case .lead: 28
            case .disc: 16
            }
        }
    }

    /// The colors and glyph of one identity. One mapping serves every row and tile.
    struct NativeEntityStyle {
        let glyph: String
        let color: Color
        let tile: AnyShapeStyle
        let disc: Color
        let onDisc = Color("OverviewOnIdentity", bundle: .module)

        init(_ identity: NativeEntityIdentity, hideCategory: Bool = false) {
            switch identity {
            case .category(_, let icon, let color):
                self.init(colored: icon.rawValue, OverviewColors.category(color))
            case .income: self.init(colored: "wallet", Color("OverviewPositive", bundle: .module))
            case .uncategorized: self.init(neutral: hideCategory ? "tag" : "circle-dashed")
            case .transfer: self.init(neutral: "wallet")
            case .subscription(let color?): self.init(colored: "calendar-sync", OverviewColors.category(color))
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
            disc = Color("OverviewCategoryUncat", bundle: .module)
        }
    }

    /// The tile step of an identity color: the color over the actual surface at the tile mix, 14% in light and 22% in
    /// dark appearance (`tileMix` in `docs/design/color-tokens.json`).
    struct NativeTileMix: ShapeStyle {
        let color: Color
        init(_ color: Color) { self.color = color }

        func resolve(in environment: EnvironmentValues) -> Color {
            color.opacity(environment.colorScheme == .dark ? 0.22 : 0.14)
        }
    }

    /// The sticker tile of a trip cover: the mid cover color, a white keyline, and the tilt of DESIGN.md section 9.
    struct NativeCoverSticker: View {
        let mid: Color
        private let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        var body: some View {
            Image("plane", bundle: SummaryChip.glyphBundle)
                .resizable().scaledToFit().frame(width: 20, height: 20)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(mid, in: shape)
                .overlay { shape.strokeBorder(.white, lineWidth: 2.5) }
                .compositingGroup()
                // swiftlint:disable:next native_shadow
                .shadow(
                    color: .black.opacity(NativeStickerStyle.shadowOpacity), radius: NativeStickerStyle.shadowRadius,
                    y: NativeStickerStyle.shadowOffset
                )
                .rotationEffect(.degrees(NativeStickerStyle.tilt))
                .padding(16)
                .accessibilityHidden(true)
        }
    }

    extension NativeOverviewCategory {
        /// The Other group and Uncategorized have no category, so they use the neutral tile.
        var identity: NativeEntityIdentity {
            if let categoryID, let icon, let color { return .category(categoryID, icon, color) }
            return .uncategorized
        }
    }

    extension CategoryColor {
        /// The name of the color in the category editor. It names the hue, not the category of the token.
        var nativeTitle: LocalizedStringKey {
            switch self {
            case .housing: "Red"
            case .eating: "Yellow"
            case .fees: "Green"
            case .groceries: "Teal"
            case .transport: "Cyan"
            case .travel: "Blue"
            case .subscriptions: "Purple"
            case .health: "Magenta"
            }
        }
    }

    extension CategoryIcon {
        /// The name of the icon in the category editor.
        var nativeTitle: LocalizedStringKey {
            switch self {
            case .tag: "Tag"
            case .house: "House"
            case .shoppingBasket: "Basket"
            case .utensils: "Cutlery"
            case .bus: "Bus"
            case .calendarSync: "Renewal"
            case .heartPulse: "Health"
            case .receiptText: "Receipt"
            case .plane: "Plane"
            }
        }
    }
#endif
