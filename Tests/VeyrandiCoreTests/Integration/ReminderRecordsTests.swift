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
