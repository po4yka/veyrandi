import Foundation
import Testing
import VeyrandiCore

@Suite("Reminder records")
struct ReminderRecordsTests {
    @Test("A day schedule accepts canonical time zones and rejects legacy abbreviations")
    func scheduleTimeZone() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let nine = try ReminderTimeOfDay(hour: 9, minute: 0)
        let space = SpaceID()
        for zone in ["America/New_York", "Europe/Berlin", "UTC"] {
            try ReminderSchedule.day(day, time: nine, timeZoneID: zone).require(spaceID: space)
        }
        for zone in ["EST", "PST", "IST", ""] {
            #expect(throws: DomainValidationError.invalidValue("reminder time zone"), "\(zone)") {
                try ReminderSchedule.day(day, time: nine, timeZoneID: zone).require(spaceID: space)
            }
        }
    }
}

@Suite("Reminder topic and target")
struct ReminderTopicTests {
    private func reminder(
        topic: ReminderTopic, target: EntityPointer, in space: SpaceID
    ) throws -> ReminderDefinition {
        try ReminderDefinition(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)), topic: topic,
            target: target,
            schedule: .day(
                FinancialDate(year: 2026, month: 10, day: 3), time: ReminderTimeOfDay(hour: 9, minute: 0),
                timeZoneID: "UTC"))
    }

    private func pointer<Entity: DomainEntity>(_ type: Entity.Type, in space: SpaceID) -> EntityPointer {
        EntityPointer(ScopedReference<Entity>(spaceID: space, id: .init()))
    }

    @Test("Each topic accepts exactly its own target types")
    func topicAcceptsItsTargets() throws {
        let space = SpaceID()
        let allowed: [ReminderTopic: [EntityPointer]] = [
            .obligation: [pointer(Obligation.self, in: space), pointer(Occurrence.self, in: space)],
            .subscription: [pointer(Subscription.self, in: space), pointer(SubscriptionTerms.self, in: space)],
            .plan: [
                pointer(PlannedSpending.self, in: space), pointer(Milestone.self, in: space),
                pointer(PaymentStage.self, in: space),
            ],
            .warranty: [pointer(OwnedItem.self, in: space), pointer(WarrantyTerms.self, in: space)],
        ]
        #expect(Set(allowed.keys) == Set(ReminderTopic.allCases))
        for (topic, targets) in allowed {
            for target in targets {
                #expect(try reminder(topic: topic, target: target, in: space).topic == topic)
            }
            for (other, foreign) in allowed where other != topic {
                for target in foreign {
                    #expect(throws: DomainValidationError.invalidValue("reminder target")) {
                        try reminder(topic: topic, target: target, in: space)
                    }
                }
            }
        }
    }

    @Test("Security and reminder records are never reminder targets")
    func nonSchedulableTargets() {
        let space = SpaceID()
        let targets = [
            pointer(KeyGrant.self, in: space), pointer(RecoveryDescriptor.self, in: space),
            pointer(ReminderDefinition.self, in: space), pointer(ReminderDelivery.self, in: space),
        ]
        for topic in ReminderTopic.allCases {
            for target in targets {
                #expect(throws: DomainValidationError.invalidValue("reminder target")) {
                    try reminder(topic: topic, target: target, in: space)
                }
            }
        }
    }

    @Test("A target in another space is a scope mismatch")
    func foreignSpaceTarget() {
        let target = pointer(Obligation.self, in: SpaceID())
        #expect(throws: DomainValidationError.scopeMismatch) {
            try reminder(topic: .obligation, target: target, in: SpaceID())
        }
    }
}

@Suite("Reminder delivery")
struct ReminderDeliveryTests {
    private let day: FinancialDate
    private let nine: ReminderTimeOfDay

    init() throws {
        day = try FinancialDate(year: 2026, month: 10, day: 3)
        nine = try ReminderTimeOfDay(hour: 9, minute: 0)
    }

    private var occurrence: ReminderOccurrence { .init(date: day, time: nine) }
    private let instant = Date(timeIntervalSince1970: 1_800_000_000)

