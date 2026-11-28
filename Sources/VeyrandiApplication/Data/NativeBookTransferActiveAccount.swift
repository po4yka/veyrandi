public import VeyrandiCore

extension NativeBookTransfer.Account {
    public static func ifActive(read: FinancialEngineRead, unit: AccountUnit, authority: NativeSpaceAccessRecord?)
        -> Self?
    {
        do {
            return try Self(read: read, unit: unit, authority: authority)
        } catch {
            return nil
        }
    }
}
