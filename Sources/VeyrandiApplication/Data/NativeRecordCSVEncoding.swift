public import Foundation

/// A readable current-record projection, not a restore archive or a calculation authority.
public protocol NativeRecordCSVEncoding: Sendable {
    func encode(_ archive: NativeDataArchive) throws -> Data
}
