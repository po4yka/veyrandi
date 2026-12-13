import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

struct NativeLongevityLaunch: ViewModifier {
    let personal: NativeStoreConfiguration?
    @State private var session: NativeLongevitySession?
    @State private var offering = false

    func body(content: Content) -> some View {
        content.nativeLongevity(session)
            .fullScreenCover(isPresented: $offering) {
                if let session {
                    NativeLongevityOffer(session: session) { offering = false }
                }
            }
            .task(id: personal?.spaceID) {
                guard let personal, session == nil else { return }
                let namespace = personal.isolatedNamespace
                let loaded = await NativeLongevityComposition.session(namespace: namespace)
                guard !Task.isCancelled else { return }
                session = loaded
                offering = NativeLongevityComposition.offers(loaded, namespace: namespace)
                await loaded?.loadSleep()
            }
    }
}

enum NativeLongevityComposition {
    @MainActor
    static func session(namespace: UUID?) async -> NativeLongevitySession? {
        do {
            let session = NativeLongevitySession(
                model: try await initialModel(namespace: namespace),
                retrieve: retrieval(namespace: namespace), sleep: sleep(namespace: namespace), now: Date.init)
            #if DEBUG
                await seed(session, namespace: namespace)
            #endif
            await session.refresh(now: Date())
            return session
        } catch {
            NativeFailureLog.record("life tables load", error)
            return nil
        }
    }

    @concurrent
    private static func initialModel(namespace: UUID?) async throws -> NativeLongevityModel {
        let tables = try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release)
        try Task.checkCancellation()
        return NativeLongevityModel(
            locateStore: {
                NativeLongevityStore.standard(
                    namespace: namespace, documents: NativeProtectedDocuments(), decode: NativeEurostatMortality.release
                )
            }, tables: tables, healthy: healthyYears(), timeUse: timeUse())
    }

    private static func retrieval(namespace: UUID?) -> (
        @Sendable (FinancialDate) async throws -> NativeEurostatRelease
    )? {
        #if DEBUG
            if namespace != nil { return testRetrieval() }
        #endif
        do {
            let client = try NativeEurostatMortality.live()
            return { day in try await client.latest(on: day) }
        } catch {
            NativeFailureLog.record("life table retrieval", error)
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

    private static func timeUse() -> NativeTimeUse? {
        do {
            return try NativeTimeUse.bundled()
        } catch {
            NativeFailureLog.record("time use load", error)
            return nil
        }
    }

    private static func sleep(namespace: UUID?) -> (any NativeSleepSource)? {
        #if DEBUG
            if namespace != nil { return testSleep() }
        #endif
        #if os(iOS)
            return NativeHealthSleep()
        #else
            return nil
        #endif
    }

    @MainActor
    static func offers(_ session: NativeLongevitySession?, namespace: UUID?) -> Bool {
        guard let session, session.model.storage != .unavailable, !session.model.record.offerAnswered else {
            return false
        }
        #if DEBUG
            if namespace != nil { return ProcessInfo.processInfo.arguments.contains("-native-test-life-offer") }
        #endif
        return true
    }

    #if DEBUG
        private static func testRetrieval() -> (@Sendable (FinancialDate) async throws -> NativeEurostatRelease)? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: "-native-test-life-retrieval"),
                arguments.indices.contains(index + 1)
            else { return nil }
            let outcome = arguments[index + 1]
            return { day in try await testRelease(outcome: outcome, day: day) }
        }

        @concurrent
        private static func testRelease(outcome: String, day: FinancialDate) async throws -> NativeEurostatRelease {
            guard outcome == "newer", let url = NativeLifeTables.resourceURL("LifeTablesEurostat") else {
                throw URLError(.notConnectedToInternet)
            }
            let text = try String(contentsOf: url, encoding: .utf8)
            let release = "\"updated\":\"2026-"
            let data = Data(text.replacingOccurrences(of: release + "11-26", with: release + "12-02").utf8)
            return try NativeEurostatMortality.release(data: data, retrieved: day)
        }

        private struct TestSleep: NativeSleepSource {
            let hours: Double
            var isAvailable: Bool { true }
            func accessRequested() async -> Bool { true }
            func requestAccess() async throws {}
            func asleep(since start: Date) async throws -> [DateInterval] {
                (1...20).map {
                    DateInterval(start: start.addingTimeInterval(Double($0) * 86400), duration: hours * 3600)
                }
            }
        }

        private static func testSleep() -> (any NativeSleepSource)? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: "-native-test-life-sleep"),
                arguments.indices.contains(index + 1), let hours = Double(arguments[index + 1])
            else { return nil }
            return TestSleep(hours: hours)
        }

        @MainActor
        private static func seed(_ session: NativeLongevitySession, namespace: UUID?) async {
            let arguments = ProcessInfo.processInfo.arguments
            guard namespace != nil, session.model.profile == nil,
                let index = arguments.firstIndex(of: "-native-test-life-profile"),
                arguments.indices.contains(index + 2), let year = Int(arguments[index + 2])
            else { return }
            let invalid = await session.save(
                LongevityProfile(country: arguments[index + 1], birthYear: year, choice: .combined), now: Date())
            assert(invalid == nil, "-native-test-life-profile needs a country code and a birth year")
            if let base = arguments.firstIndex(of: "-native-test-life-base").flatMap({
                arguments.indices.contains($0 + 1) ? LifeTimeBase(rawValue: arguments[$0 + 1]) : nil
            }) {
                await session.setBase(base)
            }
        }
    #endif
}
