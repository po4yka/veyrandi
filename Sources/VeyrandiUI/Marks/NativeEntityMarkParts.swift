#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCoverSticker: View {
        let mid: Color
        private let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        var body: some View {
            Image("luggage", bundle: SummaryChip.glyphBundle)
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
#endif
