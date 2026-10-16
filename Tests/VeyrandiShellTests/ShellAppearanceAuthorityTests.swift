import Foundation
import Testing

@Suite("Native appearance authority")
struct ShellAppearanceAuthorityTests {
    @Test("UI fixtures never assign the SDK appearance override")
    func fixturesUseActualSystemAppearance() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardized
        try #require(FileManager.default.fileExists(atPath: root.appending(path: "project.yml").path))
        let directory = root.appending(path: "UITests")
        let entries = try #require(FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil))
        let files = entries.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        try #require(!files.isEmpty, "The repository UITests tree must contain Swift fixtures.")
        var offenders: [String] = []
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            let relative = String(file.path.dropFirst(root.path.count + 1))
            offenders += try assignmentLines(in: source).map { "\(relative):\($0)" }
        }
        #expect(
            offenders.isEmpty,
            """
            Use ShellSystemAppearance for OS changes and restoration.
            correct-native-system-appearance-driver: \(offenders.sorted())
            """
        )
    }

    @Test("The authority guard rejects assignments and permits reads or documented examples")
    func scannerDistinguishesExecutableAssignments() throws {
        for source in [
            "device.appearance = .light", "XCUIDevice.shared.appearance\n = .dark",
            "defer { device . appearance = previous }",
        ] {
            #expect(try assignmentLines(in: source).count == 1)
        }
        let examples = #"""
            // device.appearance = .light
            /* outer /* nested */ device.appearance = .dark */
            let current = device.appearance
            XCTAssertEqual(device.appearance, .light)
            let matches = device.appearance == previous
            let documentation = "device.appearance = .dark"
            let raw = #"device.appearance = .light"#
            """#
        #expect(try assignmentLines(in: examples).isEmpty)
        #expect(try assignmentLines(in: "// a comment\n device.appearance = .dark") == [2])
    }
}

/// Mask comments and string literals before matching property writes; preserve their line positions.
private func executableAppearanceSource(_ source: String) -> String {
    let input = Array(source)
    var output = input, index = 0, commentDepth = 0
    var stringEnd: [Character] = []
    var stringHashes = 0
    func matches(_ token: [Character], at start: Int) -> Bool {
        start + token.count <= input.count && Array(input[start..<(start + token.count)]) == token
    }
    func mask(_ count: Int) {
        for offset in index..<(index + count) where output[offset] != "\n" { output[offset] = " " }
        index += count
    }
    while index < input.count {
        if commentDepth > 0 {
            if matches(Array("/*"), at: index) {
                commentDepth += 1; mask(2)
            } else if matches(Array("*/"), at: index) {
                commentDepth -= 1; mask(2)
            } else {
                mask(1)
            }
        } else if !stringEnd.isEmpty {
            if matches(stringEnd, at: index) {
                mask(stringEnd.count); stringEnd = []
            } else if matches(Array("\\" + String(repeating: "#", count: stringHashes)), at: index) {
                mask(min(2 + stringHashes, input.count - index))
            } else {
                mask(1)
            }
        } else if matches(Array("//"), at: index) {
            let end = input[index...].firstIndex(of: "\n") ?? input.count
            mask(end - index)
        } else if matches(Array("/*"), at: index) {
            commentDepth = 1; mask(2)
        } else {
            if let opening = appearanceStringOpening(input, at: index) {
                stringHashes = opening.hashes
                stringEnd = Array(
                    String(repeating: "\"", count: opening.quotes)
                        + String(repeating: "#", count: opening.hashes))
                mask(opening.hashes + opening.quotes)
            } else {
                index += 1
            }
        }
    }
    return String(output)
}

private func appearanceStringOpening(_ input: [Character], at index: Int) -> (hashes: Int, quotes: Int)? {
    var quote = index
    while quote < input.count && input[quote] == "#" { quote += 1 }
    guard quote < input.count, input[quote] == "\"" else { return nil }
    let triple = quote + 3 <= input.count && Array(input[quote..<(quote + 3)]) == Array("\"\"\"")
    return (quote - index, triple ? 3 : 1)
}

private func assignmentLines(in source: String) throws -> [Int] {
    let code = executableAppearanceSource(source)
    let expression = try NSRegularExpression(pattern: #"\.\s*appearance\s*=(?!=)"#)
    let text = code as NSString
    return expression.matches(in: code, range: NSRange(location: 0, length: text.length)).map { match in
        text.substring(to: match.range.location).filter { $0 == "\n" }.count + 1
    }
}
