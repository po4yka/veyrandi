#if os(iOS) && DEBUG
    import VeyrandiCore

    enum LumenLabText {
        static func money(_ amount: Double) -> Money? {
            let cents = Int((abs(amount) * 100).rounded())
            let text = (amount < 0 ? "-" : "") + "\(cents / 100)." + (cents % 100 < 10 ? "0" : "") + "\(cents % 100)"
            do {
                return try Money(text, currency: Currency(code: "EUR"))
            } catch {
                return nil
            }
        }
    }
#endif
