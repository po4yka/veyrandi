enum ShellBudgetRowContext {
    private static let purposes = ["Spent", "Carried to the next period", "Left"]
    private static let termCount = 7
    private typealias Header = (position: Int, row: Int)

    static func resolve(_ current: [[String]], expected: [[String]]) -> [Int]? {
        guard !current.isEmpty, validExpected(expected), let headers = headers(in: current, expected: expected) else {
            return nil
        }
        let termStart = expected.count - termCount
        guard let first = headers.first else { return terms(current, expected: expected) }
        guard var rows = leadingRows(Array(current[..<first.position]), next: first.row, expected: expected) else {
            return nil
        }
        for (index, header) in headers.enumerated() {
            let hasNext = index + 1 < headers.count
            let end = hasNext ? headers[index + 1].position : current.count
            var facts = Array(current[(header.position + 1)..<end])
            var trailing: [[String]] = []
            if !hasNext, facts.count > 3 {
                trailing = Array(facts[3...])
                facts = Array(facts[..<3])
            }
            guard !hasNext || facts.count == 3,
                facts == Array(expected[(header.row + 1)..<(header.row + 1 + facts.count)])
            else { return nil }
            rows.append(header.row)
            rows += Array((header.row + 1)..<(header.row + 1 + facts.count))
            if !trailing.isEmpty {
                guard header.row + 4 == termStart, trailing.count <= termCount,
                    trailing == Array(expected[termStart..<(termStart + trailing.count)])
                else { return nil }
                rows += Array(termStart..<(termStart + trailing.count))
            }
        }
        return rows
    }

    private static func terms(_ labels: [[String]], expected: [[String]]) -> [Int]? {
        let termStart = expected.count - termCount
        let rows = labels.compactMap { label in expected[termStart...].firstIndex(of: label) }
        guard rows.count == labels.count, zip(rows, rows.dropFirst()).allSatisfy({ $1 == $0 + 1 }) else {
            return nil
        }
        return rows
    }

    private static func headers(in current: [[String]], expected: [[String]]) -> [Header]? {
        let accepted = Array(stride(from: 0, to: expected.count - termCount, by: 4))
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

    private static func leadingRows(_ labels: [[String]], next: Int, expected: [[String]]) -> [Int]? {
        guard !labels.isEmpty else { return [] }
        guard next >= 4, (1...3).contains(labels.count), labels == Array(expected[(next - labels.count)..<next])
        else { return nil }
        return Array((next - labels.count)..<next)
    }

    private static func validExpected(_ expected: [[String]]) -> Bool {
        guard expected.count >= termCount + 4, (expected.count - termCount).isMultiple(of: 4),
            expected.allSatisfy({ !$0.isEmpty })
        else { return false }
        let terms = expected.suffix(termCount)
        guard Set(terms).count == termCount,
            terms.allSatisfy({ !purposes.contains($0[0]) && !$0[0].contains(" – ") })
        else { return false }
        let headers = Array(stride(from: 0, to: expected.count - termCount, by: 4))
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
