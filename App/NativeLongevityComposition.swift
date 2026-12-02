import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

enum NativeLongevityComposition {
    @MainActor
    static func session(namespace: UUID?) -> NativeLongevitySession? {
        do {
            let session = NativeLongevitySession(
                model: NativeLongevityModel(
                    store: NativeLongevityStore.standard(namespace: namespace), tables: try NativeLifeTables.bundled(),
                    healthy: healthyYears()))
            #if DEBUG
                seed(session, namespace: namespace)
            #endif
            session.refresh(now: Date())
            return session
        } catch {
            NativeFailureLog.record("life tables load", error)
            return nil
        }
    }

    private static func healthyYears() -> NativeHealthyYears? {
        do {
            return try NativeHealthyYears.bundled()
        } catch {
            NativeFailureLog.record("healthy years load", error)
            return nil
        }
    }

    @MainActor
    static func offers(_ session: NativeLongevitySession?, namespace: UUID?) -> Bool {
        guard let session, !session.model.record.offerAnswered else { return false }
        #if DEBUG
            if namespace != nil { return ProcessInfo.processInfo.arguments.contains("-native-test-life-offer") }
        #endif
        return true
    }

    #if DEBUG
        @MainActor
        private static func seed(_ session: NativeLongevitySession, namespace: UUID?) {
            let arguments = ProcessInfo.processInfo.arguments
            guard namespace != nil, session.model.profile == nil,
                let index = arguments.firstIndex(of: "-native-test-life-profile"),
                arguments.indices.contains(index + 2), let year = Int(arguments[index + 2])
            else { return }
            let invalid = session.save(country: arguments[index + 1], birthYear: year, choice: .combined, now: Date())
            assert(invalid == nil, "-native-test-life-profile needs a country code and a birth year")
        }
    #endif
}
