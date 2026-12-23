extension NativeConversationAmountCheck {
    static var hanMoney: Regex<Substring> {
        #/塊錢|台幣|臺幣|美元|美金|港幣|港元|日圓|日幣|歐元|英鎊|人民幣|盧布/#
    }
    static var hanNumber: Regex<Substring> {
        #/[零一二兩三四五六七八九十百千萬億]*(?:[兩三四五六七八九十百千][百千萬億十]|[零二兩三四五六七八九十][零一二三四五六七八九])|[兩三四五六七八九十百千萬億](?=[個筆元塊天週年項次])|一[百千萬億]/#
    }
    static let hanUnits: [(String, Counted)] = [
        ("個月", .month), ("個分類", .category), ("個類別", .category), ("個帳戶", .account), ("個訂閱", .subscription),
        ("項訂閱", .subscription), ("個預算", .budget), ("個計畫", .plan), ("項計畫", .plan), ("個小時", .hour),
        ("小時", .hour), ("個星期", .week), ("星期", .week), ("週", .week), ("天", .day), ("年", .year), ("筆", .record),
        ("次", .record),
    ]

    static func isDigit(_ character: Character) -> Bool {
        character.isNumber && !NativeEastAsianText.isUnspaced(character)
    }
}
