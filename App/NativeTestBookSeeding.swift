#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPersistence

    extension NativeTestBook {
        static func requested(in arguments: [String] = ProcessInfo.processInfo.arguments) throws -> Self? {
            guard let index = arguments.firstIndex(of: argument) else { return nil }
            guard arguments.indices.contains(index + 1) else { throw DomainValidationError.invalidValue("test book") }
            return try JSONDecoder().decode(Self.self, from: Data(arguments[index + 1].utf8))
        }

        func seed(_ configuration: NativeStoreConfiguration) async throws {
            let registry = try await configuration.registry()
            guard let initial = try await registry.read().books.first(where: { $0.spaceID == configuration.spaceID })
            else { throw DomainValidationError.conflict }
            var designated = configuration
            designated.selectedBook = initial
            let ledger = try await designated.open().ledger
            let preferences = try await configuration.personServices().currency
            let reporting = try await preferences.read()
            _ = try await preferences.chooseReportingCurrency(
                try Currency(code: currency), expectedRevision: reporting.revision)
            var writer = Writer(
                ledger: ledger, spaceID: configuration.spaceID, deviceID: configuration.deviceID,
                read: try await ledger.read(spaceID: configuration.spaceID))
            for account in accounts { try await writer.add(account) }
            for category in categories { try await writer.add(category: category) }
            for record in records { try await writer.add(record) }
            for goal in goals { try await writer.add(goal) }
            for debt in debts { try await writer.add(debt) }
        }

        private struct Writer {
            let ledger: any LedgerRepository
            let spaceID: SpaceID
            let deviceID: UUID
            var read: FinancialEngineRead
            var units: [String: AccountUnit] = [:]
            var categories: [String: VeyrandiCore.Category] = [:]
            let instant = Date()

            mutating func add(_ account: Account) async throws {
                guard let type = AccountType(rawValue: account.type) else {
                    throw DomainValidationError.invalidValue("test book account type")
                }
                let setup = NativeAccountSetup()
                let terms = NativeAccountTerms(
                    name: account.name, type: type,
                    opening: try Money(account.opening, currency: try Currency(code: account.currency)),
                    date: try day(account.openedDaysAgo))
                try await commit(setup.command(terms, spaceID: spaceID, deviceID: deviceID, instant: instant))
                units[account.name] = read.ledger.units.first { $0.id == setup.unitID }
            }

            mutating func add(category name: String) async throws {
                let category = try VeyrandiCore.Category(
                    metadata: try RecordMetadata(spaceID: spaceID, createdAt: instant), name: name,
                    color: read.ledger.catalog.nextCategoryColor)
                try await commit(
                    NativeCatalogPreparation.prepare(
                        .category(category), read: read, deviceID: deviceID, at: instant, operationID: UUID()))
                categories[name] = category
            }

            mutating func add(_ record: Record) async throws {
                guard let kind = NativeEntryKind(rawValue: record.kind), let unit = units[record.account] else {
                    throw DomainValidationError.invalidValue("test book record")
                }
                var draft = NativeEntryDraft(
                    spaceID: spaceID, date: try day(record.daysAgo), kind: kind,
                    inputLocaleIdentifier: "en_US_POSIX")
                draft.source = .init(spaceID: spaceID, id: unit.id)
                draft.note = record.note
                if let name = record.category {
                    guard let category = categories[name] else {
                        throw DomainValidationError.invalidValue("test book record category")
                    }
                    draft.category = .init(spaceID: spaceID, id: category.id)
                }
                let prepared = try NativeEntryPreparation.prepare(
                    draft, amounts: .init(amount: try Money(record.amount, currency: unit.currency)), read: read,
                    deviceID: deviceID, instant: instant)
                try await commit(prepared.command)
            }

            mutating func add(_ goal: Goal) async throws {
                var input = NativeGoalInput(spaceID: spaceID)
                input.name = goal.name
                input.currency = try Currency(code: goal.currency)
                let prepared = try NativeGoalPreparation.prepare(
                    input, amount: try Money(goal.target, currency: try Currency(code: goal.currency)), read: read,
                    deviceID: deviceID, at: instant)
                try await commit(prepared.command)
            }

            mutating func add(_ debt: Debt) async throws {
                guard let direction = DebtDirection(rawValue: debt.direction) else {
                    throw DomainValidationError.invalidValue("test book debt direction")
                }
                let currency = try Currency(code: debt.currency)
                var input = NativeDebtInput(spaceID: spaceID, opened: try day(0))
                input.name = debt.name
                input.direction = direction
                input.currency = currency
                input.policy = .init(accrual: .interestFree)
                let prepared = try NativeDebtPreparation.prepare(
                    input, principal: try Money(debt.principal, currency: currency), read: read, deviceID: deviceID,
                    at: instant)
                try await commit(prepared.command)
            }

            private mutating func commit(_ command: LedgerCommand) async throws {
                read = try await ledger.commit(command, expectedBasis: read.basis, at: instant).read
            }

            private func day(_ daysAgo: Int) throws -> FinancialDate {
                let calendar = Calendar(identifier: .gregorian)
                guard let date = calendar.date(byAdding: .day, value: -daysAgo, to: instant) else {
                    throw DomainValidationError.invalidValue("test book date")
                }
                let parts = calendar.dateComponents([.year, .month, .day], from: date)
                guard let year = parts.year, let month = parts.month, let day = parts.day else {
                    throw DomainValidationError.invalidValue("test book date")
                }
                return try FinancialDate(year: year, month: month, day: day)
            }
        }
    }
#endif
