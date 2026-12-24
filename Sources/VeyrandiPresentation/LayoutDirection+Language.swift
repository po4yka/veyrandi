public import Foundation
public import SwiftUI

public extension LayoutDirection {
    func following(_ locale: Locale, over system: Locale) -> LayoutDirection {
        guard locale.language.languageCode != system.language.languageCode else { return self }
        return locale.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }
}
