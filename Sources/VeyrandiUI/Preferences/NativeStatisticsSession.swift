public import Foundation
public import Observation
public import VeyrandiApplication
import VeyrandiCore

/// Personal facts of the device: statistics sources, the private income profile, and saved facts. A source is read
/// only while it is on, at most once a day or when the person asks.
@MainActor
@Observable
public final class NativeStatisticsSession {
    public private(set) var value: NativeStatisticsPreferences?
    public private(set) var isSaving = false
    public private(set) var failed = false
    /// The sources whose last read failed; their last table stays in use.
    public private(set) var readFailures: Set<NativeStatisticalSource> = []
    /// The sources with a read in progress; a second read of the same source waits for none and sends nothing.
    public private(set) var reading: Set<NativeStatisticalSource> = []
    private let store: any NativeStatisticsStore
    private let reader: (any NativeStatisticalSourceReader)?

    public init(store: any NativeStatisticsStore, reader: (any NativeStatisticalSourceReader)? = nil) {
        self.store = store; self.reader = reader
    }

    public func load() async {
        do { value = try await store.read(); failed = false } catch { failed = true }
    }

    /// Turns a source on for an area after the person accepted its disclosure, then reads it. Another area drops
    /// the table of the previous one.
    @discardableResult
    public func turnOn(_ source: NativeStatisticalSource, geography: String) async -> Bool {
        guard let current = value else { return false }
        if let state = current.state(source), state.geography == geography { return true }
        guard await save({ try $0.replacing(source, with: .init(source: source, geography: geography)) }) else {
            return false
        }
        return await refresh(source)
    }

    /// Turns a source off and drops its table. Nothing is sent for it after that.
    @discardableResult
    public func turnOff(_ source: NativeStatisticalSource) async -> Bool {
        readFailures.remove(source)
        reading.remove(source)
        return await save { try $0.replacing(source, with: nil) }
    }

    /// Reads a source that is on and keeps its new table. A failed read keeps the last table and also counts for
    /// the once-a-day limit.
    @discardableResult
    public func refresh(_ source: NativeStatisticalSource) async -> Bool {
        guard let state = value?.state(source), let reader, !isSaving, !reading.contains(source) else { return false }
        reading.insert(source)
        defer { reading.remove(source) }
        let read: NativeStatisticalTable?
        do { read = try await reader.latest(source, geography: state.geography) } catch { read = nil }
        // The person can turn the source off or choose another area during the read: then nothing is kept.
        guard let current = value?.state(source), current.geography == state.geography else {
            // The source is still on, for another area: its own read could not start during this one, so it
            // starts now. Without it the new area would have no table and no failure.
            guard value?.state(source) != nil else { return false }
            reading.remove(source)
            return await refresh(source)
        }
        if read == nil { readFailures.insert(source) } else { readFailures.remove(source) }
        let saved = await save {
            try $0.replacing(
                source,
                with: .init(
                    source: source, geography: state.geography, table: read ?? current.table, checkedAt: Date()))
        }
        return saved && read != nil
    }

    /// Reads each source that is on and was not read today.
    public func refreshIfOld(calendar: Calendar = .current, now: Date = Date()) async {
        for state in value?.sources ?? [] {
            if let checked = state.checkedAt, calendar.isDate(checked, inSameDayAs: now) { continue }
            await refresh(state.source)
        }
    }

    @discardableResult
    public func saveProfile(_ profile: NativeIncomeProfile?) async -> Bool {
        await save { try $0.with(profile: profile) }
    }

    /// Saves a dated snapshot of a fact with the release that it came from.
    @discardableResult
    public func retain(_ fact: NativeIncomeFact, from table: NativeStatisticalTable) async -> Bool {
        let saved = NativeRetainedFact(
            source: table.source, geography: table.geography, year: table.year, release: table.release, fact: fact,
            savedAt: Date())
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
