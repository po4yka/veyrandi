/// Maps frame opacity to drawn opacity. Small marks keep a visible floor,
/// and Increase Contrast raises every mark while it keeps the depth order.
enum OrbContrast {
    static let standardMinimum = 0.2
    static let increasedMinimum = 0.55

    static func opacity(_ value: Double, increased: Bool) -> Double {
        let value = min(1, max(0, value))
        return increased ? increasedMinimum + (1 - increasedMinimum) * value : max(standardMinimum, value)
    }
}
