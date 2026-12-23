import Foundation

enum NativeTableHeaders {
    static let words: [(NativeImportTarget, [String])] = [
        (
            .accountType,
            [
                "loại tài khoản",
                "account type", "тип счета", "тип рахунку", "rekeningtype", "type rekening",
                "kontotyp", "kontoart",
                "tipo de cuenta", "type de compte", "tipo conto", "tipo di conto", "tipo de conta", "hesap turu",
                "typ konta", "typ rachunku", "rodzaj rachunku", "계좌 유형", "계좌 종류", "账户类型", "帳戶類型", "口座種別", "口座の種類",
                "نوع الحساب", "jenis rekening", "tipe rekening", "jenis akun", "ประเภทบัญชี",
            ]
        ),
        (
            .date,
            [
                "дата операції", "дата і час операції", "дата i час операції", "дата проведення",
                "дата транзакції", "boekdatum", "boekingsdatum", "transactiedatum", "uitvoeringsdatum", "ngày",
                "ngày giao dịch", "ngày gd", "ngày hiệu lực", "ngày hạch toán", "thời gian giao dịch",
                "thời gian",
                "date", "booking date", "posted", "posting date", "transaction date", "day", "дата", "datum",
                "buchungstag", "buchungsdatum", "wertstellung", "valutadatum",
                "fecha", "fecha de transaccion", "fecha de operacion",
                "date d'operation", "date d’operation", "date de l'operation", "date de l’operation",
                "date de valeur", "date comptable", "jour",
                "data", "data operazione", "data contabile", "data valuta",
                "tarih", "islem tarihi",
                "data operacji", "data transakcji", "data księgowania", "data zaksięgowania", "data waluty",
                "날짜", "일자", "거래일", "거래일자", "거래일시", "이용일", "이용일자", "승인일자",
                "日期", "交易日期", "交易时间", "记账日期",
                "記帳日期", "消費日期", "入帳日期",
                "日付", "取引日", "利用日", "ご利用日", "年月日", "お取引日", "計上日",
                "التاريخ", "تاريخ", "تاريخ العملية", "تاريخ المعاملة", "تاريخ القيد", "tanggal", "tgl",
                "tanggal transaksi", "tgl transaksi", "tanggal efektif", "tanggal pembukuan", "วันที่",
                "วันที่ทำรายการ", "วันที่รายการ", "วันเดือนปี",
            ]
        ),
        (
            .amount,
            [
                "số tiền", "số tiền giao dịch", "giá trị", "số tiền ghi nợ", "ghi nợ", "phát sinh nợ",
                "amount", "sum", "value", "сумма", "betrag", "сума", "сума операції", "сума в валюті картки",
                "сума в валюті картки (uah)", "сума у валюті картки", "bedrag",
                "monto", "importe", "valor", "cantidad", "montant", "valeur", "importo", "quantia", "tutar", "miktar",
                "islem tutari",
                "kwota", "kwota operacji", "kwota transakcji", "obciążenia",
                "금액", "출금액", "출금금액", "거래금액", "이용금액", "승인금액", "결제금액",
                "金额", "交易金额", "金额(元)", "金额（元）", "金額", "交易金額",
                "利用金額", "ご利用金額", "取引金額", "お支払金額", "出金", "出金額", "お支払い金額", "支払い金額",
                "المبلغ", "مبلغ", "القيمة", "مبلغ العملية", "مبلغ المعاملة", "مدين", "مبلغ السحب", "jumlah",
                "nominal", "mutasi", "jumlah transaksi", "nominal transaksi", "nilai transaksi", "จำนวนเงิน", "ยอดเงิน",
                "ถอนเงิน", "ถอน", "จำนวนเงินถอน",
            ]
        ),
        (
            .currency,
            [
                "loại tiền", "tiền tệ", "loại tiền tệ", "đơn vị tiền tệ",
                "currency", "ccy", "валюта", "валюта картки", "wahrung", "munt", "devies",
                "waluta", "moneda", "divisa", "devise", "monnaie", "valuta", "moeda", "para birimi", "doviz",
                "통화", "币种", "货币", "幣別", "通貨",
                "العملة", "عملة", "mata uang", "สกุลเงิน",
            ]
        ),
        (
            .account,
            [
                "tài khoản", "tên tài khoản", "số tài khoản",
                "account", "счет", "счёт", "рахунок", "картка", "konto", "rekening", "rekeningnummer", "iban/bban",
                "rachunek", "numer rachunku", "cuenta", "compte", "conto", "conta", "hesap", "hesap adi",
                "계좌", "계좌명", "账户", "支付方式", "收/付款方式", "帳戶", "口座", "口座名",
                "الحساب", "اسم الحساب", "nama rekening", "akun", "บัญชี", "เลขที่บัญชี", "ชื่อบัญชี",
            ]
        ),
        (
            .group,
            [
                "nhóm", "nhóm danh mục",
                "group", "groep", "categoriegroep", "category group", "группа", "група", "gruppe",
                "grupa", "grupo", "grupo de categorias", "groupe", "gruppo", "grup", "kategori grubu",
                "그룹", "分类组", "群組", "分類群組", "カテゴリグループ", "大項目",
                "المجموعة", "مجموعة الفئات", "kelompok", "grup kategori", "กลุ่ม", "กลุ่มหมวดหมู่",
            ]
        ),
        (
            .category,
            [
                "danh mục", "hạng mục", "phân loại",
                "category", "категория", "категорія", "kategorie",
                "categoria", "categorie", "kategori", "kategoria",
                "카테고리", "분류", "分类", "类别", "交易分类", "分類", "類別", "カテゴリ", "費目", "中項目",
                "الفئة", "التصنيف", "หมวดหมู่", "หมวด",
            ]
        ),
        (
            .payee,
            [
                "naam / omschrijving", "naam tegenpartij", "naam tegenpartij bevat",
                "naam van de tegenpartij", "naam", "người nhận", "người thụ hưởng", "tên người thụ hưởng",
                "đơn vị thụ hưởng", "đối tác",
                "payee", "merchant", "name", "counterparty", "получатель", "контрагент",
                "отримувач", "одержувач", "назва контрагента",
                "empfanger", "beguenstigter", "begunstigter", "zahlungsbeteiligter", "zahlungspflichtiger",
                "auftraggeber",
                "beneficiario", "comercio", "establecimiento", "nombre", "beneficiaire", "commercant", "contrepartie",
                "nom",
                "odbiorca", "nadawca / odbiorca", "kontrahent", "dane kontrahenta",
                "esercente", "controparte", "nome", "favorecido", "estabelecimento", "alici", "satici", "isyeri",
                "거래처", "가맹점", "가맹점명", "이용처", "받는 곳",
                "交易对方", "对方户名", "商户名称", "收款方", "商家", "交易對象", "名稱",
                "支払先", "利用店名", "ご利用先", "店名", "加盟店", "取引先",
                "المستفيد", "التاجر", "اسم التاجر", "الطرف الآخر", "الاسم", "penerima", "nama penerima",
                "nama merchant", "toko", "nama", "ผู้รับเงิน", "ผู้รับ", "ร้านค้า", "ชื่อร้านค้า",
            ]
        ),
        (
            .repeat,
            [
                "herhaling", "herhalen", "lặp lại", "tần suất",
                "repeat", "repeats", "frequency", "повтор", "повторення", "періодичність",
                "периодичность",
                "wiederholung", "turnus", "repetir", "frecuencia", "periodicidad", "recurrence", "repetition",
                "powtarzanie", "częstotliwość", "cykliczność",
                "frequence",
                "ripetizione", "frequenza", "ricorrenza", "repeticao", "frequencia", "periodicidade", "tekrar",
                "siklik",
                "반복", "주기", "重複", "頻率", "繰り返し", "頻度",
                "التكرار", "متكرر", "ulangi", "pengulangan", "frekuensi", "ทำซ้ำ", "ความถี่",
            ]
        ),
        (
            .note,
            [
                "mededelingen", "omschrijving", "omschrijving-1", "mededeling", "beschrijving", "ghi chú",
                "nội dung", "nội dung giao dịch", "diễn giải", "mô tả", "chi tiết giao dịch",
                "note", "memo", "comment", "description", "details", "примечание", "комментарий", "назначение",
                "описание", "опис", "опис операції", "деталі операції", "призначення платежу", "коментар",
                "примітка",
                "verwendungszweck", "buchungstext", "beschreibung", "notiz",
                "nota", "descripcion", "concepto", "comentario", "detalle", "detalles",
                "remarque", "commentaire", "libelle", "details de l'operation",
                "causale", "descrizione", "dettagli", "observacao", "observacoes", "descricao", "historico",
                "detalhes", "anotacao", "aciklama",
                "opis", "opis operacji", "tytuł", "tytuł operacji", "szczegóły",
                "메모", "비고", "적요", "내용", "설명",
                "备注", "摘要", "商品说明", "商品", "備註", "說明", "附註",
                "メモ", "備考", "内容",
                "ملاحظة", "ملاحظات", "الوصف", "البيان", "التفاصيل", "keterangan", "deskripsi", "uraian", "catatan",
                "berita", "rincian", "หมายเหตุ", "รายละเอียด", "คำอธิบาย", "บันทึกช่วยจำ", "รายการ",
            ]
        ),
    ]

