import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension FXProviderClient {
    /// Network reads and parsing leave the caller's actor, so a rate service actor stays free for other reads.
    @concurrent public func fetch(_ query: FXQuery) async throws -> FXTable {
        do {
            return try await validatedFetch(query)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as FXError {
            throw error
        } catch {
            throw FXError.invalidResponse
        }
    }

    private func validatedFetch(_ query: FXQuery) async throws -> FXTable {
        try FXCapabilities.describe(source).validate(query)
        try Task.checkCancellation()
        let spans = try requestSpans(query)
        guard spans.reduce(0, { $0 + minimumRequests($1) }) <= options.maximumRequests else {
            throw FXError.resourceLimit
        }
        var remaining = options.maximumRequests
        var tables: [FXTable] = []
        for span in spans {
            tables.append(try await read(query, span: span, remaining: &remaining))
            try Task.checkCancellation()
        }
        if let followUp = try nextDayFollowUp(query, tables: tables) {
            tables.append(try await read(query, span: followUp, remaining: &remaining))
        }
        let rows = Set(tables.flatMap(\.observations))
        let unmapped = Set(tables.flatMap(\.unmapped))
        let observed = Set(rows.map(\.evidence.referenceDate)).union(unmapped.compactMap(\.date))
        let dates = selectedDates(observed, period: query.period)
        return try FXNormalization(source: source, query: query, retrievedAt: dependencies.now()).table(
            rows.filter { dates.contains($0.evidence.referenceDate) }, next: tables.compactMap(\.nextUpdateAt).min(),
            unmapped: unmapped.filter { $0.date.map(dates.contains) ?? true }.sorted { $0.identifier < $1.identifier })
    }

    private func read(_ query: FXQuery, span: FXRequestSpan, remaining: inout Int) async throws -> FXTable {
        if source == .treasury { return try await treasuryRead(query: query, span: span, remaining: &remaining) }
        let response = try await limitedResponse(request(query, span: span), remaining: &remaining)
        let context = FXNormalization(
            source: source, query: query, retrievedAt: dependencies.now(), requestedDate: span.day)
        return try decode(response.data, context: context)
    }

    /// Splits a period into requests. Sources that serve a window in one request get one span; the others get one
    /// request per day. A date or a range never reaches past the retrieval day in UTC, except for NBG and CBR, which
    /// publish the next day's table early and get one more day. A provider can reject a date that has not started,
    /// and the day of a caller ahead of UTC has not started there.
    private func requestSpans(_ query: FXQuery) throws -> [FXRequestSpan] {
        let today = try FXDateText.day(dependencies.now())
        let last = source == .nbg || source == .cbr ? try today.adding(days: 1) : today
        switch query.period {
        case .latest: return [.latest]
        case .date(let date): return [.day(min(date, last))]
        case .range(let range):
            let end = min(range.end, last)
            guard range.start <= end else { return [] }
            if [.ecb, .federalReserve, .treasury].contains(source) { return [.span(range.start, end)] }
            return try (0...range.start.days(to: end)).map { .day(try range.start.adding(days: $0)) }
        }
    }

    /// The fewest requests a span can cost: Treasury snapshots need a discovery request and a page request.
    private func minimumRequests(_ span: FXRequestSpan) -> Int {
        guard source == .treasury, span.isSnapshot else { return 1 }
        return 2
    }

    /// NBG and CBR publish the next day's table early, so a latest read can hold only dates after the retrieval day.
    /// The follow-up asks for the table that was in force on the retrieval day.
    private func nextDayFollowUp(_ query: FXQuery, tables: [FXTable]) throws -> FXRequestSpan? {
        guard case .latest = query.period, source == .nbg || source == .cbr,
            let earliest = tables.flatMap(\.observations).map(\.evidence.referenceDate).min(),
            earliest > (try FXDateText.day(dependencies.now()))
        else { return nil }
        return .day(try earliest.adding(days: -1))
    }

    private func decode(_ data: Data, context: FXNormalization) throws -> FXTable {
        switch source {
        case .ecb, .cbr: return try FXXMLRates(context: context).decode(data)
        case .federalReserve: return try context.federalReserve(data)
        case .treasury: return try context.treasury(data, mappings: options.treasuryMappings)
        default: return try context.json(data)
        }
    }
    func check(_ response: SecureHTTPResponse) throws {
        guard response.data.count <= FXResponseLimit.bytes(for: source) else { throw FXError.responseTooLarge }
        switch response.status {
        case 200..<300: return
        case 401, 403:
            let credentialed = FXCapabilities.describe(source).requiresCredential
            throw credentialed ? FXError.unauthorized : FXError.http(response.status)
        case 429: throw FXError.quotaExceeded
        default: throw FXError.http(response.status)
        }
    }
    /// Selects the dates that the period asks for from the observation and unmapped dates together, so both lists
    /// describe the same days.
    private func selectedDates(_ dates: Set<FinancialDate>, period: FXPeriod) -> Set<FinancialDate> {
        switch period {
        case .latest:
            guard source == .treasury, let last = dates.max() else { return dates }
            return [last]
        case .date(let day):
            guard let last = dates.filter({ $0 <= day }).max() else { return [] }
            return [last]
        case .range(let range): return dates.filter(range.contains)
        }
    }
}

/// What one provider request asks for.
enum FXRequestSpan {
    case latest
    case day(FinancialDate)
    case span(FinancialDate, FinancialDate)

    /// The single requested day, or nil for the latest and window requests.
    var day: FinancialDate? {
        if case .day(let date) = self { return date }
        return nil
    }
    /// The date that selects a dated endpoint: the day itself or the end of a window.
    var anchor: FinancialDate? {
        switch self {
        case .latest: return nil
        case .day(let date): return date
        case .span(_, let end): return end
        }
    }
    var isSnapshot: Bool {
        if case .span = self { return false }
        return true
    }
}
