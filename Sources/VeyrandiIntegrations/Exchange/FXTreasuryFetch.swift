import Foundation
import VeyrandiApplication
import VeyrandiCore

extension FXProviderClient {
    func treasuryRead(query: FXQuery, span: FXRequestSpan, remaining: inout Int) async throws -> FXTable {
        if case .span = span { return try await treasuryWindow(query: query, span: span, remaining: &remaining) }
        return try await treasurySnapshot(query: query, span: span, remaining: &remaining)
    }

    /// Reads every page of one windowed query. The caller applies the period filter.
    private func treasuryWindow(query: FXQuery, span: FXRequestSpan, remaining: inout Int) async throws -> FXTable {
        let first = try await limitedResponse(request(query, span: span), remaining: &remaining)
        return try await treasuryPages(query: query, first: first, remaining: &remaining) { page, remaining in
            try await self.limitedResponse(self.request(query, span: span, page: page), remaining: &remaining)
        }
    }

    private func treasurySnapshot(query: FXQuery, span: FXRequestSpan, remaining: inout Int) async throws -> FXTable {
        // Discovery only needs the newest record date, so it asks for one row.
        let discovery = try await limitedResponse(request(query, span: span, pageSize: 1), remaining: &remaining)
        var parser = try FXJSONParser(data: discovery.data, source: source)
        let root = try parser.parse()
        let items = try root.required("data").array
        guard let first = items.first else {
            return try FXTable(source: source, observations: [], retrievedAt: dependencies.now())
        }
        let snapshotDate = try FXDateText.parse(first.required("record_date").text)
        let initial = try await treasuryPage(query: query, snapshot: snapshotDate, page: 1, remaining: &remaining)
        let table = try await treasuryPages(query: query, first: initial, remaining: &remaining) { page, remaining in
            try await self.treasuryPage(query: query, snapshot: snapshotDate, page: page, remaining: &remaining)
        }
        guard table.observations.allSatisfy({ $0.evidence.referenceDate == snapshotDate }),
            table.unmapped.allSatisfy({ $0.date == snapshotDate })
        else { throw FXError.invalidResponse }
        return table
    }

    /// Reads the pages after the first and merges them. The rows of all pages must add up to `meta.total-count`, so a
    /// page that skipped or repeated a row fails the read instead of publishing a partial table.
    private func treasuryPages(
        query: FXQuery, first: SecureHTTPResponse, remaining: inout Int,
        fetchPage: (Int, inout Int) async throws -> SecureHTTPResponse
    ) async throws -> FXTable {
        let context = FXNormalization(source: source, query: query, retrievedAt: dependencies.now())
        let head = try treasuryPageInfo(first.data)
        guard head.pages - 1 <= remaining else { throw FXError.resourceLimit }
        var tables = [try context.treasury(first.data, mappings: options.treasuryMappings)]
        var rowCount = head.rows
        if head.pages > 1 {
            for page in 2...head.pages {
                let response = try await fetchPage(page, &remaining)
                rowCount += try treasuryPageInfo(response.data).rows
                tables.append(try context.treasury(response.data, mappings: options.treasuryMappings))
            }
        }
        guard rowCount == head.totalCount else { throw FXError.invalidResponse }
        return try FXTable(
            source: source, observations: Array(Set(tables.flatMap(\.observations))),
            retrievedAt: dependencies.now(), unmapped: Array(Set(tables.flatMap(\.unmapped))))
    }

    private func treasuryPageInfo(_ data: Data) throws -> (pages: Int, totalCount: Int, rows: Int) {
        var parser = try FXJSONParser(data: data, source: source)
        let root = try parser.parse()
        let pages = Int(try root["meta"]?["total-pages"]?.text ?? "1")
        guard let pages, pages > 0, let total = Int(try root.required("meta").required("total-count").text), total >= 0
        else { throw FXError.invalidResponse }
        return (pages, total, try root.required("data").array.count)
    }
    private func treasuryPage(
        query: FXQuery, snapshot: FinancialDate, page: Int,
        remaining: inout Int
    ) async throws -> SecureHTTPResponse {
        let original = try await request(query, span: .day(snapshot), page: page)
        var components = URLComponents(url: original.url, resolvingAgainstBaseURL: false)
        var parameters = components?.percentEncodedQueryItems ?? []
        parameters.removeAll { $0.name == "filter" }
        parameters.append(FXQueryEncoding.item("filter", "record_date:eq:\(FXDateText.string(snapshot))"))
        components?.percentEncodedQueryItems = parameters
        guard let url = components?.url else { throw FXError.invalidRequest }
        return try await limitedResponse(SecureHTTPRequest(url: url, headers: original.headers), remaining: &remaining)
    }
    func limitedResponse(_ request: SecureHTTPRequest, remaining: inout Int) async throws -> SecureHTTPResponse {
        guard remaining > 0 else { throw FXError.resourceLimit }; remaining -= 1
        try Task.checkCancellation()
        do {
            let response = try await dependencies.transport.send(request)
            try Task.checkCancellation()
            try check(response)
            return response
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as FXError {
            throw error
        } catch let error as SecureHTTPError {
            try Task.checkCancellation()
            throw FXError(error)
        } catch {
            try Task.checkCancellation()
            throw FXError.transport
        }
    }
}
