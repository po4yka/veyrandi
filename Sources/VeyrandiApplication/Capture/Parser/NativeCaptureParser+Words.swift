import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    private static let repeatWords: [(spaced: String, unspaced: String, rule: NativeCaptureRepeat)] = [
        (
            hindiUnclearRepeat + "|regelmatig|af en toe|om de paar weken|"
                + "regularly|from time to time|every few weeks|регулярно|время от времени|"
                + "regelmäßig|ab und zu|"
                + "régulièrement|de temps en temps|regolarmente|di tanto in tanto|ogni tanto|regularmente|"
                + "de vez em quando|de vez en cuando|cada pocas semanas|düzenl[iİı] olarak|ara s[iİı]ra|zaman zaman|"
                + #"kadang-kadang|sesekali|secara berkala|정기적으로|가끔|때때로|(?:\d+|두|세|네) ?(?:주|달|개월|년|일)마다|\d{1,2}월마다|"#
                + "بانتظام|أحيان(?:ًا|اً|ا)|من وقت لآخر|" + ukrainianUnclearRepeat,
            "不定期|偶尔|偶爾|时不时|定期的に|定期(?!存款|券|預金|的)|ときどき|" + NativeThaiText.irregularWords, .unclear
        ),
        (
            [
                hindiMonthly,
                #"|each month|every month|monthly|a month(?!\s+ago)|per month|ежемесячно|каждый месяц|раз в месяц|"#,
                "в месяц|monatlich|jeden monat|pro monat|im monat|chaque mois|tous les mois|",
                "mensuel(?:le)?(?:ment)?|par mois|ogni mese|mensilmente|mensile|",
                #"al mese(?!\s+scorso)|una volta al mese|todo mês|todos os meses|cada mês|mensalmente|mensal|"#,
                "por mês|ao mês|cada mes|mensual|mensualmente|al mes|por mes|todos los meses|",
                "elke maand|iedere maand|maandelijks|per maand|setiap bulan|tiap bulan|per bulan|bulanan|",
                "sebulan sekali|",
                "her ay|ayl[iİı]k|ayda(?: b[iİı]r)?|hàng tháng|hằng tháng|mỗi tháng|hang thang|moi thang|",
                "매달|매월|달마다|월마다|한 ?달에 한 ?번|",
                "كل شهر|شهري(?:ًا|اً|ا)|",
                ukrainianMonthly,
            ].joined(),
            "每个月|每個?月|毎月|月々|" + NativeThaiText.monthlyWords, .monthly
        ),
        (
            hindiWeekly + "|elke week|iedere week|wekelijks|per week|"
                + "every week|each week|weekly|каждую неделю|еженедельно|wöchentlich|jede woche|pro woche|"
                + "chaque semaine|toutes les semaines|hebdomadaire(?:ment)?|par semaine|ogni settimana|"
                + "settimanalmente|settimanale|toda semana|todas as semanas|cada semana|semanalmente|semanal|"
                + "por semana|todas las semanas|setiap minggu|tiap minggu|per minggu|mingguan|"
                + "her hafta|haftal[iİı]k|"
                + "hàng tuần|hằng tuần|mỗi tuần|hang tuan|moi tuan|매주|주마다|كل أسبوع|أسبوعي(?:ًا|اً|ا)|"
                + ukrainianWeekly,
            "每个星期|每星期|每个周|每周|每個?(?:週|周|星期|禮拜)|毎週|" + NativeThaiText.weeklyWords, .weekly
        ),
        (
            hindiYearly + "|elk jaar|ieder jaar|jaarlijks|per jaar|"
                + "every year|each year|yearly|annually|ежегодно|каждый год|jährlich|jedes jahr|pro jahr|"
                + "chaque année|tous les ans|annuel(?:le)?(?:ment)?|par an|ogni anno|annualmente|annuale|"
                + "all['’]anno|todo ano|todos os anos|cada ano|anualmente|anual|por ano|cada año|"
                + "todos los años|al año|setiap tahun|tiap tahun|per tahun|tahunan|her y[iİı]l|y[iİı]ll[iİı]k|"
                + "hàng năm|hằng năm|mỗi năm|hang nam|moi nam|매년|"
                + "해마다|كل سنة|كل عام|سنوي(?:ًا|اً|ا)|"
                + ukrainianYearly,
            "每年|毎年|" + NativeThaiText.yearlyWords, .yearly
        ),
    ]

    static func withoutRepeat(_ quote: String) -> (text: String, rule: NativeCaptureRepeat?) {
        let nordic = finnishRepeatWords + swedishRepeatWords + norwegianRepeatWords + danishRepeatWords
        for (words, unspaced, rule) in repeatWords + polishRepeatWords + nordic {
            let slash = rule == .monthly ? #"|/\s*(?:month|maand|mese|mês|mes|mån(?:ad)?|mnd\.?)(?!\p{L})"# : ""
            let pattern = [
                #"(?<!\p{L})(?:"#,
                words,
                #")(?!\p{L})"#,
                slash,
                "|",
                unspaced,
            ].joined()
            guard
                let match = regex(pattern, caseInsensitive: true).firstMatch(
                    in: quote, range: NSRange(quote.startIndex..., in: quote)),
                let range = Range(match.range, in: quote)
            else { continue }
            return (quote.replacingCharacters(in: range, with: " "), rule)
        }
        return (quote, nil)
    }

    static func segments(of text: String, language: String? = nil) -> [Range<String.Index>] {
        let shortJoiners = [
            "it": #"|e|ed|poi"#, "pt": #"|e(?!\s+\d)"#, "es": "|y", "fr": "|et", "tr": "|ve",
            "pl": #"|i(?!\s+\d{1,2}\s?(?:gr|grosz))|oraz|potem"#,
            "nl": #"|en(?!\s+\d)|daarna|daarnaast|vervolgens"#, "id": "|dan|lalu|terus|kemudian",
            "vi": "|và|rồi|sau đó", "fi": finnishJoiners, "da": danishJoiners,
        ]
        .merging(ukrainianJoiners) { first, _ in first }
        .merging(swedishJoiners) { first, _ in first }
        .merging(norwegianJoiners) { first, _ in first }
        let inDate = #"(?!(?<=\p{L}\.?\s{1,2}\d{1,2},)\s+(?:19|20)\d{2}(?!\d))"#
        let joiners =
            "और|फिर|and|then|plus|и|потом|потім|плюс|und|dann|puis|ensuite|più|depois|sonra|art[iİı]|luego|después|"
            + "además|그리고"
            + "|ثم|وكذلك|وأيض(?:ًا|اً|ا)"
            + (language.flatMap { shortJoiners[$0] } ?? "")
        let thai = #"|(?<=\s|บาท|[0-9])(?:"# + NativeThaiText.joiners + ")"
        let pattern =
            [
                #"\n|;|,(?=\s)"#,
                inDate,
                #"|(?<=\s)(?:"#,
                joiners,
                #")(?=\s)"#,
                #"|[、；。，؛।]|،(?=\s)(?!\s+(?:19|20)\d{2}\s*$)|,(?=\p{Han})|然后|还有|然後|還有|另外"#,
                thai,
            ].joined()
        let regex = regex(pattern, caseInsensitive: true)
        var result: [Range<String.Index>] = []
        var start = text.startIndex
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text) else { continue }
            result.append(start..<range.lowerBound)
            start = range.upperBound
        }
        result.append(start..<text.endIndex)
        return result
    }

}

