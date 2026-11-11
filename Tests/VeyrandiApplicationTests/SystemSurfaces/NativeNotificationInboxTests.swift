import Foundation
import Testing
import VeyrandiApplication

/// An inbox row names the kind of its notification with a glyph (DESIGN.md section 12).
struct NativeNotificationInboxTests {
    @Test func eachOwnedRequestHasItsKind() {
        #expect(NativeInboxEntry.Kind(identifier: "dev.po4yka.veyrandi.upcoming-due.due.x") == .due)
        #expect(NativeInboxEntry.Kind(identifier: "dev.po4yka.veyrandi.budget-warning.warn.y") == .budget)
        #expect(NativeInboxEntry.Kind(identifier: "dev.po4yka.veyrandi.daily-logging") == .logging)
        #expect(NativeInboxEntry.Kind(identifier: "dev.po4yka.veyrandi.daily-logging.z") == .logging)
        #expect(NativeInboxEntry.Kind(identifier: "dev.po4yka.veyrandi.purchase.a") == .purchase)
        #expect(NativeInboxEntry.Kind(identifier: "dev.po4yka.veyrandi.warranty.b") == .purchase)
        #expect(NativeInboxEntry.Kind(identifier: "other") == nil)
        #expect(NativeInboxEntry.Kind(identifier: "dev.po4yka.veyrandi.daily-loggingx") == nil)
    }

    @Test func entriesShowTheNewestFirst() {
        let old = NativeInboxEntry(
            id: "a", kind: .due, title: "Rent", body: "", date: Date(timeIntervalSince1970: 1), link: nil)
        let new = NativeInboxEntry(
            id: "b", kind: .budget, title: "Food", body: "", date: Date(timeIntervalSince1970: 2), link: nil)
        #expect(NativeInboxEntry.ordered([old, new]).map(\.id) == ["b", "a"])
    }
}
