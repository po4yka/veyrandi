public import SwiftUI
public import VeyrandiApplication

extension EnvironmentValues {
    @Entry public var amountsHidden: Bool = false
    @Entry public var nativeLifeTime: NativeLifeTime?
    @Entry public var unitRingShaderAvailable = false
    @Entry var animatesUnitRing = false
    @Entry public var lifeTimeUnit: Bool = false
}
