import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeRecordCSVTests {
    @Test("CSV export checks the current role when it prepares the records")
    func exportRowsCheckCurrentRole() async throws {
        let records = try NativeSyncRecords()
        let owner = try SharingDevice(
            space: records.space, cloud: NativeSharingTestCloud(zone: NativeSyncTestCloud()), contact: nil)
        defer { owner.remove() }
        try await owner.commit(records.setup, at: records.start)
        try await owner.commit([.event(try records.expense("10"))], at: records.start.addingTimeInterval(60))
        let spaceID = records.space, day = records.day
        let read = try await owner.ledger.read(spaceID: spaceID)
        let request = NativeRecordExport(
            basis: read.basis, access: owner.access, now: { NativeSyncRecords.clock }, current: { read })
        func rows() async throws -> [NativePersonalAPIRecord] {
            try await request.prepare { NativePersonalAPIRecords.rows(in: $0, from: day, through: day) }
        }
        #expect(try await rows().map(\.amount) == ["-10"])
        for role in [NativeSpaceRole.owner, .editor, .viewer] {
            try owner.access.save(.init(spaceID: spaceID, role: role, issuedAt: records.start))
            if role == .owner {
                #expect(try await rows().map(\.amount) == ["-10"])
            } else {
                await #expect(throws: NativeSpaceAccessError.notAllowed) { try await rows() }
            }
        }
        let file = owner.directory.appending(path: "space-access/\(records.space.rawValue.uuidString).json")
        let directory = file.deletingLastPathComponent().path
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: directory)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory) }
        await #expect(throws: NativeSpaceAccessError.accessUnknown) { try await rows() }
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory)
        try Data("invalid".utf8).write(to: file)
        await #expect(throws: NativeSpaceAccessError.accessUnknown) { try await rows() }
    }

    @Test func changingRightsDuringRenderingOrSwitchingBooksCannotReleaseBytes() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let read = try #require(fixture.archive.books.first?.source)
        let access = NativeSpaceAccessDisk(root: fixture.root)
        let spaceID = read.basis.spaceID
        let request = NativeRecordExport(basis: read.basis, access: access, now: Date.init) { read }
        try access.save(.init(spaceID: spaceID, role: .owner, issuedAt: Date()))
        await #expect(throws: NativeSpaceAccessError.notAllowed) {
            try await request.prepare { book in
                let csv = try NativeRecordCSV.encode(book.events.map(\.id), book: book)
                try access.save(.init(spaceID: spaceID, role: .viewer, issuedAt: Date()))
                return csv.data
            }
        }
        try access.save(.init(spaceID: spaceID, role: .owner, issuedAt: Date()))
        let another = try await DataDeliveryFixture.make()
        defer { another.dispose() }
        let other = try #require(another.archive.books.first?.source)
        let changed = NativeRecordExport(basis: read.basis, access: access, now: Date.init) { other }
        await #expect(throws: DomainValidationError.conflict) {
            try await changed.prepare { book in try NativeRecordCSV.encode(book.events.map(\.id), book: book).data }
        }
    }

    @Test func actualRecordProjectionKeepsExactMoneyAndNeutralizesAdverseText() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let initial = try #require(fixture.archive.books.first?.source)
        let owner = try LocalIdentity(id: initial.basis.principal, displayName: "Synthetic delivery owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: fixture.root.appending(path: "ledger.sqlite"),
            spaceID: initial.basis.spaceID, localOwner: owner, clock: Date.init)
        let metadata = try RecordMetadata(spaceID: initial.basis.spaceID, createdAt: Date(timeIntervalSince1970: 200))
        let account = try Account(metadata: metadata, name: " \t=HYPERLINK(\"synthetic\")", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: initial.basis.spaceID, id: account.id), currency: .usd)
        let day = try FinancialDate(year: 2026, month: 10, day: 14)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("9007199254740993.01", currency: .usd), date: day)
        let counterparty = try Counterparty(metadata: metadata, name: "@synthetic, \"quoted\"")
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("12.50", currency: .eur),
            counterparty: .init(spaceID: initial.basis.spaceID, id: counterparty.id))
        let existingUnit = try #require(initial.ledger.units.first)
        let movement = try AccountMovement(
            metadata: metadata,
            component: .init(spaceID: initial.basis.spaceID, id: component.id), unit: existingUnit,
            amount: Money("-12.50", currency: .eur))
        let note = "\n\t+synthetic, \"note\"\nsecond line"
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: metadata.createdAt),
            content: .init(components: [component], movements: [movement], annotations: .init(note: note)))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic CSV records"),
            operations: [
                .account(account), .unit(unit), .opening(opening), .counterparty(counterparty), .event(event),
            ], authorDeviceID: UUID())
        _ = try await repository.commit(command, expectedBasis: initial.basis, at: metadata.createdAt)
        let actual = try await repository.read(spaceID: initial.basis.spaceID)
        let snapshot = try NativeDataBookSnapshot(
            source: actual,
            connectors: .init(basis: actual.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: actual))))
        let archive = try NativeDataArchive(
            capturedAt: metadata.createdAt, books: [snapshot],
            preferences: fixture.archive.preferences, evidence: .init(protectedRestores: [], deliveryHistory: []))
        let text = try #require(String(data: NativeRecordCSVEncoder().encode(archive), encoding: .utf8))
        let rows = try CSVProjectionRows.read(text)
        #expect(rows.count == 4 && rows.allSatisfy { $0.count == 25 })
        let eventRow = try #require(rows.first { $0[2] == event.id.rawValue.uuidString })
        #expect(eventRow[8] == "12.5" && eventRow[14] == "-12.5")
        #expect(eventRow[9] == "EUR" && eventRow[15] == "EUR" && eventRow[4] == "2026-10-14")
        #expect(eventRow[17] == "[text] " + counterparty.name && eventRow[18] == "[text] " + note)
        let openingRow = try #require(rows.first { $0[2] == opening.id.rawValue.uuidString })
        #expect(openingRow[14] == "9007199254740993.01" && openingRow[15] == "USD")
        #expect(openingRow[13] == "[text] " + account.name)
        #expect(eventRow[10] == movement.id.rawValue.uuidString)
        #expect(try await repository.read(spaceID: initial.basis.spaceID) == actual)
    }

    @Test(arguments: [false, true])
    func settingsCSVKeepsTwoAllocationsAndCountsTheComponentOnce(twoDebits: Bool) async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let initial = try #require(fixture.archive.books.first?.source)
        let space = initial.basis.spaceID
        let owner = try LocalIdentity(id: initial.basis.principal, displayName: "Synthetic delivery owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: fixture.root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner, clock: Date.init
        )
        let opening = try #require(initial.ledger.openings.first)
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 200))
        let food = try VeyrandiCore.Category(metadata: metadata, name: "Food", applicability: .expense, color: .eating)
        let home = try VeyrandiCore.Category(metadata: metadata, name: "Home", applicability: .expense, color: .housing)
        let expense = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur))
        let component = ScopedReference<EventComponent>(spaceID: space, id: expense.id)
        let unit = try #require(initial.ledger.units.first)
        let debits = twoDebits ? ["-50", "-50"] : ["-100"]
        let movements = try debits.map {
            try AccountMovement(metadata: metadata, component: component, unit: unit, amount: Money($0, currency: .eur))
        }
        let parts = [
            try ClassificationSplit(
                metadata: metadata, component: component, amount: Money("60", currency: .eur),
                category: .init(spaceID: space, id: food.id), note: "=SUM(A1)"),
            try ClassificationSplit(
                metadata: metadata, component: component, amount: Money("40", currency: .eur),
                category: .init(spaceID: space, id: home.id)),
        ]
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: opening.date, recordedAt: metadata.createdAt),
            content: .init(components: [expense], movements: movements, classifications: parts))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic split expense"),
            operations: [.category(food), .category(home), .event(event)], authorDeviceID: UUID())
        let read = try await repository.commit(command, expectedBasis: initial.basis, at: metadata.createdAt).read
        let snapshot = try NativeDataBookSnapshot(
            source: read, connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: read))))
        let archive = try NativeDataArchive(
            capturedAt: metadata.createdAt, books: [snapshot], preferences: fixture.archive.preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: []))
        let prepared = try fixture.preparation.prepare(archive, format: .recordCSV)
        let text = try #require(String(data: prepared.payload.bytes, encoding: .utf8))
        let rows = try CSVProjectionRows.read(text).dropFirst()
        try #require(rows.count == (twoDebits ? 5 : 4) && rows.allSatisfy { $0.count == 25 })
        if twoDebits {
            #expect(rows.map { $0[3] } == ["opening", "movement", "movement", "classification", "classification"])
            #expect(rows.map { $0[14] } == ["100.25", "-50", "-50", "", ""])
            #expect(rows.map { $0[8] } == ["", "100", "", "", ""])
            #expect(rows.map { $0[9] } == ["", "EUR", "", "", ""])
        } else {
            #expect(rows.map { $0[3] } == ["opening", "movement", "classification", "classification"])
            #expect(rows.map { $0[14] } == ["100.25", "-100", "", ""])
            #expect(rows.map { $0[8] } == ["", "100", "", ""])
            #expect(rows.map { $0[9] } == ["", "EUR", "", ""])
        }
        #expect(
            rows.dropFirst().allSatisfy {
                $0[2] == event.id.rawValue.uuidString && $0[6] == expense.id.rawValue.uuidString
            })
        let allocations = rows.suffix(2)
        #expect(allocations.map { $0[19] } == parts.map { $0.id.rawValue.uuidString })
        #expect(allocations.map { $0[20] } == [food.id.rawValue.uuidString, home.id.rawValue.uuidString])
        #expect(allocations.map { $0[21] } == ["[text] Food", "[text] Home"])
        #expect(allocations.map { $0[22] } == ["60", "40"])
        #expect(allocations.map { $0[23] } == ["EUR", "EUR"])
        #expect(allocations.map { $0[24] } == ["[text] =SUM(A1)", ""])
    }

    @Test func emptyAcceptedBookHasAnExplicitHeaderWithoutInventedRecords() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let space = SpaceID(), owner = try LocalIdentity(displayName: "Synthetic empty export")
        let repository = try SwiftDataLedgerRepository(
            storeURL: fixture.root.appending(path: "empty.sqlite"),
            spaceID: space, localOwner: owner, clock: Date.init)
        let read = try await repository.read(spaceID: space)
        let book = try NativeDataBookSnapshot(
            source: read,
            connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: read))))
        let archive = try NativeDataArchive(
            capturedAt: Date(timeIntervalSince1970: 400), books: [book],
            preferences: fixture.archive.preferences, evidence: .init(protectedRestores: [], deliveryHistory: []))
        let bytes = try NativeRecordCSVEncoder().encode(archive)
        #expect(bytes.starts(with: [0xEF, 0xBB, 0xBF]))
        let text = try #require(String(data: bytes.dropFirst(3), encoding: .utf8))
        let rows = try CSVProjectionRows.read(text)
        #expect(rows.count == 1 && rows[0].count == 25)
        #expect(rows[0][0] == "space_id" && rows[0][18] == "note")
        #expect(
            Array(rows[0].suffix(6)) == [
                "allocation_id", "category_id", "category_name", "allocation_amount", "allocation_currency",
                "allocation_note",
            ])
    }
}

private enum CSVProjectionRows {
    enum Failure: Error { case malformed }
    static func read(_ value: String) throws -> [[String]] {
        let characters = Array(value.unicodeScalars)
        var rows: [[String]] = [], row: [String] = [], field = "", quoted = false, index = 0
        while index < characters.count {
            let character = characters[index]
            if character == "\"" {
                if quoted, index + 1 < characters.count, characters[index + 1] == "\"" {
                    field.append("\""); index += 1
                } else {
                    quoted.toggle()
                }
            } else if !quoted, character == "," {
                row.append(field); field = ""
            } else if !quoted, character == "\r", index + 1 < characters.count, characters[index + 1] == "\n" {
                row.append(field); rows.append(row); row = []; field = ""; index += 1
            } else {
                field.unicodeScalars.append(character)
            }
            index += 1
        }
        guard !quoted, field.isEmpty, row.isEmpty else { throw Failure.malformed }
        return rows
    }
}