extension NativeCaptureParser {
    static func containsTotalWord(_ line: String) -> Bool {
        matches(
            [
                #"(?<!\p{L})(total|grand total|amount due|balance due|to pay|sum|итого?|к оплате|всего|сумма|"#,
                "totaal|totaalbedrag|eindtotaal|te betalen|",
                "summe|gesamt|gesamtbetrag|gesamtsumme|endbetrag|rechnungsbetrag|zu zahlen|",
                polishTotalWords + "|", finnishTotalWords + "|", swedishTotalWords + "|", danishTotalWords + "|",
                "à payer|montant dû|montant ttc|totale|da pagare|a pagar|soma|valor total|valor pago|",
                "importe|monto|suma|toplam|tutar|ödenecek|jumlah|harus dibayar|tổng|tổng cộng|tổng tiền|",
                "tổng thanh toán|thành tiền|",
                "cần thanh toán|phải trả|tong cong|tong tien|thanh tien|",
                #"(?:총 ?)?합 ?계(?: ?금액)?|총 ?(?:액|금액)|(?:결제|청구|받을) ?금액|"#,
                #"(?:ال)?إجمالي(?: المستحق)?|المجموع|المبلغ (?:الإجمالي|المستحق))(?!\p{L})"#,
                #"|合计|总计|总额|总价|实付|应付|合計|總計|總金額|總額|應付|實付|應繳|合\s*計|総額|お支払い?金額"#,
                "|(?<!\\p{L})(?:\(ukrainianTotals)|\(norwegianTotalWords))(?!\\p{L})|",
                NativeThaiText.totalWords + "|" + hindiTotalWords,
                #"|(?<!\p{L})[ובלמה]?(?:"# + NativeHebrewText.totalWords + #")(?!\p{L})"#,
            ].joined(),
            in: line)
    }

