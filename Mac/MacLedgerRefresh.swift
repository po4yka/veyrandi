struct MacLedgerRefresh {
    private var pending = false

    mutating func request(whileBusy busy: Bool) -> Bool {
        pending = true
        return take(whileBusy: busy)
    }

    mutating func take(whileBusy busy: Bool) -> Bool {
        guard pending, !busy else { return false }
        pending = false
        return true
    }
}
