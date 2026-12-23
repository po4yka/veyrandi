import Foundation
import VeyrandiCore

extension NativeConversationAmountCheck {
    func containsAmount(_ text: Substring) -> Bool {
        let plain = Substring(
            String(text).replacingOccurrences(of: Self.chineseIdiom, with: " ", options: .regularExpression))
        if plain.contains("}") || containsUncountedNumber(plain) || containsAmountPhrase(plain) { return true }
        if plain.unicodeScalars.contains(where: { $0.properties.generalCategory == .currencySymbol }) { return true }
        let words = plain.split(whereSeparator: { !$0.isLetter })
        let embedded = plain.split(whereSeparator: { !NativeEastAsianText.joinsWords($0) })
        return (words + embedded).contains(where: isAmountWord)
    }

    private func containsAmountPhrase(_ text: Substring) -> Bool {
        NativeCaptureParser.matches(Self.koreanNumberWords, in: String(text))
            || [Self.hanMoney, Self.hanNumber, Self.hanRun, Self.hanPrice].contains { text.contains($0) }
    }

    private func isAmountWord(_ word: Substring) -> Bool {
        let key = word.caseKey
        if Self.isoCodes.contains(String(word)) || currencies.contains(key.uppercased()) { return true }
        if Self.ordinaryWords[language]?.contains(key) == true { return false }
        return Self.exactWords.contains(key) || Self.numberWords.contains(key)
            || Self.wordParts.contains { key.contains($0) } || Self.wordStarts.contains { key.hasPrefix($0) }
            || Self.numberStarts.contains { key.hasPrefix($0) } || key.prefixMatch(of: Self.turkishCompound) != nil
            || key.prefixMatch(of: Self.turkishFiftyForm) != nil
    }
}

extension NativeConversationAmountCheck {
    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))

    private static var turkishCompound: Regex<Substring> {
        #/(?:iki|üç|dört|beş|alti|yedi|sekiz|dokuz|on|yirmi|otuz|kirk|elli|altmiş|yetmiş|seksen|doksan|yüz|bin){2,}.*/#
    }

    private static var turkishFiftyForm: Regex<Substring> {
        #/elli(?:si|d[ei]|y|n[ic]|li|mi|şer|bir).*/#
    }

    private static let koreanNumberWords =
        #"(?:(?:[일이삼사오육칠팔구수몇]+[십백천만억조]|[십백천만억조]{2})[일이삼사오육칠팔구십백천만억조]*|"#
        + #"(?<!\p{sc=Hangul})[수몇]?[일이삼사오육칠팔구]*[십백천만억조])여?[\s\u00A0]?"#
        + #"(?:원(?!래|인)|달러|유로|엔|위안|루블|라리|센트|파운드)|"#
        + #"(?<!\p{sc=Hangul})[이삼사오육칠팔구수몇][십백천만억]+(?= ?(?:썼|지출|들었|나갔))|"#
        + #"(?<!\p{sc=Hangul})(?:두|세|네|다섯|여섯|일곱|여덟|아홉|열|스무) ?(?:건|개|번|달|주|배|곳|시간|카테고리)"#
        + #"(?=(?:간|이나|이|가|을|를|은|는|의|에|도|만|로|와|과)?(?!\p{sc=Hangul}))"#
}
