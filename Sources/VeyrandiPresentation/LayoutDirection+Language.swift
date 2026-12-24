public import Foundation
public import SwiftUI

public extension LayoutDirection {
    init(of locale: Locale) {
        self = locale.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }
}
