import VeyrandiCore

enum NativeRecordChecks {
    static func unique<ID: Hashable>(_ ids: [ID]) throws {
        guard Set(ids).count == ids.count else { throw DomainValidationError.duplicateIdentity }
    }

    static func name(_ text: String) throws {
        guard DomainText.label(text, maximumLength: 80) == text else {
            throw DomainValidationError.invalidValue("life name")
        }
    }

    static func text(_ text: String?, maximumLength: Int) throws {
        guard let text else { return }
        guard text.count <= maximumLength else { throw DomainValidationError.invalidValue("life text") }
    }

    static func notNegative(_ money: Money) throws {
        guard !money.isNegative else { throw DomainValidationError.invalidValue("negative life amount") }
    }
}
