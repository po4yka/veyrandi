import Foundation
import VeyrandiApplication
import VeyrandiCore

extension FXProviderClient {
    public func fetch(_ query: FXQuery) async throws -> FXTable {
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
        let rows = Array(Set(tables.flatMap(\.observations)))
        return try FXNormalization(source: source, query: query, retrievedAt: dependencies.now()).table(
            filtered(rows, period: query.period), next: tables.compactMap(\.nextUpdateAt).min(),
            unmapped: Array(Set(tables.flatMap(\.unmapped))).sorted { $0.identifier < $1.identifier })
    }

    private func read(_ query: FXQuery, span: FXRequestSpan, remaining: inout Int) async throws -> FXTable {
        if source == .treasury { return try await treasuryRead(query: query, span: span, remaining: &remaining) }
        let response = try await limitedResponse(request(query, span: span), remaining: &remaining)
        let context = FXNormalization(
            source: source, query: query, retrievedAt: dependencies.now(), requestedDate: span.day)
        do { return try decode(response.data, context: context) } catch let error as FXError {
            throw error
        } catch { throw FXError.invalidResponse }
    }

    /// Splits a period into requests. Sources that serve a window in one request get one span; the others get one
    /// request per day. A range never reaches past the day after the retrieval day in UTC, which covers every
    /// time zone ahead of UTC and is the latest day any source can have published.
    private func requestSpans(_ query: FXQuery) throws -> [FXRequestSpan] {
        switch query.period {
        case .latest: return [.latest]
        case .date(let date): return [.day(date)]
        case .range(let range):
            let end = min(range.end, try FXDateText.day(dependencies.now()).adding(days: 1))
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

    private func decode(_ data: Data, context: FXNormalization) throws -> FXTable {
        switch source {
        case .ecb, .cbr: return try FXXMLRates(context: context).decode(data)
        case .federalReserve: return try context.federalReserve(data)
        case .treasury: return try context.treasury(data, mappings: options.treasuryMappings)
        default: return try context.json(data)
        }
    }
    func check(_ response: FXHTTPResponse) throws {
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
    private func filtered(_ rows: [FXObservation], period: FXPeriod) -> [FXObservation] {
        switch period {
        case .latest:
            if source == .treasury, let last = rows.map(\.evidence.referenceDate).max() {
                return rows.filter { $0.evidence.referenceDate == last }
            }
            return rows
        case .date(let day):
            let eligible = rows.filter { $0.evidence.referenceDate <= day }
            if let last = eligible.map(\.evidence.referenceDate).max() {
                return eligible.filter { $0.evidence.referenceDate == last }
            }
            return []
        case .range(let range): return rows.filter { range.contains($0.evidence.referenceDate) }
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
