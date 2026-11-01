/// Resolves complete native Budget labels without inventing a period from repeated amounts.
enum ShellBudgetRowContext {
    private static let purposes = ["Spending", "Outgoing carry", "Remaining"]
    private typealias Header = (position: Int, row: Int)

    static func resolve(_ current: [[String]], expected: [[String]]) -> [Int]? {
        guard !current.isEmpty, validExpected(expected), let headers = headers(in: current, expected: expected) else {
            return nil
        }
        let prefixEnd = headers.first?.position ?? current.count
        guard var rows = leadingRows(Array(current[..<prefixEnd]), next: headers.first?.row, expected: expected) else {
            return nil
        }
        for (index, header) in headers.enumerated() {
            let hasNext = index + 1 < headers.count
            let end = hasNext ? headers[index + 1].position : current.count
            let facts = Array(current[(header.position + 1)..<end])
            guard facts.count <= 3, !hasNext || facts.count == 3,
                facts == Array(expected[(header.row + 1)..<(header.row + 1 + facts.count)])
            else { return nil }
            rows.append(header.row)
            rows += Array((header.row + 1)..<(header.row + 1 + facts.count))
        }
        return rows
    }

    private static func headers(in current: [[String]], expected: [[String]]) -> [Header]? {
        let accepted = Array(stride(from: 7, to: expected.count, by: 4))
        var headers: [Header] = []
        for position in current.indices where current[position].first?.contains(" – ") == true {
            let matches = accepted.filter { expected[$0] == current[position] }
            guard matches.count == 1, let row = matches.first,
                headers.last.map({ row > $0.row }) ?? true
            else { return nil }
            headers.append((position, row))
        }
        return headers
    }

    private static func leadingRows(_ labels: [[String]], next: Int?, expected: [[String]]) -> [Int]? {
        guard !labels.isEmpty else { return [] }
        let terms = labels.compactMap { expected.prefix(7).firstIndex(of: $0) }
        if terms.count == labels.count {
            guard zip(terms, terms.dropFirst()).allSatisfy({ $1 == $0 + 1 }),
                next == nil || terms.last == 6
            else { return nil }
            return terms
        }
        guard let next, next >= 11, (1...3).contains(labels.count),
            labels == Array(expected[(next - labels.count)..<next])
        else { return nil }
        return Array((next - labels.count)..<next)
    }

    private static func validExpected(_ expected: [[String]]) -> Bool {
        guard expected.count >= 11, (expected.count - 7).isMultiple(of: 4),
            expected.allSatisfy({ !$0.isEmpty }), Set(expected.prefix(7)).count == 7,
            expected.prefix(7).allSatisfy({ !purposes.contains($0[0]) && !$0[0].contains(" – ") })
        else { return false }
        let headers = Array(stride(from: 7, to: expected.count, by: 4))
        return Set(headers.map { expected[$0] }).count == headers.count
            && headers.allSatisfy { header in
                expected[header].count == 1 && expected[header][0].contains(" – ")
                    && purposes.indices.allSatisfy { offset in
                        let fact = expected[header + offset + 1]
                        return fact.count == 2 && fact.first == purposes[offset]
                    }
            }
    }
}
