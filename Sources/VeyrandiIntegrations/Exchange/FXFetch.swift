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
        let dates = try requestedDates(query)
        guard dates.count <= options.maximumRequests else { throw FXError.resourceLimit }
        var remaining = options.maximumRequests
        var tables: [FXTable] = []
        for date in dates {
            if source == .treasury {
                tables.append(try await treasurySnapshot(query: query, date: date, remaining: &remaining))
                continue
            }
            let response = try await limitedResponse(request(query, date: date), remaining: &remaining)
            let context = FXNormalization(
                source: source, query: query, retrievedAt: dependencies.now(), requestedDate: date)
            do { tables.append(try decode(response.data, context: context)) } catch let error as FXError {
                throw error
            } catch { throw FXError.invalidResponse }
            try Task.checkCancellation()
        }
        let rows = Array(Set(tables.flatMap(\.observations)))
        return try FXNormalization(source: source, query: query, retrievedAt: dependencies.now()).table(
            filtered(rows, period: query.period), next: tables.compactMap(\.nextUpdateAt).min(),
            unmapped: Array(Set(tables.flatMap(\.unmapped))).sorted { $0.identifier < $1.identifier })
    }

    private func requestedDates(_ query: FXQuery) throws -> [FinancialDate?] {
        switch query.period {
        case .latest: return [nil]
        case .date(let date): return [date]
        case .range(let range):
            if source == .ecb { return [range.end] }
            return try (0...range.start.days(to: range.end)).map { try range.start.adding(days: $0) }
        }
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
