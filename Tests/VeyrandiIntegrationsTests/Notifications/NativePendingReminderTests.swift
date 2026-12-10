import Synchronization
import Testing
import UserNotifications
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

struct NativePendingReminderTests {
    @Test(arguments: [true, false])
    func purchaseRemindersRespectNamespacedDueSlotsAndRevokedPermission(permitted: Bool) async throws {
        struct Entry: Sendable {
            let identifier: String
            let link: String?
        }
        let namespace = UUID()
        let due = NativeUpcomingDueNotificationCodec.prefix(namespace: namespace)
        let purchase = UserNotificationsPurchaseReminderCenter.prefix
        let others = (0..<40).map { due + "due.\($0)" }
        let pending = Mutex((others + [purchase + "obsolete"]).map { Entry(identifier: $0, link: nil) })
        let store = NativePendingReminders.Store(
            pending: {
                pending.withLock { $0 }.map {
                    UNNotificationRequest(
                        identifier: $0.identifier, content: UNMutableNotificationContent(), trigger: nil)
                }
            },
            canSchedule: { permitted },
            remove: { ids in pending.withLock { $0.removeAll { ids.contains($0.identifier) } } },
            add: { request in
                let entry = Entry(identifier: request.identifier, link: request.content.userInfo["link"] as? String)
                pending.withLock { $0.append(entry) }
            })
        let center = UserNotificationsPurchaseReminderCenter(
            locale: Locale(identifier: "en_US"), timeZone: .gmt, store: store)
        let today = try #require(try DomainTimeZone.day(of: Date(), in: .gmt))
        let link = SystemSurfaceLink.purchaseReview(spaceID: UUID(), eventID: UUID())
        let plans = try (1...20).reversed().map { offset in
            NativePurchaseReminderRequest(
                id: "\(offset)", day: try today.adding(days: offset), kind: .review, link: link)
        }

        #expect(await center.replace(plans) == permitted)
        let actual = pending.withLock { $0 }
        #expect(actual.filter { $0.identifier.hasPrefix(due) }.map(\.identifier) == others)
        let purchases = actual.filter { $0.identifier.hasPrefix(purchase) }
        #expect(purchases.map(\.identifier) == (permitted ? (1...14).map { purchase + "\($0)" } : []))
        #expect(purchases.allSatisfy { $0.link == link.url.absoluteString })
    }

    @Test func aPartialReplacementPreservesUnchangedRequestsAndRetriesOnlyMissingChanges() async {
        struct Refused: Error {}
        func request(_ id: String, hour: Int = 9) -> UNNotificationRequest {
            let content = UNMutableNotificationContent()
            content.title = "Reminder"
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour), repeats: false)
            return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        }
        let kept = request("kept"), old = request("changed"), obsolete = request("obsolete")
        let changed = request("changed", hour: 11), new = request("new")
        let desired = [request("kept"), new, changed]
        var pending = [kept.identifier: kept, old.identifier: old, obsolete.identifier: obsolete]
        let otherCenters = NativeNotificationBudget.systemLimit - pending.count
        var added: [String] = []
        func add(_ value: UNNotificationRequest, refuseChange: Bool = false) throws {
            added.append(value.identifier)
            guard
                pending[value.identifier] != nil || otherCenters + pending.count < NativeNotificationBudget.systemLimit
            else { throw Refused() }
            if refuseChange && value.identifier == changed.identifier { throw Refused() }
            pending[value.identifier] = value
        }
        let accepted = await NativePendingReminders.reconcile(desired, owned: Array(pending.values)) { ids in
            #expect(ids == [obsolete.identifier])
            for id in ids { pending.removeValue(forKey: id) }
        } add: { value in
            try add(value, refuseChange: true)
        }
        #expect(!accepted)
        #expect(added == ["new", "changed"])
        #expect(pending == [kept.identifier: kept, old.identifier: old, new.identifier: new])
        added.removeAll()
        let retried = await NativePendingReminders.reconcile(desired, owned: Array(pending.values)) { _ in
            Issue.record("The retry must keep every pending request.")
        } add: { value in
            try add(value)
        }
        #expect(retried)
        #expect(added == ["changed"])
        #expect(pending == [kept.identifier: kept, changed.identifier: changed, new.identifier: new])
    }
}
