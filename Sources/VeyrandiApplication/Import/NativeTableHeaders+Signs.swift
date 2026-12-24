import Foundation

extension NativeTableHeaders {
    static let spending =
        ([
            "출금액", "출금금액", "이용금액", "승인금액", "결제금액", "出金", "出金額", "利用金額", "ご利用金額",
            "お支払金額", "お支払い金額", "支払い金額", "مدين", "مبلغ السحب", "חובה", "בחובה", "חובה בש\"ח", "חובה בש״ח", "סכום חיוב",
            "סכום החיוב",
            "סכום עסקה", "סכום העסקה", "obciążenia", "số tiền ghi nợ", "ghi nợ",
            "phát sinh nợ",
            "ถอนเงิน", "ถอน", "จำนวนเงินถอน",
        ] + hindiSpending + swedishSpending).map(NativeImportValues.key) + norwegianSpending

    private static let withdrawn = Set(
        spending + ["debet", "debit", "mutasi debet", "mutasi debit"] + danishWithdrawn.map(NativeImportValues.key))
    private static let received = Set(
        (danishReceived + [
            "credit", "credit amount", "deposit", "deposit amt.", "deposit amount", "kredit", "mutasi kredit",
            "uznania",
            "số tiền ghi có", "ghi có", "phát sinh có", "जमा", "जमा राशि", "क्रेडिट", "دائن", "مبلغ الإيداع", "זכות", "בזכות",
            "זכות בש\"ח", "זכות בש״ח",
            "ฝากเงิน", "ฝาก", "จำนวนเงินฝาก", "입금액", "입금금액", "入金", "入金額",
        ] + swedishReceived).map(NativeImportValues.key) + norwegianReceived)

    static func normalized(_ rows: [[String]], headers: [String]) -> ([String], [[String]]) {
        let isThai = (headers + rows.joined()).contains { $0.contains(#/\p{Thai}/#) }
        let dated = isThai ? rows.map { $0.map(NativeThaiText.withFullYear) } : rows
        let (dutchHeaders, dutchRows) = signedByDutchDirection(dated, headers: headers)
        let (walletHeaders, walletRows) = signedByWalletDirection(dutchRows, headers: dutchHeaders)
        let (joinedHeaders, joinedRows) = signedByColumns(walletRows, headers: walletHeaders)
        return signedByIndonesianMarks(joinedRows, headers: joinedHeaders)
    }

    static func joined(in headers: [String]) -> String? {
        columns(in: headers).map { "\(headers[$0.debit]) / \(headers[$0.credit])" }.flatMap {
            headers.contains($0) ? $0 : nil
        }
    }

    private static func columns(in headers: [String]) -> (debit: Int, credit: Int)? {
        let names = headers.map(heading)
        let amounts = Set(keys.first { $0.0 == .amount }?.1 ?? []).subtracting(withdrawn).subtracting(received)
        guard let debit = names.firstIndex(where: withdrawn.contains),
            let credit = names.firstIndex(where: received.contains), !names.contains(where: amounts.contains)
        else { return nil }
        return (debit, credit)
    }

    static func heading(_ header: String) -> String {
        NativeImportValues.key(header).replacing(#/\s*[(（][^)）]*[)）]\s*$/#, with: "")
            .trimmingCharacters(in: headerMarks)
    }

    private static func signedByColumns(_ rows: [[String]], headers: [String]) -> ([String], [[String]]) {
        guard let (debit, credit) = columns(in: headers) else { return (headers, rows) }
        let joined = padded(rows, to: headers.count).map { row in
            let spent = row[debit].replacing(#/^\s*\+|(?i)\s*(?:db)?\s*$/#, with: "")
            guard spent.contains(where: \.isWholeNumberAboveZero) else { return row + [row[credit]] }
            guard !row[credit].contains(where: \.isWholeNumberAboveZero) else { return row + [""] }
            guard !spent.contains(where: "-−(".contains) else { return row + [spent] }
            return row + [spent.replacing(#/[.,]?\d/#, maxReplacements: 1) { "-" + $0.output }]
        }
        return (headers + ["\(headers[debit]) / \(headers[credit])"], joined)
    }

    static func padded(_ rows: [[String]], to count: Int) -> [[String]] {
        rows.map { Array($0.prefix(count)) + Array(repeating: "", count: max(0, count - $0.count)) }
    }

    private static let walletAmounts = ["金额", "金额(元)", "金额（元）", "交易金额"]

    private static func signedByWalletDirection(_ rows: [[String]], headers: [String]) -> ([String], [[String]]) {
        guard let direction = headers.firstIndex(of: "收/支"),
            let amount = headers.firstIndex(where: walletAmounts.contains)
        else { return (headers, rows) }
        let currencies = keys.first { $0.0 == .currency }?.1 ?? []
        let named = headers.contains { currencies.contains(NativeImportValues.key($0)) }
        let added = named ? [] : ["CNY"]
        let signed = rows.map { row in
            var row = Array(row.prefix(headers.count)) + Array(repeating: "", count: max(0, headers.count - row.count))
            let value = named ? row[amount] : row[amount].replacing(#/[¥￥]/#, with: "")
            switch row[direction].trimmingCharacters(in: .whitespaces) {
            case "支出": row[amount] = "-" + value
            case "收入": row[amount] = value
            default: row[amount] = ""
            }
            return row + added
        }
        return (headers + added.map { _ in "币种" }, signed)
    }
}

extension Character {
    fileprivate var isWholeNumberAboveZero: Bool { (wholeNumberValue ?? 0) > 0 }
}
