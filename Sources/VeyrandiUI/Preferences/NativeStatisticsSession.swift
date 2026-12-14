public import Foundation
public import Observation
public import VeyrandiApplication

@MainActor
@Observable
public final class NativeStatisticsSession {
    public private(set) var value: NativeStatisticsPreferences?
    public private(set) var isSaving = false
    public private(set) var failed = false
    public private(set) var readFailures: Set<NativeStatisticalSource> = []
    public private(set) var reading: Set<NativeStatisticalSource> = []
    private let store: any NativeStatisticsStore
    private let reader: (any NativeStatisticalSourceReader)?

    private let now: @Sendable () -> Date

    public init(
        store: any NativeStatisticsStore, reader: (any NativeStatisticalSourceReader)? = nil,
        now: @escaping @Sendable () -> Date
    ) {
        self.store = store; self.reader = reader; self.now = now
    }

    public func load() async {
        do { value = try await store.read(); failed = false } catch { failed = true }
    }

    @discardableResult
    public func turnOn(_ source: NativeStatisticalSource, geography: String) async -> Bool {
        guard let current = value else { return false }
        if let state = current.state(source), state.geography == geography { return true }
        guard await save({ try $0.replacing(source, with: .init(source: source, geography: geography)) }) else {
            return false
        }
        return await refresh(source)
    }

    @discardableResult
    public func turnOff(_ source: NativeStatisticalSource) async -> Bool {
        readFailures.remove(source)
        reading.remove(source)
        return await save { try $0.replacing(source, with: nil) }
    }

    @discardableResult
    public func refresh(_ source: NativeStatisticalSource) async -> Bool {
        guard let state = value?.state(source), let reader, !isSaving, !reading.contains(source) else { return false }
        reading.insert(source)
        defer { reading.remove(source) }
        let read: NativeStatisticalTable?
        do { read = try await reader.latest(source, geography: state.geography) } catch { read = nil }
        guard let current = value?.state(source), current.geography == state.geography else {
            guard value?.state(source) != nil else { return false }
            reading.remove(source)
            return await refresh(source)
        }
        if read == nil { readFailures.insert(source) } else { readFailures.remove(source) }
        let saved = await save {
            try $0.replacing(
                source,
                with: .init(
                    source: source, geography: state.geography, table: read ?? current.table, checkedAt: now()))
        }
        return saved && read != nil
    }

    public func refreshIfOld(calendar: Calendar = .current) async {
        let now = now()
        for state in value?.sources ?? [] {
            if let checked = state.checkedAt, calendar.isDate(checked, inSameDayAs: now) { continue }
            await refresh(state.source)
        }
    }

    @discardableResult
    public func saveProfile(_ profile: NativeIncomeProfile?) async -> Bool {
        await save { try $0.with(profile: profile) }
    }

    @discardableResult
    public func retain(_ fact: NativeIncomeFact, from table: NativeStatisticalTable) async -> Bool {
        let saved = NativeRetainedFact(
            source: table.source, geography: table.geography, year: table.year, release: table.release, fact: fact,
            savedAt: now())
        return await save { try $0.with(facts: $0.facts + [saved]) }
    }

    @discardableResult
    public func remove(_ fact: NativeRetainedFact) async -> Bool {
        await save { try $0.with(facts: $0.facts.filter { $0.id != fact.id }) }
    }

    @discardableResult
    private func save(_ change: (NativeStatisticsPreferences) throws -> NativeStatisticsPreferences) async -> Bool {
        guard let current = value, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            value = try await store.save(try change(current), expectedRevision: current.revision)
            failed = false
            return true
        } catch {
            failed = true
            return false
        }
    }
}
