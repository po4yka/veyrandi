import SwiftUI

extension View {
    func nativeStickerShadow() -> some View {
        shadow(
            color: .black.opacity(NativeStickerStyle.shadowOpacity), radius: NativeStickerStyle.shadowRadius,
            y: NativeStickerStyle.shadowOffset)
    }
}

extension GraphicsContext {
    mutating func addNativeStickerShadowFilter() {
        addFilter(
            .shadow(
                color: .black.opacity(NativeStickerStyle.shadowOpacity), radius: NativeStickerStyle.shadowRadius,
                y: NativeStickerStyle.shadowOffset))
    }
}