    static func isInvoice(_ text: String) -> Bool {
        matches(
            [
                #"(?<!\p{L})(invoice|bill|due date|amount due|pay by|сч[её]т|оплатить до|к оплате|"#,
                "factuur|vervaldatum|vervaldag|betaaltermijn|",
                "rechnung|fällig|zahlbar bis|zu zahlen|facture|échéance|à régler|à payer avant|",
                polishInvoiceWords + "|", finnishInvoiceWords + "|", swedishInvoiceWords + "|",
                danishInvoiceWords + "|",
                "fattura|bolletta|scadenza|pagare entro|da pagare|fatura|boleto|vencimento|pagar até|",
                "fecha de vencimiento|fecha límite de pago|pagar antes del|son ödeme|ödenecek|",
                "tagihan|faktur|jatuh tempo|hạn thanh toán|han thanh toan|ngày đến hạn|cần thanh toán|",
                #"청구서|청구 ?금액|납부 ?기한|납부하실 ?금액|"#
                    + #"(?:ال)?فاتورة(?! (?:ال)?(?:ضريبية|مبسطة))|تاريخ الاستحقاق|المبلغ المستحق)(?!\p{L})"#,
                "|(?<!\\p{L})(?:" + NativeHebrewText.invoiceWords + ")(?!\\p{L})",
                "|账单|缴费|付款期限|应付金额|到期日|帳單|繳費期限|繳款期限|應繳|請求書|支払期限|お支払期限|ご請求",
                "|(?<!\\p{L})(?:\(ukrainianInvoice)|\(norwegianInvoiceWords))(?!\\p{L})|",
                NativeThaiText.invoiceWords + "|" + hindiInvoiceWords,
            ].joined(),
            in: text)
    }

