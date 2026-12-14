public import VeyrandiCore

extension NativeLifeTime {
    public static func follows(_ time: ExactRational?, _ money: ExactRational?) -> ExactRational? {
        guard let time, let money, time.isNegative == money.isNegative, time.isZero == money.isZero else { return nil }
        return time
    }
}
