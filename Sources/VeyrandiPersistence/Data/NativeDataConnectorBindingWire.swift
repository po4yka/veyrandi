import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeDataConnectorBindingWire: Codable {
    let connectionID: UUID
    let externalAccountID: String
    let source: LedgerWireReference
    let destination: LedgerWireReference
    let currency: String
    init(_ value: NativeDataConnectorBinding) {
        connectionID = value.connectionID; externalAccountID = value.externalAccountID
        source = .init(value.source); destination = .init(value.destination); currency = value.currency.code
    }
    func value() throws -> NativeDataConnectorBinding {
        try .init(
            connectionID: connectionID, externalAccountID: externalAccountID,
            source: source.value(), destination: destination.value(), currency: Currency(code: currency))
    }
}
