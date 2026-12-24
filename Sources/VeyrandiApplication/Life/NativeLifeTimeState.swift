public import VeyrandiCore

extension NativeLifeTime {
    public static func follows(_ time: ExactRational?, _ money: ExactRational?) -> ExactRational? {
        guard let time, let money, time.isNegative == money.isNegative, time.isZero == money.isZero else { return nil }
        return time
    }

    public static func isUnderOneMinute(_ hours: ExactRational) -> Bool {
        let size = hours.isNegative ? difference(.zero, hours) : hours
        return difference(size, share(.one, of: 60))?.isNegative ?? false
    }

    public static func countsInWorkDays(_ totals: [ExactRational?]) -> Bool {
        totals.contains { NativeLifeTimeValue.shown($0)?.unit == .days }
    }
}
