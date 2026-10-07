import Foundation
import Testing
import VeyrandiCore

@Suite("Reminder records")
struct ReminderRecordsTests {
    @Test("A day schedule accepts canonical time zones and rejects legacy abbreviations")
    func scheduleTimeZone() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let space = SpaceID()
        for zone in ["America/New_York", "Europe/Berlin", "UTC"] {
            try ReminderSchedule.day(day, timeZoneID: zone).require(spaceID: space)
        }
        for zone in ["EST", "PST", "IST", ""] {
            #expect(throws: DomainValidationError.invalidValue("reminder time zone"), "\(zone)") {
                try ReminderSchedule.day(day, timeZoneID: zone).require(spaceID: space)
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
            metadata: RecordMetadata(spaceID: space), topic: topic, target: target,
            schedule: .day(FinancialDate(year: 2026, month: 10, day: 3), timeZoneID: "UTC"))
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
    private let day = try! FinancialDate(year: 2026, month: 10, day: 3)
    private let instant = Date(timeIntervalSince1970: 1_800_000_000)

    private func definition(in space: SpaceID, enabled: Bool = true) throws -> ReminderDefinition {
        try ReminderDefinition(
            metadata: RecordMetadata(spaceID: space), topic: .obligation,
            target: EntityPointer(ScopedReference<Obligation>(spaceID: space, id: .init())),
            schedule: .day(day, timeZoneID: "UTC"), enabled: enabled)
    }

    private func delivery(
        of definition: ReminderDefinition, in space: SpaceID? = nil, state: ReminderDeliveryState = .scheduled
    ) throws -> ReminderDelivery {
        let space = space ?? definition.metadata.spaceID
        return try ReminderDelivery(
            metadata: RecordMetadata(spaceID: space),
            reminder: .init(spaceID: space, id: definition.id), state: state,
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
            metadata: RecordMetadata(spaceID: otherSpace),
            reminder: .init(spaceID: otherSpace, id: reminder.id), state: .scheduled)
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
            for to in all {
                #expect(from.canTransition(to: to) == allowed[from]!.contains(to), "\(from) to \(to)")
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
