public import Foundation

public enum NativeSpreadsheetFolder: Hashable, Sendable {
    case none
    case available(URL)
    case unavailable

    public static func resolve(_ bookmark: Data) -> NativeSpreadsheetFolder {
        guard !bookmark.isEmpty else { return .none }
        var stale = false
        do {
            return .available(try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale))
        } catch {
            return .unavailable
        }
    }
}
