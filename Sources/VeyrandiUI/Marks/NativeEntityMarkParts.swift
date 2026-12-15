#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
                .nativeStickerShadow()
                .rotationEffect(.degrees(NativeStickerStyle.tilt))
                .padding(16)
                .accessibilityHidden(true)
        }
    }

    extension NativeOverviewCategory {
        var identity: NativeEntityIdentity {
            if let categoryID, let icon, let color { return .category(categoryID, icon, color) }
            return .uncategorized
        }
    }

    extension CategoryColor {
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
