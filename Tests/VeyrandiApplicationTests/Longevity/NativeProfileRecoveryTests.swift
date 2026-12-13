import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeProfileRecoveryTests {
    private let store = NativeLongevityFixture.store()
    private let now = NativeLongevityFixture.instant(2026, 7, 1, zone: .gmt)
    private let profile = LongevityProfile(country: "AA", birthYear: 1990, choice: .combined)

    private func open() throws -> NativeLongevityModel {
        NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables())
    }

    private func seed() throws -> NativeLongevityRecord {
        var model = try open()
        #expect(model.storage == .missing)
        #expect(model.save(profile, now: now, zone: .gmt) == nil)
        model.setBase(.wakingHours)
        model.setWidget(true)
        model.setShowsCount(false)
        let saved = try #require(try store.load())
        #expect(saved.profile != nil && saved.count != nil)
        return saved
    }

    @Test func failedReadCannotReplaceTheOriginalWhenStorageReturns() throws {
        defer { try? FileManager.default.removeItem(at: store.url.deletingLastPathComponent()) }
        let initial = try seed()
        let original = try Data(contentsOf: store.url)
        let damaged = Data("{".utf8)
        try damaged.write(to: store.url, options: .atomic)
        var model = try open()
        #expect(model.storage == .unavailable)
        model.delete()
        #expect(model.saveFailed)
        #expect(try Data(contentsOf: store.url) == damaged)
        try original.write(to: store.url, options: .atomic)
        model.answerOffer()
        #expect(model.saveFailed)
        #expect(try store.load() == initial)
        model.reload()
        #expect(model.storage == .loaded && !model.saveFailed)
        #expect(model.record == initial)
        model.markOverviewOffered()
        var expected = initial
        expected.overviewOffered = true
        #expect(try store.load() == expected)
    }

    @Test func staleOfferCannotOverwriteAnInterveningProfile() throws {
        defer { try? FileManager.default.removeItem(at: store.url.deletingLastPathComponent()) }
        var stale = try open()
        #expect(stale.storage == .missing)
        let initial = try seed()
        stale.answerOffer()
        #expect(stale.saveFailed && stale.storage == .unavailable)
        #expect(try store.load() == initial)
        stale.reload()
        #expect(stale.profile == profile)
        var other = try open()
        other.setWidget(false)
        stale.delete()
        #expect(stale.saveFailed)
        #expect(try store.load() == other.record)
    }

    @Test func noStorageNeverConfirmsASaveOrOffer() throws {
        defer { try? FileManager.default.removeItem(at: store.url.deletingLastPathComponent()) }
        let initial = try seed()
        let available = Mutex(false)
        var model = NativeLongevityModel(
            locateStore: { [store] in available.withLock { $0 } ? store : nil },
            tables: try NativeLongevityFixture.tables())
        #expect(model.storage == .unavailable)
        #expect(model.save(profile, now: now, zone: .gmt) == nil)
        #expect(model.saveFailed && model.profile == nil)
        model.answerOffer()
        #expect(!model.record.offerAnswered)
        model.reload()
        #expect(model.storage == .unavailable)
        #expect(try store.load() == initial)
        available.withLock { $0 = true }
        model.reload()
        #expect(model.storage == .loaded && !model.saveFailed)
        #expect(model.record == initial)
    }
}