    static let headerMarks = CharacterSet.whitespaces.union(.init(charactersIn: "#"))

    static let keys = words.map { target, words in
        (target, (words + (hindiWords[target] ?? [])).map(NativeImportValues.key))
    }

    static let spending =
        ([
            "출금액", "출금금액", "이용금액", "승인금액", "결제금액", "出金", "出金額", "利用金額", "ご利用金額",
            "お支払金額", "お支払い金額", "支払い金額", "مدين", "مبلغ السحب", "obciążenia", "số tiền ghi nợ", "ghi nợ", "phát sinh nợ",
            "ถอนเงิน", "ถอน", "จำนวนเงินถอน",
        ] + hindiSpending).map(NativeImportValues.key)

    private static let walletAmounts = ["金额", "金额(元)", "金额（元）", "交易金额"]

    static func signedByDirection(_ rows: [[String]], headers: [String]) -> ([String], [[String]]) {
        let (headers, rows) = signedByDutchDirection(rows, headers: headers)
        guard let direction = headers.firstIndex(of: "收/支"),
            let amount = headers.firstIndex(where: walletAmounts.contains)
        else { return signedByIndonesianColumns(rows, headers: headers) }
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

    static func nameDate(_ cells: [String]) -> Bool {
        keys.contains { target, words in
            target == .date
                && cells.contains { words.contains(NativeImportValues.key($0).trimmingCharacters(in: headerMarks)) }
        }
    }

    static func names(_ cells: [String]) -> [String] {
        var seen: Set<String> = []
        return cells.enumerated().map { index, cell in
            let base = cell.trimmingCharacters(in: .whitespacesAndNewlines)
            var name = base.isEmpty ? "Column \(index + 1)" : base
            var suffix = 2
            while seen.contains(name) {
                name = "\(base.isEmpty ? "Column \(index + 1)" : base) \(suffix)"
                suffix += 1
            }
            seen.insert(name)
            return name
        }
    }
}
