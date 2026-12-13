public import Foundation

public enum NativeSpreadsheetFolder: Hashable, Sendable {
    case none
    case available(URL)
    case unavailable

    public static func resolve(_ bookmark: Data, using files: any NativeFolderBookmarks) async
        -> NativeSpreadsheetFolder
    {
        guard !bookmark.isEmpty else { return .none }
        do {
            return .available(try await files.resolve(bookmark))
        } catch {
            return .unavailable
        }
    }
}
