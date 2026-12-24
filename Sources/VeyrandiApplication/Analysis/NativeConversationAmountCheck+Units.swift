import VeyrandiCore

extension NativeConversationAmountCheck {
    static func kind(of unit: String, count: Int, language: AppLanguage) -> Counted? {
        if let entry = (unspacedUnits + thaiUnits).first(where: { unit.hasPrefix($0.0) }) { return entry.1 }
        if let kind = wordsByLanguage[language]?.counted[unit] { return kind }
        if language == .english, count == 1, let entry = units[unit] { return entry.kind }
        if let kind = countedWords[unit] { return kind }
        if let kind = turkishForms[unit] { return kind }
        if let entry = units[unit], count == 1 { return entry.kind }
        if let entry = units.values.first(where: { $0.plural == unit }) { return entry.kind }
        if let kind = koreanKind(of: unit) { return kind }
        guard countedForms.contains(unit) else { return nil }
        return countedStarts.first { unit.hasPrefix($0.0) }?.1 ?? .record
    }

    private static func koreanKind(of unit: String) -> Counted? {
        koreanUnits.first { word, _ in
            guard unit.hasPrefix(word) else { return false }
            let ending = String(unit.dropFirst(word.count))
            let endings = "^(?:간|째|치)?(?:\(NativeCaptureParser.koreanParticles))?$"
            return ending.isEmpty || NativeCaptureParser.matches(endings, in: ending)
        }?.1
    }
}

extension NativeConversationAmountCheck {
    private static let unspacedUnits: [(String, Counted)] = [
        ("個月", .month), ("个月", .month), ("か月", .month), ("カ月", .month), ("ヶ月", .month),
        ("個分類", .category), ("個類別", .category), ("个分类", .category), ("カテゴリ", .category),
        ("個帳戶", .account), ("个账户", .account), ("口座", .account), ("個訂閱", .subscription),
        ("个订阅", .subscription), ("項訂閱", .subscription), ("项订阅", .subscription), ("個預算", .budget),
        ("个预算", .budget), ("個計畫", .plan), ("个计划", .plan), ("項計畫", .plan), ("项计划", .plan),
        ("個小時", .hour), ("个小时", .hour), ("小時", .hour), ("小时", .hour), ("時間", .hour), ("個星期", .week),
        ("个星期", .week), ("星期", .week), ("週", .week), ("周", .week), ("天", .day), ("日間", .day),
        ("年", .year), ("筆", .record), ("笔", .record), ("条", .record), ("次", .record), ("件", .record),
        ("回", .record), ("つ", .record),
    ]
    private static let koreanUnits: [(String, Counted)] = [
        ("개월", .month), ("시간", .hour), ("주일", .week), ("달", .month), ("일", .day), ("주", .week), ("년", .year),
        ("건", .record), ("개", .record), ("번", .record), ("회", .record), ("곳", .record),
    ]
    private static let turkishForms: [String: Counted] = [
        "gün": .day, "günde": .day, "günden": .day, "günü": .day, "günlük": .day, "hafta": .week, "haftada": .week,
        "haftadan": .week, "haftalik": .week, "ay": .month, "ayda": .month, "aydan": .month, "aylik": .month,
        "yil": .year, "yilda": .year, "yildan": .year, "yillik": .year, "saat": .hour, "saatte": .hour,
        "saatten": .hour, "saatlik": .hour, "kayit": .record, "kayitta": .record, "kayittan": .record,
        "işlem": .record, "işlemde": .record, "işlemden": .record, "ödeme": .record, "ödemede": .record,
        "ödemeden": .record, "alişveriş": .record, "alişverişte": .record, "alişverişten": .record, "kez": .record,
        "kere": .record, "kategori": .category, "kategoride": .category, "kategoriden": .category,
        "hesap": .account, "hesapta": .account, "hesaptan": .account, "abonelik": .subscription,
        "abonelikte": .subscription, "abonelikten": .subscription, "bütçe": .budget, "bütçede": .budget,
        "bütçeden": .budget, "plan": .plan, "planda": .plan, "plandan": .plan,
    ]
}

