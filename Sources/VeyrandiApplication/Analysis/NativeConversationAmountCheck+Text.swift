import Foundation
import VeyrandiCore

extension NativeConversationAmountCheck {
    private static let cyrillicApostrophe = #"(?<=\p{sc=Cyrillic})['’ʼ](?=\p{sc=Cyrillic})"#

    func containsAmount(_ text: Substring) -> Bool {
        let plain = Substring(
            String(text).precomposedStringWithCanonicalMapping
                .replacingOccurrences(of: Self.chineseIdiom, with: " ", options: .regularExpression)
                .replacingOccurrences(of: Self.cyrillicApostrophe, with: "", options: .regularExpression))
        if plain.contains("}") || containsUncountedNumber(plain) || containsAmountPhrase(plain) { return true }
        if plain.unicodeScalars.contains(where: { $0.properties.generalCategory == .currencySymbol }) { return true }
        let words = plain.split(whereSeparator: { !$0.isLetter })
        let embedded = plain.split(whereSeparator: { !NativeEastAsianText.joinsWords($0) })
        return (words + embedded).contains(where: isAmountWord)
    }

    private func containsAmountPhrase(_ text: Substring) -> Bool {
        NativeCaptureParser.matches(Self.koreanNumberWords, in: String(text))
            || NativeCaptureParser.matches(Self.koreanPlainNumber, in: String(text))
            || language == .turkish && NativeCaptureParser.matches(Self.turkishTen, in: String(text))
            || language == .vietnamese && NativeCaptureParser.matches(Self.vietnameseAmountPhrase, in: String(text))
            || NativeCaptureParser.matches(Self.thaiAmount, in: String(text))
            || text.contains(Self.englishThousand)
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
            || key.wholeMatch(of: Self.italianCompound) != nil
            || language == .finnish && key.wholeMatch(of: Self.finnishCompound) != nil
    }
}

extension NativeConversationAmountCheck {
    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))

    private static var turkishCompound: Regex<Substring> {
        #/(?:iki|üç|dört|beş|alti|yedi|sekiz|dokuz|on|yirmi|otuz|kirk|elli|altmiş|yetmiş|seksen|doksan|yüz|bin){2,}.*/#
    }

    private static var italianCompound: Regex<Substring> {
        #/
        (?!undue$)
        (?:uno?|due|tr[eé]|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici|tredici|quattordici|quindici
        |sedici|diciassette|diciotto|diciannove|venti?|trenta?|quaranta?|cinquanta?|sessanta?|settanta?|ottanta?
        |novanta?|cent(?:o|(?=un|ott))|mille|mila){2,}
        /#
    }

    private static var englishThousand: Regex<Substring> {
        #/
        (?i)\b(?:a|one|few|couple\ of|cool)\ grand\b
        (?=\s*(?:$|[.,;:!?\)]|(?:on|in|for|this|last|each|so\ far|more|less|a\ month|a\ year)\b))
        /#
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

    private static let turkishTen = #"(?<![\p{L}-])[Oo]n(?![\p{L}-])"#

    private static let koreanPlainNumber =
        #"(?<!\p{sc=Hangul})(?!(?:백조|천조|만조|조조|구조|이조|십일조|천만의 말|천만에)(?![일이삼사오육칠팔구]*[십백천만억조]))"#
        + #"(?!(?:이천|사천|오만|이만|일만|수만)(?![일이삼사오육칠팔구]*[십백천만억조]|입니다|이었|이에요|이라|까지))"#
        + #"(?:[일이삼사오육칠팔구수몇][십백천만억조]|[십백천만억조][일이삼사오육칠팔구]?[십백천만억조]|십[일이삼사오육칠팔구])"#
        + #"[일이삼사오육칠팔구십백천만억조]*"#
        + #"(?=입니다|이었|이에요|예요|였|이고|이며|이라|이네|까지|밖에|부터|보다|에서|"#
        + #"(?:을|를|이|은|는|의|에|도|으로)(?!\p{sc=Hangul})| ?(?:정도|쯤|이상|이하|미만|초과|가량|남짓|넘|안팎|가까|수준)|\s*(?:[.,!?(]|$))"#
}
