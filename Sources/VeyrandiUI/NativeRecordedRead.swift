#if os(iOS)
    import VeyrandiApplication

    enum NativeRecordedRead {
        static func value<Value>(_ stage: StaticString, _ read: () throws -> Value) -> Value? {
            do {
                return try read()
            } catch {
                NativeFailureLog.record("\(stage)", error)
                return nil
            }
        }
    }
#endif
