public import Foundation

public enum NativeSelectedFileError: Error, Sendable {
    case tooLarge, unsupported
}

public protocol NativeSelectedFileReading: Sendable {
    func read(_ url: URL, maximumBytes: Int) async throws -> Data
}

public protocol NativeFolderBookmarks: Sendable {
    func bookmark(_ folder: URL) async throws -> Data
    func resolve(_ bookmark: Data) async throws -> URL
}

public protocol NativeSpreadsheetFiles: NativeFolderBookmarks {
    func writeVerified(_ data: Data, in folder: URL, named name: String) throws
}
