import CryptoKit
import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

struct LedgerTransferDecision: Codable, Equatable {
    struct Side: Codable, Equatable {
        let space: UUID
        let event: UUID
        let command: UUID
        let amount: String
        let currency: String
        let authority: UInt64
        init(_ side: TransferSide) {
            space = side.event.spaceID.rawValue; event = side.event.id.rawValue; command = side.command.id.rawValue
            amount = side.amount.amount.canonicalString; currency = side.amount.currency.code
            authority = side.accessRevision.rawValue
        }
    }

    let correlation: UUID
    var source: Side?
    var destination: Side?
    var conversion: Data?
    let outgoingDigest: Data
    let incomingDigest: Data

    init(_ transfer: NativeBookTransfer) throws {
        correlation = transfer.correlation.id.rawValue
        source = .init(transfer.correlation.source)
        destination = .init(transfer.correlation.destination)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        conversion = try transfer.correlation.terms.conversionBasis.map { try encoder.encode(LedgerWireRate($0)) }
        outgoingDigest = try Self.digest(transfer.outgoing.command)
        incomingDigest = try Self.digest(transfer.incoming.command)
    }

    static func retire(_ space: SpaceID, in root: URL) throws {
        let directory = root.appending(path: "book-transfers", directoryHint: .isDirectory)
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey]
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys))
        for receipt in files {
            guard let id = UUID(uuidString: receipt.lastPathComponent) else { continue }
            let values = try receipt.resourceValues(forKeys: keys)
            guard values.isRegularFile == true, values.isSymbolicLink == false else { continue }
            var decision = try JSONDecoder().decode(Self.self, from: Data(contentsOf: receipt))
            guard decision.correlation == id else { throw LedgerPersistenceError.invalidArchive }
            let outgoing = decision.source?.space == space.rawValue
            let incoming = decision.destination?.space == space.rawValue
            guard outgoing || incoming else { continue }
            if outgoing { decision.source = nil }
            if incoming { decision.destination = nil }
            decision.conversion = nil
            if decision.source == nil && decision.destination == nil {
                try FileManager.default.removeItem(at: receipt)
            } else {
                try decision.save(to: receipt)
            }
        }
    }

    func save(to url: URL) throws {
        try JSONEncoder().encode(self).write(
            to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func digest(_ command: LedgerCommand) throws -> Data {
        try Data(SHA256.hash(data: NativeLedgerJSON.encode(command)))
    }

    static func url(for correlation: UUID, in root: URL) -> URL {
        root.appending(path: "book-transfers", directoryHint: .isDirectory).appending(path: correlation.uuidString)
    }
}

struct LedgerPreparedTransfer: Codable {
    let nestedBook: Bool
    let correlation: UUID
    let outgoing: Bool
    let generation: UInt64
    let instant: Date
    let command: Data

    static func resolve(
        _ book: LedgerBook, header: StoredLedgerHead, context: ModelContext,
        storeURL: URL, canMaterialize: Bool
    ) throws -> LedgerBook {
        guard let prepared = header.preparedTransfer else { return book }
        let side = try JSONDecoder().decode(Self.self, from: prepared)
        let directory = storeURL.deletingLastPathComponent()
        let root = side.nestedBook ? directory.deletingLastPathComponent().deletingLastPathComponent() : directory
        let decision: LedgerTransferDecision
        do {
            decision = try JSONDecoder().decode(
                LedgerTransferDecision.self,
                from: Data(contentsOf: LedgerTransferDecision.url(for: side.correlation, in: root)))
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            if canMaterialize {
                header.preparedTransfer = nil
                try context.save()
            }
            return book
        }
        guard decision.correlation == side.correlation,
            Data(SHA256.hash(data: side.command))
                == (side.outgoing ? decision.outgoingDigest : decision.incomingDigest),
            book.generation.rawValue == side.generation
        else { throw LedgerPersistenceError.invalidArchive }
        let command = try NativeLedgerJSON.decodeCommand(side.command, units: book.units)
        let next = try book.applying(command, at: side.instant).book
        if canMaterialize {
            try LedgerRows.write(next, replacing: book, header: header, in: context)
            header.newestOrder += 1
            header.preparedTransfer = nil
            try context.save()
        }
        return next
    }
}
