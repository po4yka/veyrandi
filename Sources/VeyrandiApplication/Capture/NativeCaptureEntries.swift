public protocol NativeCaptureEntries<Entry>: Sendable {
    associatedtype Entry: Sendable

    func append(_ entry: Entry) throws
    func write(_ entry: Entry, to id: String) throws
    func stored() throws -> [(id: String, entry: Entry)]
    func remove(_ id: String) throws
}