extension NativeConversationAmountCheck {
    private static let units: [String: (plural: String, kind: Counted)] = [
        "day": ("days", .day), "week": ("weeks", .week), "month": ("months", .month), "year": ("years", .year),
        "hour": ("hours", .hour), "record": ("records", .record), "transaction": ("transactions", .record),
        "payment": ("payments", .record), "purchase": ("purchases", .record), "charge": ("charges", .record),
        "item": ("items", .record), "merchant": ("merchants", .record), "time": ("times", .record),
        "category": ("categories", .category), "account": ("accounts", .account),
        "subscription": ("subscriptions", .subscription), "budget": ("budgets", .budget), "plan": ("plans", .plan),
        "dia": ("dias", .day), "día": ("días", .day), "semana": ("semanas", .week), "mês": ("meses", .month),
        "mes": ("meses", .month), "ano": ("anos", .year), "año": ("años", .year), "hora": ("horas", .hour),
        "registro": ("registros", .record), "lançamento": ("lançamentos", .record),
        "transação": ("transações", .record), "transacción": ("transacciones", .record),
        "pagamento": ("pagamentos", .record), "pago": ("pagos", .record), "compra": ("compras", .record),
        "cobrança": ("cobranças", .record), "cargo": ("cargos", .record), "artículo": ("artículos", .record),
        "comercio": ("comercios", .record), "vez": ("vezes", .record), "categoria": ("categorias", .category),
        "categoría": ("categorías", .category), "conta": ("contas", .account), "cuenta": ("cuentas", .account),
        "assinatura": ("assinaturas", .subscription), "suscripción": ("suscripciones", .subscription),
        "orçamento": ("orçamentos", .budget), "presupuesto": ("presupuestos", .budget), "plano": ("planos", .plan),
    ]
    private static let countedStarts: [(String, Counted)] = [
        ("недел", .week), ("месяц", .month), ("год", .year), ("лет", .year), ("час", .hour), ("дн", .day),
        ("день", .day), ("категори", .category), ("подписк", .subscription), ("бюджет", .budget),
        ("счёт", .account), ("счет", .account), ("tag", .day), ("woche", .week), ("monat", .month), ("jahr", .year),
        ("stunde", .hour), ("kategorie", .category), ("konto", .account), ("konten", .account),
        ("abo", .subscription), ("pläne", .plan), ("semaine", .week), ("mois", .month), ("an", .year),
        ("heure", .hour), ("jour", .day), ("catégorie", .category), ("abonnement", .subscription),
        ("compte", .account), ("giorn", .day), ("settiman", .week), ("mes", .month), ("ann", .year), ("or", .hour),
        ("categori", .category), ("cont", .account), ("abbonament", .subscription), ("budget", .budget),
        ("pian", .plan), ("plan", .plan),
    ]
    private static let countedForms: Set<String> = [
        "день", "дня", "дней", "дни", "днях", "дням", "неделя", "недели", "недель", "неделю", "неделях", "неделям",
        "месяц", "месяца", "месяцев", "месяцах", "месяцам", "год", "года", "лет", "годах", "годам", "час", "часа",
        "часов", "часах", "запись", "записи", "записей", "записях", "записям", "операция", "операции", "операций",
        "операциях", "операциям", "транзакция", "транзакции", "транзакций", "транзакциях", "платёж", "платеж",
        "платежа", "платежей", "платежах", "платежам", "покупка", "покупки", "покупок", "покупках", "покупкам",
        "покупку", "категория", "категории", "категорий", "категориях", "категориям", "категорию", "счёт", "счет",
        "счёта", "счета", "счетов", "счётах", "счетах", "подписка", "подписки", "подписок", "подписках",
        "подпискам", "подписку", "бюджет", "бюджета", "бюджетов", "бюджетах", "бюджетам", "списание", "списания",
        "списаний", "списаниях", "раз", "раза", "tag", "tage", "tagen", "woche", "wochen", "monat", "monate",
        "monaten", "jahr", "jahre", "jahren", "stunde", "stunden", "eintrag", "einträge", "einträgen", "buchung",
        "buchungen", "transaktion", "transaktionen", "zahlung", "zahlungen", "kauf", "käufe", "käufen", "kategorie",
        "kategorien", "konto", "konten", "abo", "abos", "abonnement", "abonnements", "pläne", "plänen", "mal",
        "jour", "jours", "semaine", "semaines", "mois", "an", "ans", "année", "années", "heure", "heures",
        "opération", "opérations", "paiement", "paiements", "achat", "achats", "prélèvement", "prélèvements",
        "catégorie", "catégories", "compte", "comptes", "fois", "giorno", "giorni", "settimana", "settimane",
        "mese", "mesi", "anno", "anni", "ora", "ore", "movimento", "movimenti", "transazione", "transazioni",
        "pagamento", "pagamenti", "acquisto", "acquisti", "addebito", "addebiti", "spesa", "spese", "volta",
        "volte", "categoria", "categorie", "conto", "conti", "abbonamento", "abbonamenti", "budget", "piano",
        "piani", "itens", "planes", "veces",
    ]
}
