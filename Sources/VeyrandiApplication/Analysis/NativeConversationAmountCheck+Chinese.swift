extension NativeConversationAmountCheck {
    static var hanMoney: Regex<Substring> {
        #/塊錢|台幣|臺幣|美元|美金|港幣|港元|日圓|日幣|歐元|英鎊|人民幣|盧布|百分之|[叁肆伍陆柒捌玖拾佰仟]/#
    }
    static var hanNumber: Regex<Substring> {
        #/一[百千萬万億亿元圓圆塊块]|[兩两](?=[百千萬万億亿元圓圆塊块個个筆笔天週周年項项次])/#
    }
    static var hanRun: Regex<Substring> {
        #/[一二两兩三四五六七八九十百千万萬亿億几幾数數零壹贰叁肆伍陆柒捌玖拾佰仟][十百千万萬亿億拾佰仟]|[零〇一二两兩三四五六七八九]{3}/#
    }
    static var hanPrice: Regex<Substring> {
        #/[0-9一二两兩三四五六七八九十百千万萬亿億几幾数數半] ?[块塊元圆圓](?!旦)/#
    }
    static var chineseIdiom: String {
        "(?<![0-9一二两兩三四五六七八九十百几幾数數上])千[万萬](?=不[要能可]|[别別])"
    }

    static func isDigit(_ character: Character) -> Bool {
        character.isNumber && character != "一"
    }
}