    static func balanceStart(in text: String) -> String.Index? {
        let pattern =
            #"(?<!\p{L})(balance|available|остаток|баланс|доступно|kontostand|saldo|beschikbaar|verfügbar|solde|"#
            + [polishBalanceWords, finnishBalanceWords, swedishBalanceWords, danishBalanceWords].joined(separator: "|")
            + "|disponible|disponibile|disponível|bak[iİı]ye|"
            + "kullan[iİı]lab[iİı]l[iİı]r|số dư|so du|khả dụng|"
            + #"(?:잔액|잔고|누적|사용 ?가능)(?:은|는|이|가)?|الرصيد|رصيدك|رصيدي|رصيد الحساب|المتاح)(?!\p{L})"#
            + "|(?<!\\p{L})[ובלה]?(?:" + NativeHebrewText.balanceWords + ")(?!\\p{L})"
            + "|余额(?!支付|宝|付款)|可用额度|餘額|残高"
            + "|(?<!\\p{L})(?:\(ukrainianBalance)|\(norwegianBalanceWords))(?!\\p{L})|" + NativeThaiText.balanceWords
            + #"|(?<!\p{L})avl\.? ?bal(?!\p{L})|"# + hindiBalanceWords
        guard
            let match = regex(pattern, caseInsensitive: true).firstMatch(
                in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        return Range(match.range, in: text)?.lowerBound
    }

}

extension NativeCaptureParser {
    static func isIncome(_ text: String, language: String? = nil) -> Bool {
        let localWords = [
            "fr": "(?<!amazon )(?<!video )primes?(?! (?:rib|video|member))|", "tr": "pr[iİı]m|",
            "nl": "salaris|loon|inkomsten|ontvangen|teruggave|terugbetaling|uitkering|vakantiegeld|",
            "id": #"gaji\p{L}*|pemasukan|pendapatan|terima|diterima|menerima|thr|cashback|pengembalian dana|"#,
            "fi": finnishIncomeWords, "da": danishIncomeWords,
        ]
        return matches(
            [
                #"(?<!\p{L})(salary|income|paycheck|received|got paid|bonus|refund|refunded|"#,
                #"зарплат\p{L}*|доход\p{L}*|получил\p{L}*|аванс|преми\p{L}*|возврат\p{L}*|"#,
                "gehalt|lohn|einnahmen?|erhalten|bekommen|erstattung|rückerstattung|gutschrift|",
                "salaire|revenus?|reçue?s?|" + polishIncomeWords,
                swedishIncomeWords,
                language.flatMap { localWords[$0] } ?? "",
                #"remboursement|stipendio|entrat[ae]|reddito|ricevut[oi]|rimborso|rimborsat\p{L}*|premio|"#,
                #"accredit\p{L}*|salários?|receitas?|recebi|recebid[oa]|bônus|reembolsos?|reembolsad[oa]|"#,
                #"sueldo|salario|nómina|ingreso\p{L}*|recibí|me pagaron|aguinaldo|bono|reembolso|"#,
                #"devolución|me devolvieron|maaş\p{L}*|gel[iİı]r|[iİı]kram[iİı]ye\p{L}*|avans|[iİı]ade\p{L}*|"#,
                #"lương|tiền lương|thưởng(?! thức)|thu nhập|nhận được|hoàn tiền|được hoàn|"#,
                #"tien luong|thu nhap|hoan tien|"#,
                #"(?:월급|급여|수입|입금|환불|보너스|상여금)(?:이|은|는|을|를|도)?"#,
                #"(?:됨|됐\p{L}*|되었\p{L}*|받\p{L}*|들어\p{L}*)?|용돈(?:을)? ?받\p{L}*|"#,
                #"[وب]?(?:ال)?(?:راتب|دخل|مكافأة|استرداد|استرجاع|إيداع|حوالة واردة)|استلمت|قبضت)(?!\p{L})"#,
                "|工资(?!卡)|薪水|收入|奖金|退款|收到|收款(?!人|方)|报销|进账|薪資|獎金|退費|入帳|",
                "給料(?!日)|給与(?!日)|収入(?!印紙)|ボーナス(?!払い)|賞与(?!払い)|返金|受け取",
                "|(?<!\\p{L})(?:\(ukrainianIncome)|\(norwegianIncomeWords))(?!\\p{L})|",
                NativeThaiText.incomeWords + "|" + hindiIncomeWords,
                "|(?<!\\p{L})(?:" + NativeHebrewText.incomeWords + ")(?!\\p{L})",
            ].joined(),
            in: text)
    }

}

extension NativeCaptureParser {
    static func categoryHint(_ text: String, names: [String]) -> String? {
        let lowered = text.caseKey
        return names.first { name in
            let key = name.caseKey
            guard !key.isEmpty, let range = lowered.range(of: key) else { return false }
            if key.contains(where: NativeEastAsianText.isUnspaced) { return true }
            let before = range.lowerBound == lowered.startIndex ? nil : lowered[lowered.index(before: range.lowerBound)]
            let after = range.upperBound == lowered.endIndex ? nil : lowered[range.upperBound]
            guard
                !NativeEastAsianText.joinsWords(before) || NativeArabicText.isPrefix(lowered[..<range.lowerBound])
                    || NativeHebrewText.isPrefix(lowered[..<range.lowerBound])
            else { return false }
            let ending = String(lowered[range.upperBound...].prefix { $0.isLetter })
            return !NativeEastAsianText.joinsWords(after)
                || key.count > 1 && matches("^(?:\(koreanParticles))$", in: ending)
        }
    }

}

extension NativeCaptureParser {
    static func cleanName(
        _ text: String, removing ranges: [Range<String.Index>], language: String? = nil
    ) -> String {
        var value = ""
        var cursor = text.startIndex
        for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) where range.lowerBound >= cursor {
            value += text[cursor..<range.lowerBound] + " "
            cursor = range.upperBound
        }
        value += text[cursor...]
        value = withoutFiller(value, language: language)
        let words = value.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return words.trimmingCharacters(in: .punctuationCharacters.union(.whitespaces).union(.symbols))
    }

