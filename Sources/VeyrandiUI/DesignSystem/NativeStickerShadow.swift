import SwiftUI

enum NativeStickerStyle {
    static let tilt = -6.0
    static let shadowOpacity = 0.28
    static let shadowOffset: CGFloat = 3
    static let shadowRadius: CGFloat = 3
}

extension View {
    func nativeStickerShadow() -> some View {
        shadow(
            color: .black.opacity(NativeStickerStyle.shadowOpacity), radius: NativeStickerStyle.shadowRadius,
            y: NativeStickerStyle.shadowOffset)
    }
}
