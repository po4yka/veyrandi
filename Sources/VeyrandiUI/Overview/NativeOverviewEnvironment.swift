#if os(iOS)
    public import Foundation
    public import SwiftUI

    public extension EnvironmentValues {
        @Entry internal var overviewCustomizePresentation: Binding<Bool>?
        @Entry var nativeOverviewReferenceDate: Date?
        @Entry var nativeOverviewOpensWithCashFlow = true
        @Entry var nativeOverviewValuationInstant: Date?
    }
#endif
