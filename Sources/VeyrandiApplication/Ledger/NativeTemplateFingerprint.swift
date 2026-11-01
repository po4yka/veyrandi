import Foundation
import VeyrandiCore

enum NativeTemplateFingerprint {
    static func fields(_ value: EntryTemplate) throws -> [String] {
        let candidate = value.candidate, details = value.details, links = details.associations
        return try [
            "template", value.id.rawValue.uuidString, value.name, value.currency.code,
            candidate.purpose?.rawValue ?? "", candidate.accountUnit?.id.rawValue.uuidString ?? "",
            candidate.amount?.amount.canonicalString ?? "", candidate.category?.id.rawValue.uuidString ?? "",
            String(details.note != nil), details.note ?? "", String(details.excludedFromReports),
            links.counterparty?.id.rawValue.uuidString ?? "", links.place?.id.rawValue.uuidString ?? "",
        ]
            + NativeCatalogCommandContext.fields(value.metadata) + dates(candidate.dates)
            + ["tags"] + links.tags.map { $0.id.rawValue.uuidString }.sorted()
            + ["attachments"] + links.attachments.map { $0.id.rawValue.uuidString }.sorted()
            + ["contexts"] + links.contexts.map { $0.id.rawValue.uuidString }.sorted()
    }
    private static func day(_ value: FinancialDate?) -> String {
        value.map { "\($0.year)-\($0.month)-\($0.day)" } ?? ""
    }
    private static func dates(_ value: DateRoles?) -> [String] {
        guard let value else { return ["no dates"] }
        let event = value.event
        let time = event?.time.map { "\($0.hour):\($0.minute):\($0.second):\($0.nanosecond)" } ?? ""
        return [
            "dates", day(value.financialDate), day(value.bank.booking), day(value.bank.value),
            String(value.recordedAt.timeIntervalSinceReferenceDate), day(event?.date), time,
            event?.timeZoneIdentifier ?? "", event?.instant.map { String($0.timeIntervalSinceReferenceDate) } ?? "",
        ]
    }
}