    private static func withoutFiller(_ value: String, language: String?) -> String {
        let shortWords = [
            "es": "|por|en", "pt": "|por|em|no|na", "it": "|per|ho", "fr": "|pour|chez", "pl": polishFillerWords,
            "nl": "|voor|bij|op|aan|ik|heb|kost|kostte|kocht|betaalde",
            "id": "|di|ke|untuk|buat|bayar|beli|seharga|sekitar|habis|tanggal|tgl",
            "vi": "|đã chi|chi|tiêu|hết|mất|khoảng|tầm|giá|vào|lúc", "fi": finnishFillerWords,
            "da": danishFillerWords,
        ]
        .merging(ukrainianShortWords) { first, _ in first }
        .merging(swedishShortWords) { first, _ in first }
        .merging(norwegianFillerWords) { first, _ in first }
        let filler =
            [
                #"(?<!\p{L})(for|on|at|spent|paid|pay|bought|cost|costs|about|"#,
                #"за|на|потратил\p{L}?|заплатил\p{L}?|купил\p{L}?|стоил\p{L}?|около|"#,
                "uitgegeven|betaald|gekocht|gekost|ongeveer|",
                "für|auf|bei|ausgegeben|bezahlt|gekauft|gekostet|kostet|ungefähr|etwa|",
                "j['’]ai|dépensée?s?|payée?s?|achetée?s?|coûte|coûté|environ|",
                "speso|spesi|pagato|pagati|comprato|comprati|costato|circa|",
                "gastei|paguei|comprei|custou|cerca de|gasté|pagué|compré|costó|unos|unas|",
                "[iİı]ç[iİı]n|harcad[iİı]m|öded[iİı]m|ald[iİı]m|tuttu|yaklaş[iİı]k|",
                "썼어요?|썼다|썼습니다|샀어요?|샀다|샀습니다|냈어요?|냈다|냈습니다|",
                "(?:결제|지출)(?:했어요?|했다|했습니다)?|정도|쯤|",
                "دفعت|اشتريت|صرفت|بمبلغ|مبلغ|حوالي|تقريب(?:ًا|اً|ا)|على|في|مقابل|بـ?|",
                NativeHebrewText.fillerWords,
                (language.flatMap { shortWords[$0] } ?? ""),
                #")(?!\p{L})"#,
                #"|(?<=\p{sc=Hangul}{2})(?:에서|에|를|(?<!마|가|노)을)(?!\p{L})"#,
                "|花费了?|花了|花費|支付了?|付了|买了|買了|用了|大約",
                "|(?:で|に|を)?(?:使った|使いました|払った|払いました|支払った|支払いました|買った|買いました)",
                #"|約(?=\s)|(?<=[\p{Han}\p{Katakana}\u30FC])(?:で|に|を)(?=\s|$)|^\s*の"#,
                "|(?<!\\p{L})(?:\(ukrainianFiller))(?!\\p{L})|" + NativeThaiText.fillerWords + "|" + hindiDailySpending,
            ].joined()
        return regex(filler, caseInsensitive: true).stringByReplacingMatches(
            in: value, range: NSRange(value.startIndex..., in: value), withTemplate: " ")
    }

    static func matches(_ pattern: String, in text: String) -> Bool {
        regex(pattern, caseInsensitive: true).firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    static func regex(_ pattern: String, caseInsensitive: Bool = false) -> NSRegularExpression {
        do {
            return try NSRegularExpression(pattern: pattern, options: caseInsensitive ? [.caseInsensitive] : [])
        } catch {
            preconditionFailure("capture pattern: \(error)")
        }
    }
}
