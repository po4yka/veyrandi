import Testing
import UserNotifications

@testable import VeyrandiIntegrations

struct NativePendingReminderTests {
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
