import SwiftUI
import Testing
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

@testable import VeyrandiUI

@MainActor
struct OverviewDayCountOfferTests {
    @Test func theFirstEstimateIsAddedWithOneSaveAndNoFailure() async throws {
        let now = Date(timeIntervalSince1970: 1_782_907_200)
        let life = try await longevity(now: now), store = SlowOverviewStore()
        let content = NativeOverviewContentSession(store: store, scope: .init(ownerID: EntityID(), spaceID: SpaceID()))
        await content.load()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: Color.clear.modifier(NativeOverviewDayCountOffer(now: now))
                .environment(\.nativeLongevity, life).environment(\.nativeOverviewContentSession, content))
        window.isHidden = false
        defer { window.isHidden = true }
        let clock = ContinuousClock(), end = clock.now + .seconds(5)
        while !life.model.record.overviewOffered, !content.failed, clock.now < end {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(!content.failed)
        #expect(content.value?.blocks.contains { $0.kind == .dayCount } == true)
        #expect(life.model.record.overviewOffered)
        #expect(await store.saves == 1)
    }

    private func longevity(now: Date) async throws -> NativeLongevitySession {
        let url = FileManager.default.temporaryDirectory.appending(path: "offer-\(UUID().uuidString)/profile.json")
        let store = NativeLongevityStore(
            url: url, documents: NativeProtectedDocuments(), decode: NativeEurostatMortality.release)
        let session = NativeLongevitySession(
            model: NativeLongevityModel(
                store: store, tables: try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release),
                timeUse: try NativeTimeUse.bundled()), now: { now })
        let profile = LongevityProfile(country: "DE", birthYear: 1990, choice: .combined)
        try #require(await session.save(profile, now: now, zone: .gmt) == nil)
        try #require(session.model.count != nil)
        return session
    }
}

private actor SlowOverviewStore: NativeOverviewStore {
    private(set) var saves = 0
    private var state: NativeOverviewState?

    func read(scope: NativeOverviewScope) throws -> NativeOverviewState { try state ?? .init(scope: scope) }

    func save(_ value: NativeOverviewState, expectedRevision: Revision) async throws -> NativeOverviewState {
        try await Task.sleep(for: .milliseconds(200))
        let accepted = try value.replacing(revision: expectedRevision.advanced())
        state = accepted; saves += 1
        return accepted
    }
}
