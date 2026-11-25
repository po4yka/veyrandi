public import Foundation
public import VeyrandiApplication

public struct NativeDataArchiveEncoder: NativeDataArchiveEncoding {
    public init() {}
    public func encode(_ archive: NativeDataArchive) throws -> Data { try NativeDataArchiveCodec.encode(archive) }
    public func decode(_ bytes: Data) throws -> NativeDataArchive { try NativeDataArchiveCodec.decode(bytes) }
}
