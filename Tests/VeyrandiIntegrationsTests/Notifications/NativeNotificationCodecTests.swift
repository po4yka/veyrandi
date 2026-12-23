import Foundation
import Testing
import UserNotifications
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

struct NativeNotificationCodecTests {
    @Test(arguments: [AppLanguage.english, .russian])
    func exactOwnedRequestKeepsItsLanguageTimeAndZone(language: AppLanguage) throws {
        let request = try request(language: language)
        let decoded = try NativeDailyLoggingNotificationCodec.pending([request], identifier: "owned")
        #expect(
            decoded
                == (try NativeDailyLoggingSchedule(
                    time: .init(hour: 20, minute: 0), timeZoneID: "UTC", language: language)))
    }

    @Test func onlyTheOwnedIdentityIsConsideredAndDuplicatesFail() throws {
        let foreign = UNNotificationRequest(
            identifier: "foreign", content: UNMutableNotificationContent(), trigger: nil)
        #expect(try NativeDailyLoggingNotificationCodec.pending([foreign], identifier: "owned") == nil)
        let owned = try request()
        #expect(try NativeDailyLoggingNotificationCodec.pending([foreign, owned], identifier: "owned") != nil)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try NativeDailyLoggingNotificationCodec.pending([owned, owned], identifier: "owned")
        }
    }

    @Test(arguments: Mutation.allCases)
    func malformedOwnedRequestsStayRejected(mutation: Mutation) {
        #expect(throws: DomainValidationError.invalidState("unexpected daily logging request")) {
            try NativeDailyLoggingNotificationCodec.pending([request(mutation: mutation)], identifier: "owned")
        }
    }

    enum Mutation: CaseIterable, Sendable, Equatable {
        case noncalendar, noTrigger, nonrepeating, languageType, unknownLanguage, extraInfo, title, body, badge
        case missingHour, missingMinute, unknownZone, zoneType, differentZone, year, month, day, weekday
    }

    private func request(language: AppLanguage = .english, mutation: Mutation? = nil) throws -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        switch language {
        case .english:
            content.title = "Daily logging"
            content.body = "Open Veyrandi to review today's records."
        case .russian:
            content.title = "Ежедневное напоминание"
            content.body = "Откройте Veyrandi, чтобы проверить сегодняшние записи."
        }
        content.userInfo = ["language": language.rawValue, "zone": "UTC"]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        var components = DateComponents()
        components.calendar = calendar; components.timeZone = calendar.timeZone
        components.hour = 20; components.minute = 0
        mutate(content, for: mutation)
        try mutate(&components, for: mutation)
        let trigger: UNNotificationTrigger?
        switch mutation {
        case .noncalendar: trigger = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: true)
        case .noTrigger: trigger = nil
        default: trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: mutation != .nonrepeating)
        }
        return UNNotificationRequest(identifier: "owned", content: content, trigger: trigger)
    }
    private func mutate(_ content: UNMutableNotificationContent, for mutation: Mutation?) {
        switch mutation {
        case .languageType: content.userInfo["language"] = 1
        case .unknownLanguage: content.userInfo["language"] = "unsupported"
        case .extraInfo: content.userInfo["unexpected"] = "extra"
        case .title: content.title = "Changed title"
        case .body: content.body = "Changed body"
        case .badge: content.badge = 1
        case .unknownZone: content.userInfo["zone"] = "Invalid/Zone"
        case .zoneType: content.userInfo["zone"] = 1
        default: break
        }
    }

    private func mutate(_ components: inout DateComponents, for mutation: Mutation?) throws {
        switch mutation {
        case .missingHour: components.hour = nil
        case .missingMinute: components.minute = nil
        case .differentZone:
            let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
            components.timeZone = zone
        case .year: components.year = 2026
        case .month: components.month = 10
        case .day: components.day = 16
        case .weekday: components.weekday = 5
        default: break
        }
    }

}
