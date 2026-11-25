public import Foundation

public protocol NativeRecordCSVEncoding: Sendable {
    func encode(_ archive: NativeDataArchive) throws -> Data
}
