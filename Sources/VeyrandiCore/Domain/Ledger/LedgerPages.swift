public struct LedgerPages<Element: Hashable & Sendable>: RandomAccessCollection, Hashable, Sendable {
    private static var pageSize: Int { 128 }
    private let pages: [ArraySlice<Element>]
    private let contiguous: [Element]?
    public let endIndex: Int
    public var startIndex: Int { 0 }

    init(_ values: [Element]) {
        endIndex = values.count
        contiguous = values
        pages = stride(from: 0, to: values.count, by: Self.pageSize).map { offset in
            values[offset..<Swift.min(values.count, offset + Self.pageSize)]
        }
    }

    init(_ prior: LedgerPages, writing value: Element, at position: Int) {
        precondition(position >= 0 && position <= prior.count)
        var next = prior.pages
        let page = position / Self.pageSize
        if page == next.count {
            next.append([value])
        } else if position == prior.count {
            next[page].append(value)
        } else {
            let offset = next[page].startIndex + position % Self.pageSize
            next[page][offset] = value
        }
        pages = next
        endIndex = Swift.max(prior.count, position + 1)
        contiguous = nil
    }

    public subscript(position: Int) -> Element {
        let page = pages[position / Self.pageSize]
        return page[page.startIndex + position % Self.pageSize]
    }

    var array: [Element] {
        if let contiguous { return contiguous }
        var values: [Element] = []
        values.reserveCapacity(count)
        for page in pages { values.append(contentsOf: page) }
        return values
    }

    public static func == (lhs: LedgerPages, rhs: LedgerPages) -> Bool {
        lhs.elementsEqual(rhs)
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(count)
        for element in self { hasher.combine(element) }
    }
}
