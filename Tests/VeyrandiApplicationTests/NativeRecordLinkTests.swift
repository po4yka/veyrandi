import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordLinkTests {
    private func refund(
        _ fixture: NativeRecordFixture, _ purchase: LedgerEvent, _ book: LedgerBook, _ amount: String,
        at instant: Date
    ) throws -> LedgerBook {
        let command = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.eur(amount), on: fixture.day, read: fixture.base.read(book),
            stamp: (fixture.device, instant))
        return try book.applying(command, at: instant).book
    }

    private func trash(
        _ fixture: NativeRecordFixture, _ events: [LedgerEvent], _ book: LedgerBook, at instant: Date
    ) throws -> LedgerBook {
        let command = try NativeRecordActions.trash(
            events.map(fixture.reference), book: book, deviceID: fixture.device, operationID: UUID(), at: instant)
        return try book.applying(command, at: instant).book
    }

    @Test func aRefundNamesItsPurchaseAndLimitsTheNextRefund() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60", category: fixture.food)
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        let linked = book.linkedRecords(of: purchase.id)
        #expect(linked.count == 1)
        #expect(linked.first?.content.annotations.refundLinks.first?.purchase?.id == purchase.components.first?.id)
        #expect(try NativePurchaseRefund.remaining(of: purchase, in: book) == fixture.eur("40"))
        #expect(throws: DomainValidationError.invalidValue("refund amount or date")) {
            try NativePurchaseRefund.prepare(
                of: purchase, amount: fixture.eur("40.01"), on: fixture.day, read: fixture.base.read(book),
                stamp: (fixture.device, fixture.later))
        }
        #expect(NativePurchaseRefund.canRefund(purchase))
        #expect(!NativePurchaseRefund.canRefund(try #require(linked.first)))
    }

    @Test func oneCreditCoversTwoPurchasesAndExposesOverRefund() throws {
        let fixture = try NativeRecordFixture()
        let first = try fixture.event(.expense, "15")
        let second = try fixture.event(.expense, "50")
        let book = try fixture.book([first, second])
        let day = fixture.day
        let allocations = try [(first, "20"), (second, "30")].map {
            try NativeRefundPurchaseAllocation(
                purchase: $0.0.id, received: fixture.eur($0.1), coveredAmount: fixture.eur($0.1), on: day)
        }
        let cmd = try NativePurchaseRefund.prepare(
            of: first, amount: fixture.eur("50"), on: day, read: fixture.base.read(book),
            stamp: (fixture.device, fixture.later), allocations: allocations)
        let result = try book.applying(cmd, at: fixture.later).book
        let record = try #require(result.events.last)
        #expect(record.movements.count == 1 && record.content.annotations.refundLinks.count == 2)
        #expect(result.linkedRecords(of: first.id) == [record] && result.linkedRecords(of: second.id) == [record])
        #expect(try NativePurchaseRefund.remaining(of: first, in: result) == fixture.eur("-5"))
        #expect(try NativePurchaseRefund.remaining(of: second, in: result) == fixture.eur("20"))
        #expect(try NativePurchaseRefund.overRefund(of: first, in: result) == fixture.eur("5"))
        #expect(try NativePurchaseRefund.overRefund(of: second, in: result) == nil)
        #expect(try NativePurchaseRefund.overRefund(of: first, in: book) == nil)
        #expect(try result.applying(cmd, at: fixture.later).replayed)
        let afterTrash = try trash(fixture, [first], result, at: fixture.later.addingTimeInterval(1))
        #expect(afterTrash.events.last?.metadata.state == .active)
        let expired = try afterTrash.purgingExpiredTrash(at: fixture.later.addingTimeInterval(32 * 86_400))
        #expect(expired.events.last?.content.annotations.refundLinks.count == 1)
        #expect(expired.execution.purgedOperationIDs.contains(cmd.identity.operationID))
        #expect(!expired.journal.contains { $0.command.identity.operationID == cmd.identity.operationID })
        #expect(
            try LedgerRestore.rebuild(expired, destination: .init()).book.events.last?.content.annotations.refundLinks
                .count == 1)
        #expect(try NativePurchaseRefund.remaining(of: second, in: expired) == fixture.eur("20"))
        #expect(throws: DomainValidationError.outOfRange("refund allocations")) {
            try NativePurchaseRefund.prepare(
                of: first, amount: fixture.eur("45"), on: day, read: fixture.base.read(book),
                stamp: (fixture.device, fixture.later), allocations: allocations)
        }
        let restored = try LedgerRestore.rebuild(result, destination: .init())
        #expect(restored.book.events.last?.content.annotations.refundLinks.count == 2)
        #expect(
            restored.book.events.last?.content.annotations.refundLinks.first?.refund.spaceID == restored.book.spaceID)
    }

    @Test func editingAPurchaseCannotGoBelowItsRefunds() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "100")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "80", at: fixture.later)
        func edit(_ amount: String) throws {
            _ = try NativeEntryPreparation.prepare(
                NativeEntryDraft.editing(purchase, book: book), amounts: .init(amount: fixture.eur(amount)),
                read: fixture.base.read(book), deviceID: fixture.device, instant: fixture.later.addingTimeInterval(1))
        }
        #expect(throws: DomainValidationError.invalidValue("refund amount or date")) { try edit("79.99") }
        try edit("80")
    }

    @Test func aForeignPurchaseRefundMovesTheCreditedAmount() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted", date: fixture.day))
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .usd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur("-50"))
        let purchase = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [rate])))
        let book = try fixture.book([purchase])
        #expect(NativePurchaseRefund.canRefund(purchase))
        func prepare(_ amount: String, credited: Money?) throws -> LedgerCommand {
            try NativePurchaseRefund.prepare(
                of: purchase, amount: Money(amount, currency: .usd), credited: credited, on: fixture.day,
                read: fixture.base.read(book), stamp: (fixture.device, fixture.later))
        }
        let command = try prepare("40", credited: fixture.eur("19.37"))
        guard case .event(let refund) = try #require(command.operations.first) else {
            throw DomainValidationError.invalidState("event")
        }
        #expect(refund.components.map(\.amount) == [try Money("40", currency: .usd)])
        #expect(refund.movements.map(\.amount) == [try fixture.eur("19.37")])
        #expect(refund.content.conversionRates.map(\.pair) == [rate.pair])
        let accepted = try book.applying(command, at: fixture.later).book
        #expect(try fixture.balance(fixture.base.sourceUnit, in: accepted) == fixture.eur("469.37"))
        #expect(try NativePurchaseRefund.remaining(of: purchase, in: accepted) == Money("60", currency: .usd))
        #expect(
            try NativePurchaseRefund.rateDifference(
                of: purchase, amount: Money("40", currency: .usd), credited: fixture.eur("19.37"), in: book)
                == fixture.eur("-0.63"))
        #expect(throws: DomainValidationError.self) { try prepare("40", credited: nil) }
        #expect(throws: DomainValidationError.self) { try prepare("40", credited: Money("20", currency: .usd)) }
        #expect(throws: DomainValidationError.self) { try prepare("40", credited: fixture.eur("0")) }
    }

    @Test func aRefundOfASplitPurchaseTakesTheSameShares() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: fixture.eur("100"))
        let part = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: part, unit: fixture.base.sourceUnit, amount: fixture.eur("-100"))
        let food = try ClassificationSplit(
            metadata: metadata, component: part, amount: fixture.eur("60"), category: fixture.reference(fixture.food))
        let home = try ClassificationSplit(
            metadata: metadata, component: part, amount: fixture.eur("30"), category: fixture.reference(fixture.home))
        let open = try ClassificationSplit(
            metadata: metadata, component: part, amount: fixture.eur("10"), category: nil)
        let purchase = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(components: [component], movements: [movement], classifications: [food, home, open]))
        let book = try refund(fixture, purchase, fixture.book([purchase]), "33.33", at: fixture.later)
        let linked = try #require(book.linkedRecords(of: purchase.id).first)
        let amounts = try [fixture.eur("20"), fixture.eur("10"), fixture.eur("3.33")]
        #expect(linked.content.classifications.map(\.amount) == amounts)
        let categories = [fixture.reference(fixture.food), fixture.reference(fixture.home), nil]
        #expect(linked.content.classifications.map(\.category) == categories)
        let shares = try NativePurchaseRefund.shares(
            of: purchase, amount: fixture.eur("0.01"), in: fixture.book([purchase])
        ).map(\.part)
        #expect(shares.map(\.amount) == [try fixture.eur("0.01")])
        #expect(shares.map(\.category) == [fixture.reference(fixture.food)])
        let chosen = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.eur("10"),
            parts: [.init(amount: fixture.eur("10"), category: fixture.reference(fixture.home))], on: fixture.day,
            read: fixture.base.read(book), stamp: (fixture.device, fixture.later.addingTimeInterval(1)))
        guard case .event(let edited) = try #require(chosen.operations.first) else {
            throw DomainValidationError.invalidState("event")
        }
        #expect(edited.content.classifications.map(\.category) == [fixture.reference(fixture.home)])
    }

    @Test func aLargeForeignRefundKeepsTheCreditedAmountExactly() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let vnd = try Currency(code: "VND", minorUnits: 0)
        let rate = try ExchangeRateBasis(
            pair: .init(source: vnd, destination: .eur), rate: ExactDecimal("0.000036"),
            provenance: .init(source: "Accepted", date: fixture.day))
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("20000000000", currency: vnd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur("-720000"))
        let purchase = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [rate])))
        let book = try fixture.book([purchase])
        let command = try NativePurchaseRefund.prepare(
            of: purchase, amount: Money("20000000000", currency: vnd), credited: fixture.eur("720000.01"),
            on: fixture.day, read: fixture.base.read(book), stamp: (fixture.device, fixture.later))
        guard case .event(let refund) = try #require(command.operations.first) else {
            throw DomainValidationError.invalidState("event")
        }
        #expect(refund.movements.map(\.amount) == [try fixture.eur("720000.01")])
        _ = try book.applying(command, at: fixture.later)
    }

    @Test func twoOneCentRefundsMatchTheReviewedPurchaseCategories() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: fixture.eur("0.02"))
        let part = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: part, unit: fixture.base.sourceUnit, amount: fixture.eur("-0.02"))
        let food = try ClassificationSplit(
            metadata: metadata, component: part, amount: fixture.eur("0.01"), category: fixture.reference(fixture.food))
        let home = try ClassificationSplit(
            metadata: metadata, component: part, amount: fixture.eur("0.01"), category: fixture.reference(fixture.home))
        let purchase = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(components: [component], movements: [movement], classifications: [food, home]))
        var book = try fixture.book([purchase])
        let cent = try fixture.eur("0.01")
        for step in 0..<2 {
            let preview = try NativePurchaseRefund.shares(of: purchase, amount: cent, in: book)
            let displayed = try #require(preview.first)
            let reviewed = try NativePurchaseRefund.shares(
                of: purchase, amount: cent, in: book, categories: [displayed.id: displayed.part.category?.id])
            let instant = fixture.later.addingTimeInterval(Double(step))
            let command = try NativePurchaseRefund.prepare(
                of: purchase, amount: cent, parts: reviewed.map(\.part), on: fixture.day,
                read: fixture.base.read(book), stamp: (fixture.device, instant))
            book = try book.applying(command, at: instant).book
        }
        let refunds = book.linkedRecords(of: purchase.id).flatMap(\.content.classifications)
        for category in [fixture.food.id, fixture.home.id] {
            let total = try refunds.filter { $0.category?.id == category }
                .reduce(fixture.eur("0")) { try $0.adding($1.amount) }
            #expect(total == cent)
        }
    }

    @Test func trashMovesLinkedRefundsAndRestoreBringsThemBack() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: book) == fixture.eur("460"))
        let removed = try trash(fixture, [purchase], book, at: fixture.later.addingTimeInterval(1))
        #expect(removed.trash.count == 1)
        #expect(removed.trash.first?.priorEvents.count == 2)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: removed) == fixture.eur("500"))
        let group = try #require(removed.trash.first).group
        let instant = fixture.later.addingTimeInterval(2)
        let restore = try NativeRecordActions.restore(
            .init(spaceID: fixture.space, id: group.id), book: removed, deviceID: fixture.device,
            operationID: UUID(), at: instant)
        let restored = try removed.applying(restore, at: instant).book
        #expect(try fixture.balance(fixture.base.sourceUnit, in: restored) == fixture.eur("460"))
        #expect(restored.linkedRecords(of: purchase.id).count == 1)
    }

    @Test func aTrashedRefundAllowsADateCorrectionButCannotRestoreBeforeItsPurchase() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "10")
        let book = try fixture.book([purchase])
        let refund = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.eur("4"), on: fixture.day.adding(days: 1),
            read: fixture.base.read(book), stamp: (fixture.device, fixture.later))
        let active = try book.applying(refund, at: fixture.later).book
        let linked = try #require(active.linkedRecords(of: purchase.id).first)
        let trashed = try trash(fixture, [linked], active, at: fixture.later.addingTimeInterval(1))
        var draft = try NativeEntryDraft.editing(purchase, book: trashed)
        draft.date = try fixture.day.adding(days: 2)
        let edited = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: fixture.eur("10")), read: fixture.base.read(trashed),
            deviceID: fixture.device, instant: fixture.later.addingTimeInterval(2))
        let changed = try trashed.applying(edited.command, at: fixture.later.addingTimeInterval(2)).book
        #expect(changed.events.first { $0.id == purchase.id }?.dates.financialDate == draft.date)
        let group = try #require(changed.trash.first).group
        #expect(throws: DomainValidationError.invalidValue("refund date")) {
            try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: group.id), book: changed, deviceID: fixture.device,
                operationID: UUID(), at: fixture.later.addingTimeInterval(3))
        }
    }

    @Test func aRefundCannotReturnWithoutItsPurchase() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        let child = try #require(book.linkedRecords(of: purchase.id).first)
        let first = try trash(fixture, [child], book, at: fixture.later.addingTimeInterval(1))
        #expect(try fixture.balance(fixture.base.sourceUnit, in: first) == fixture.eur("440"))
        #expect(first.trash.count == 1)
        let refundGroup = try #require(first.trash.first).group
        let second = try trash(fixture, [purchase], first, at: fixture.later.addingTimeInterval(2))
        #expect(second.trash.count == 2)
        #expect(second.trash.allSatisfy { $0.priorEvents.count == 1 })
        #expect(throws: DomainValidationError.invalidState("linked record source")) {
            try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: refundGroup.id), book: second, deviceID: fixture.device,
                operationID: UUID(), at: fixture.later.addingTimeInterval(3))
        }
    }

    @Test func anOpenReturnReminderEndsWithALinkedRefund() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        var decisions = NativePurchaseBook()
        try NativePurchaseReviews.setReturnBy(fixture.day.adding(days: 5), for: purchase, in: &decisions)
        #expect(try NativePurchaseReviews.returnReminders(ledger: book, book: decisions, today: fixture.day).isEmpty)
    }

    @Test func metadataCorrectionKeepsTheLink() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try refund(fixture, purchase, fixture.book([purchase]), "20", at: fixture.later)
        let child = try #require(book.linkedRecords(of: purchase.id).first)
        var input = NativeRecordMetadataInput(
            original: child, component: .init(spaceID: fixture.space, id: try #require(child.components.first).id))
        input.note = "Returned in store"
        let instant = fixture.later.addingTimeInterval(1)
        let command = try NativeRecordMetadataPreparation.prepare(
            input, book: book, deviceID: fixture.device, at: instant)
        let after = try book.applying(command, at: instant).book
        #expect(after.linkedRecords(of: purchase.id).first?.content.note == "Returned in store")
    }
}
