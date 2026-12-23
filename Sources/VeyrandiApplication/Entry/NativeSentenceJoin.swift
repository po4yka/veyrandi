extension Sequence<String> {
    public func joinedSentences() -> String {
        reduce(into: "") { result, sentence in
            if let last = result.last, !"。！？".contains(last) { result += " " }
            result += sentence
        }
    }
}