    private func definition(in space: SpaceID, enabled: Bool = true) throws -> ReminderDefinition {
        try ReminderDefinition(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)), topic: .obligation,
            target: EntityPointer(ScopedReference<Obligation>(spaceID: space, id: .init())),
            schedule: .day(day, time: nine, timeZoneID: "UTC"), enabled: enabled)
    }

    private func delivery(
        of definition: ReminderDefinition, in space: SpaceID? = nil, state: ReminderDeliveryState = .scheduled
    ) throws -> ReminderDelivery {
        let space = space ?? definition.metadata.spaceID
        return try ReminderDelivery(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
            reminder: .init(spaceID: space, id: definition.id), occurrence: occurrence, state: state,
            deliveredAt: state == .notified ? instant : nil)
    }

    @Test("A delivery matches its own definition")
    func matchingDefinition() throws {
        let space = SpaceID()
        let reminder = try definition(in: space)
        try delivery(of: reminder).validate(definition: reminder)
    }

    @Test("A delivery for another definition or another space fails")
    func foreignDefinition() throws {
        let space = SpaceID()
        let reminder = try definition(in: space)
        let other = try definition(in: space)
        #expect(throws: DomainValidationError.missingReference("reminder definition")) {
            try delivery(of: other).validate(definition: reminder)
        }
        let otherSpace = SpaceID()
        let foreign = try ReminderDelivery(
            metadata: RecordMetadata(spaceID: otherSpace, createdAt: Date(timeIntervalSince1970: 0)),
            reminder: .init(spaceID: otherSpace, id: reminder.id), occurrence: occurrence, state: .scheduled)
        #expect(throws: DomainValidationError.scopeMismatch) { try foreign.validate(definition: reminder) }
    }

    @Test("A disabled definition allows only blocked deliveries")
    func disabledDefinition() throws {
        let space = SpaceID()
        let disabled = try definition(in: space, enabled: false)
        try delivery(of: disabled, state: .blocked).validate(definition: disabled)
        for state: ReminderDeliveryState in [.scheduled, .generated, .notified, .missed, .unknown] {
            #expect(throws: DomainValidationError.invalidState("reminder definition disabled"), "\(state)") {
                try delivery(of: disabled, state: state).validate(definition: disabled)
            }
        }
    }

    @Test("State transitions follow the allowed table")
    func transitionTable() {
        let all: [ReminderDeliveryState] = [.scheduled, .generated, .notified, .missed, .blocked, .unknown]
        let allowed: [ReminderDeliveryState: Set<ReminderDeliveryState>] = [
            .scheduled: [.generated, .notified, .missed, .blocked],
            .generated: [.notified, .missed, .blocked],
            .blocked: [.scheduled],
            .unknown: Set(all),
            .notified: [],
            .missed: [],
        ]
        for from in all {
            for target in all {
                #expect(
                    from.canTransition(to: target) == allowed[from, default: []].contains(target),
                    "\(from) to \(target)")
            }
        }
    }

    @Test("Advancing returns the new record or rejects a backward move")
    func advancing() throws {
        let space = SpaceID()
        let reminder = try definition(in: space)
        let scheduled = try delivery(of: reminder)
        let notified = try scheduled.advancing(to: .notified, deliveredAt: instant)
        #expect(notified.state == .notified && notified.deliveredAt == instant && notified.id == scheduled.id)
        #expect(notified.metadata.revision == (try scheduled.metadata.revision.advanced()))
        #expect(throws: DomainValidationError.invalidState("reminder delivery transition")) {
            try notified.advancing(to: .scheduled)
        }
        #expect(throws: DomainValidationError.invalidState("reminder delivery evidence")) {
            try scheduled.advancing(to: .notified)
        }
    }
}

@Suite("Reminder occurrence")
struct ReminderOccurrenceTests {
    private let day: FinancialDate

    init() throws { day = try FinancialDate(year: 2026, month: 10, day: 3) }

    @Test("A time of day has an hour from 0 to 23 and a minute from 0 to 59")
    func timeOfDayRange() throws {
        for (hour, minute) in [(0, 0), (9, 30), (23, 59)] {
            let time = try ReminderTimeOfDay(hour: hour, minute: minute)
            #expect(time.hour == hour && time.minute == minute)
        }
        for (hour, minute) in [(24, 0), (25, 0), (-1, 0), (0, 60), (12, -1)] {
            #expect(throws: DomainValidationError.invalidValue("reminder time of day"), "\(hour):\(minute)") {
                try ReminderTimeOfDay(hour: hour, minute: minute)
            }
        }
    }

    @Test("A delivery follows the day and time of a day schedule")
    func deliveryMatchesDaySchedule() throws {
        let space = SpaceID()
        let nine = try ReminderTimeOfDay(hour: 9, minute: 0)
        let reminder = try ReminderDefinition(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)), topic: .subscription,
            target: EntityPointer(ScopedReference<Subscription>(spaceID: space, id: .init())),
            schedule: .day(day, time: nine, timeZoneID: "Europe/Berlin"))
        func delivery(_ occurrence: ReminderOccurrence) throws -> ReminderDelivery {
            try ReminderDelivery(
                metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
                reminder: .init(spaceID: space, id: reminder.id),
                occurrence: occurrence, state: .scheduled)
        }
        try delivery(.init(date: day, time: nine)).validate(definition: reminder)
        let nextDay = try day.adding(days: 1)
        let later = try ReminderTimeOfDay(hour: 9, minute: 1)
        for wrong in [ReminderOccurrence(date: nextDay, time: nine), .init(date: day, time: later)] {
            #expect(throws: DomainValidationError.invalidValue("reminder occurrence")) {
                try delivery(wrong).validate(definition: reminder)
            }
        }
    }

    @Test("Deliveries of one occurrence share a key and other occurrences differ")
    func occurrenceKey() throws {
        let space = SpaceID()
        let nine = try ReminderTimeOfDay(hour: 9, minute: 0)
        let definition = ScopedReference<ReminderDefinition>(spaceID: space, id: .init())
        func delivery(
            _ reminder: ScopedReference<ReminderDefinition>, _ date: FinancialDate
        ) throws -> ReminderDelivery {
            try ReminderDelivery(
                metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)), reminder: reminder,
                occurrence: .init(date: date, time: nine), state: .scheduled)
        }
        let first = try delivery(definition, day)
        let duplicate = try delivery(definition, day)
        #expect(first.id != duplicate.id)
        #expect(first.occurrenceKey == duplicate.occurrenceKey)
        #expect(try first.occurrenceKey != delivery(definition, day.adding(days: 1)).occurrenceKey)
        #expect(try first.occurrenceKey != delivery(.init(spaceID: space, id: .init()), day).occurrenceKey)
    }
}
