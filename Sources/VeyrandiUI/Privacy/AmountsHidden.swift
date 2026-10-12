public import SwiftUI

extension EnvironmentValues {
    /// Whether the shell hides amounts. A view outside the shell reads `false`.
    @Entry public var amountsHidden: Bool = false
}
