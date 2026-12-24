import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct AmountSample: Sendable {
    let refused: [String]
    let counted: String
}

private let amountSamples: [AppLanguage: AmountSample] = [
    .english: .init(refused: ["It was twenty.", "Paid in dollars."], counted: "Spending rose over 3 days."),
    .russian: .init(refused: ["Это было двадцать.", "Это в рублях."], counted: "Расходы росли 3 дня."),
    .latinAmericanSpanish: .init(
        refused: ["Fueron veinte.", "Se pagó en dólares."], counted: "El gasto subió en 3 días."),
    .brazilianPortuguese: .init(refused: ["Foram vinte.", "Pago em reais."], counted: "O gasto subiu em 3 dias."),
    .french: .init(refused: ["Il y en a douze.", "C'est en francs."], counted: "La hausse a duré 3 jours."),
    .german: .init(refused: ["Es waren zwanzig.", "Es waren Franken."], counted: "Der Anstieg dauerte 3 Tage."),
    .italian: .init(
        refused: ["Sono due.", "Sono sei.", "Pagato in sterline."], counted: "La spesa è salita in 3 giorni."),
    .turkish: .init(refused: ["Yirmi oldu.", "Dolar ile ödendi."], counted: "Harcama 3 günde arttı."),
    .japanese: .init(refused: ["支出はゼロでした。", "ドルで支払いました。"], counted: "直近3日間で支出が増えました。"),
    .korean: .init(refused: ["두 건이 있었어요.", "달러로 냈어요."], counted: "3일 동안 지출이 늘었어요."),
    .simplifiedChinese: .init(refused: ["花了三百。", "用美元支付。"], counted: "支出在 3 天内增加。"),
    .traditionalChinese: .init(refused: ["花了兩天。", "以日圓支付。"], counted: "支出在 3 天內增加。"),
    .arabic: .init(
        refused: [
            "كان عشرين.", "دفعت بالدولار.", "دفعت ٧٠.", "كانت خمسة وعشرين.", "أنفقت ثلاثة آلاف.",
            "كانت خمسمئة.", "أنفقت بألفين.",
        ],
        counted: "ارتفع الإنفاق خلال 3 أيام."),
    .indonesian: .init(
        refused: [
            "Jumlahnya dua ratus.", "Dibayar dalam rupiah.", "Sekitar 2 juta.", "Totalnya seribu.",
            "Habis tujuh puluh ribu.",
        ],
        counted: "Naik selama 3 hari."),
    .hindi: .init(
        refused: ["यह बीस था।", "रुपये में भुगतान।", "खर्च पच्चीस रहा।", "करीब दो लाख खर्च हुए।", "खर्च ५००० रहा।"],
        counted: "खर्च 3 दिन में बढ़ा।"),
    .vietnamese: .init(
        refused: [
            "Đó là hai mươi.", "Trả bằng đồng.", "Tốn năm trăm.", "Khoảng 70 nghìn.",
            "Tốn mỗi ngày 20 đô.", "Mỗi tháng 5 tỷ.", "Tốn mỗi ngày 20.", "Tốn năm\u{00A0}trăm.", "Tốn năm  trăm.",
            "Trả bằng đồng.".decomposedStringWithCanonicalMapping,
        ],
        counted: "Đồng thời, chi tiêu tháng 9 năm 2026 tăng 3 ngày; hai tài khoản không đổi theo tỷ giá."),
    .thai: .init(refused: ["ใช้ไปยี่สิบ", "จ่ายเป็นบาท"], counted: "รายจ่ายเพิ่มขึ้นใน 3 วัน"),
    .polish: .init(
        refused: [
            "To było dwadzieścia.", "Zapłacono w złotych.", "Wydano około pięćset.", "To kilka tysięcy.",
            "Zostało pięćdziesiąt.", "Wydano piętnaście na jedzenie.", "Wydano 50 na jedzenie.",
        ], counted: "W ten sposób wydatki rosły przez 3 dni."),
    .ukrainian: .init(
        refused: ["Це було двадцять.", "Сплачено в гривнях.", "Вийшло пʼятдесят.", "Це дев’ять тисяч."],
        counted: "Витрати сім’ї зростали 3 дні."),
    .dutch: .init(
        refused: ["Het was twintig.", "Betaald in dollars.", "Het waren er vijfentwintig.", "Ongeveer tweehonderd."],
        counted: "De uitgaven stegen in 3 dagen."),
    .swedish: .init(
        refused: [
            "Det var tjugo.", "Betalat i kronor.", "Det var tjugofem.", "Ungefär tvåhundra.", "Det kostade tolv.",
            "Omkring 2 tkr.",
        ], counted: "Under 2026 ökade utgifterna de senaste 3 dagarna."),
    .danish: .init(
        refused: [
            "Det var tyve.", "Betalt i kroner.", "Det var femogtyve.", "Omkring tohundrede.", "Der gik halvtreds.",
            "Cirka 2 tusind.", "Du brugte 50 på mad.",
        ], counted: "Udgifterne steg på 3 dage fra den 3. maj."),
    .norwegian: .init(
        refused: [
            "Det var tjue.", "Betalt i kroner.", "Det var tjuefem.", "Omtrent tohundre.", "Det var femogtyve.",
            "Det ble tredve.", "Det ble femten.",
        ], counted: "Utgiftene økte på 3 dager."),
    .finnish: .init(
        refused: [
            "Se oli kaksikymmentä.", "Maksettu 50 euroa.", "Se nousi kahdestakymmenestä.",
            "Menot olivat sadalla suuremmat.",
            "Niitä oli kaksikymmentäviisi.", "Noin viisisataa.", "Kulut olivat kaksitoista.",
        ],
        counted: "Menot kasvoivat 3 päivässä satamassa toista kertaa."),
    .hebrew: .init(
        refused: [
            "זה היה עשרים.", "שולם בדולרים.", "הוצאו שלושה אלפים.", "בסביבות מאתיים.", "זה עלה בחמישים.",
            "כמה מאות אגורות.", "יצא 70 על מזון.", "ההוצאות עלו בכמאתיים.",
        ],
        counted: "מאז שנת 2026 ההוצאות עלו ב-3 הימים שאחרי 24 בדצמבר, וזה מאלף, ויש לקטגוריה משקל גדול."),
]

struct NativeConversationAmountTests {
    @Test(arguments: AppLanguage.allCases)
    func eachLanguageRefusesItsAmountWordsAndKeepsACount(language: AppLanguage) async throws {
        let sample = try #require(amountSamples[language])
        for text in sample.refused {
            let record = try await answer(text, language: language)
            #expect(record.failure == .unverifiedAmount, "\(text)")
        }
        let record = try await answer(sample.counted, language: language)
        #expect(record.state == .validated, "\(sample.counted)")
    }

    @Test(arguments: [
        "You spent 70.00 on groceries.", "You spent €70 on groceries.", "You spent seventy EUR on groceries.",
        "Вы потратили ٧٠ на еду.", "Вы потратили тысячу рублей.", "It was two hundred dollars.",
        "Это пять млн руб.", "Осталось полмиллиона.", "It was five hundred thousand.", "It costs 100 yen.",
        "Paid in eur.", "Paid in GBP.", "It was half-million.",
        "Groceries rose to {v999}.",
        "You spent about fifty on food.", "It took three days.", "Потрачено около пятидесяти.", "Это заняло три дня.",
        "You spent 50 on food.", "You spent 500 monthly.", "It rose by 20%.", "About 1,000 days.", "It was 0.5 days.",
        "Потрачено 50 за 3 дня.", "It was v3 days.",
        "There was a 1200 charge.", "Spending of 1500 may exceed it.", "Ушло 1500 разными покупками.",
        "Оплачено 1500 платежом.", "It took 3 day.",
        "There were 1200 charges.", "Было 1500 покупок.", "It took 900 days.", "Rose in 9 of 5 categories.",
        "It rose in 1999.", "It rose on November 45.", "There were 2026 charges.",
        "You spent 1500 of 2026 on rent.", "You spent 20 of 31 October.", "You spent 2026 on food.",
        "There was a 2026 charge.",
        "Du hast etwa zwanzig ausgegeben.", "Es waren zweihundert Franken.", "Das sind 3 Mio.",
        "Ausgaben von 1500 im Januar.",
        "Es waren fünfundzwanzig.", "Etwa dreissig.", "Ausgaben von 2026 für Miete.",
        "Du hast im Januar 30 ausgegeben.",
        "Gastaste cincuenta en comida.", "Fueron doscientos dólares.", "Gastaste 50 en comida.",
        "Costó mil pesos.", "Fueron 1500 compras.", "Fueron miles de quetzales.",
        "Vous avez dépensé mille francs.", "Il reste douze euros.", "Vous avez dépensé 50 pour manger.",
        "Vous avez dépensé 1 sur 2 jours.",
        "Hai speso settanta euro.", "Sono cinque milioni.", "Circa duecento dollari.", "Ci sono voluti tre giorni.",
        "Você gastou cinquenta reais.", "Foram três mil.", "Foram 1500 compras.",
        "Você teve um gasto de 2026.", "Um total de 2026 em comida.", "Foram duzentas compras.",
        "Bin lira harcadınız.", "İki yüz dolar tuttu.", "Yaklaşık ELLİ harcandı.", "Gıdaya 50 harcadınız.",
        "Üç gün sürdü.", "500 TL ödendi.", "Toplam 2026’ydı.", "Harcama 2026’ya ulaştı.", "Beşyüz harcandı.",
        "Onbin tuttu.", "Ellisi gitti.",
        "食費は50でした。", "食費は5万円でした。", "約7000ドル使いました。", "支出はゼロでした。", "支払いはGBPでした。",
        "식비로 50을 썼어요.", "오십달러를 썼어요.", "오천 엔이에요.", "식비오천원이에요.", "삼만오천여 원이에요.",
        "커피에 12 월요일에 썼어요.", "커피에 3 주로 썼어요.", "식비로 오만 썼어요.", "9월 30 일반 지출이에요.",
        "7만 원을 썼어요.", "오천 원이에요.", "수백만 원이에요.", "70달러였어요.", "1500건이 있었어요.", "두 건이 있었어요.",
        "900일 걸렸어요.",
        "你花了三百元。", "花了兩千塊錢。", "金額約五萬。", "以美元支付。", "食物花了 50。", "這花了三天。",
        "五〇〇元。", "三万元。", "壹佰元。", "三圓。", "花了一元。", "兩天。",
        "Foram catorze.", "Foram catorze compras.", "Fueron centenares.", "Sono quarantadue.",
        "Ellide kaldı.", "Harcama elliydi.", "Una quarantina di spese.",
        "ใช้ไปสองพัน", "จ่ายไปพันห้า", "ใช้ไปเป็นพัน", "ราคาห้าเยน", "ยอดใช้จ่ายเดือนกันยายน 2500",
        "ยอดใช้จ่ายเดือนกันยายน 2560",
        "ประมาณหลายหมื่น", "ห้าร้อยกว่า", "จ่ายไปร้อยบาท", "ใช้ไปหลักแสน", "ซื้อสามครั้ง", "ใช้ไป 5000",
        "จ่าย ฿50",
    ])
    func unvalidatedAmountIsRefusedWithNoSentence(text: String) async throws {
        let record = try await answer(text)
        #expect(record.state == .refused)
        #expect(record.failure == .unverifiedAmount)
        #expect(record.selection == nil)
        #expect(record.answer == nil)
    }

    @Test(arguments: [
        "大约花了三百元。", "花了35笔钱。", "多花了五百。", "花了2万。", "花了五十块。", "大约八十五。", "省了二十。", "几百块。",
        "数万。", "百分之三十。", "花了三百不到。", "三百日圆。", "花了三五〇。",
        "花了一千万不到。", "花了一千萬不到。", "花了几千万不止。", "超支数千万不止。", "超支上千万不止", "超支上千萬不止",
        "数千万不足しました。", "花了千万不到。", "只花了十分钱。", "花了幾塊。", "花了數十圓。",
    ])
    func aChineseAmountInTextIsRefused(text: String) async throws {
        #expect(try await answer(text).failure == .unverifiedAmount)
    }

    @Test(arguments: [
        "你可以减少一些外出就餐。", "从1月开始记录。", "2笔记录需要核对。", "元旦前后开支较多。", "千万不要超支。",
        "請千萬不要超支。", "请在5号前核对。", "請在31號前核對。",
    ])
    func ordinaryChineseSentencesPass(text: String) async throws {
        #expect(try await answer(text).state == .validated)
    }

    @Test(arguments: [(AppLanguage.latinAmericanSpanish, false), (.english, true)])
    func onceIsAnAmountOnlyInSpanish(language: AppLanguage, passes: Bool) async throws {
        let record = try await answer("You paid once, en total once.", language: language)
        #expect((record.state == .validated) == passes)
    }

    @Test(arguments: [
        (AppLanguage.turkish, "Sol taraftaki kategori arttı."),
        (.latinAmericanSpanish, "Ten en cuenta tus gastos."),
        (.english, "The ellipse shows it."),
        (.english, "Spending in 2026 an outlier."),
        (.english, "Elliot joined the quarantine after the centenary."),
        (.english, "Your contribution is familiar."),
        (.thai, "ความสัมพันธ์ของหมวดหมู่และบทบาทของร้านค้า"),
        (.thai, "มีหลายพันธุ์ไม้และร้อยละของการใช้จ่ายเพิ่มขึ้น"),
        (.thai, "รายจ่ายเพิ่มขึ้นตั้งแต่วันที่ 1 กันยายน 2569"),
        (.thai, "รายจ่ายในเดือนกันยายน พ.ศ. 2569 สูงขึ้น"),
        (.thai, "หมวดหมู่หนึ่งในนั้นเพิ่มขึ้นใน 2 สัปดาห์"),
        (.thai, "การใช้จ่ายของหนึ่งเดือนเป็นพันธมิตรกับบาทหลวง"),
    ])
    func wordsThatOnlyResembleAmountsPass(language: AppLanguage, text: String) async throws {
        #expect(try await answer(text, language: language).state == .validated)
    }

    @Test func ordinaryWordsPass() async throws {
        let text = "You should try to spend less on all recent centres in Europe."
        #expect(try await answer(text).state == .validated)
    }

    @Test(arguments: [
        "Spending rose over 3 days in 2 categories since 2026-10-01.", "Рост за 3 дня в 2 категориях с 1 ноября.",
        "This one is the largest of 2 records.", "Одна из 2 записей выше остальных.",
        "1 of 2 categories rose in 24 hours.", "Было 2 платежа и 1 покупка.",
        "Spending rose in 2026.", "Рост в сентябре 2026 года.", "It rose on September 1.",
        "It rose on September 1, 2026.", "Рост в течение 3-х дней с 1-го сентября.", "Рост в сентябре 2026.",
        "Anstieg über 3 Tage in 2 Kategorien seit 2026-10-01.", "1 von 2 Kategorien ist gestiegen.",
        "Anstieg im September 2026.", "Anstieg am 1. September 2026.",
        "El gasto subió en 3 días en 2 categorías desde 2026-10-01.", "Subió en septiembre de 2026.",
        "Subió el 1 de septiembre.", "1 de 2 categorías subieron en 24 horas.",
        "Hausse sur 3 jours dans 2 catégories depuis le 1er septembre.", "1 sur 2 catégories a augmenté en 2026.",
        "È salita in 3 giorni in 2 categorie.", "Aumento nel settembre 2026.", "Aumento il 1 settembre.",
        "O gasto subiu em 3 dias em 2 categorias.", "Subiu em 1 de setembro de 2026.", "1 de 2 categorias subiu.",
        "Subiu em setembro de 2026.",
        "Harcama 3 günde 2 kategoride arttı.", "2 ödeme ve 1 alışveriş vardı.", "1 Eylül tarihinde arttı.",
        "2026’da arttı.", "Eylül 2026’da arttı.",
        "直近3日間で2件の支出が増えました。", "2026年9月1日に支出が増えました。", "2カテゴリで9月に増えました。",
        "一番上の2件が一部を占めます。",
        "3일 동안 2개 카테고리에서 지출이 늘었어요.", "2026-10-01부터 늘었어요.", "9월 1일에 늘었어요.",
        "2026년 9월에 늘었어요.", "12월23일부터 2건이 있었어요.", "회원 지원 병원 사원", "식비가 두 번째로 커요.",
        "1주일 동안 2건이었습니다.",
        "支出在 3 天內增加，涉及 2 個分類。", "2026年9月1日起支出增加。", "其中一筆高於另外 2 筆紀錄。",
    ])
    func countsAndPeriodsInDigitsPass(text: String) async throws {
        let record = try await answer(text)
        #expect(record.state == .validated)
        #expect(record.answer?.sentences.first?.parts == [.text(text)])
    }

    @Test(arguments: [
        (AppLanguage.italian, "Hai speso ventimila."), (.italian, "Hai speso undicimila."),
        (.italian, "Hai speso duemilacinquecento."), (.italian, "Hai speso centoventi."),
        (.italian, "Hai speso trecentocinquanta."), (.korean, "지출은 오십만이었습니다."),
        (.korean, "지출 총액은 백만입니다."), (.korean, "삼만 오천입니다"), (.korean, "식비로 삼만을 사용했습니다."),
        (.korean, "식비 합계: 이십만."), (.korean, "식비는 오십만 이상이에요."), (.korean, "식비는 삼만까지 늘었어요."),
        (.korean, "식비는 천오백입니다."), (.korean, "식비는 백이십만입니다."), (.korean, "지출은 이만입니다."),
        (.italian, "Hai speso centuno."), (.italian, "Hai speso trecentottanta."),
        (.english, "You spent a few grand on travel."), (.turkish, "Toplam on harcadın."),
        (.french, "Il y en a septante."),
        (.brazilianPortuguese, "Foram dezasseis."), (.english, "You spent half a grand."),
    ])
    func aCompoundNumberIsAnAmount(language: AppLanguage, text: String) async throws {
        #expect(try await answer(text, language: language).state != .validated)
    }

    @Test(arguments: [
        (AppLanguage.italian, "La spesa dei trasporti è salita."), (.korean, "이번 달 식비만 늘었어요."),
        (.korean, "이 카테고리의 지출이 천천히 늘었어요."), (.english, "The undue rise is a grand total of 3 days."),
        (.korean, "이천의 주유비가 늘었어요."), (.korean, "백조의 호수 공연 티켓이 있어요."), (.korean, "오늘은 이만."),
        (.korean, "지출 구조를 확인하세요."), (.korean, "천만의 말씀이에요."), (.korean, "만일의 경우에 대비하세요."),
        (.english, "You booked a grand tour of the city."), (.turkish, "Add-on abonelikleri arttı."),
        (.english, "Spending on food rose."), (.dutch, "Ten opzichte van vorige maand zijn de uitgaven gestegen."),
        (.dutch, "Je gaf vooral binnen de categorie eten meer uit."),
        (.dutch, "In onze analyse stegen de uitgaven."), (.dutch, "Dit zijn onontkoombare kosten."),
        (.dutch, "De contributie steeg sinds maart."), (.english, "Spending on pond supplies rose."),
        (.french, "Nul doute que les dépenses ont augmenté."), (.turkish, "Harcama önceki aya göre arttı."),
        (.english, "Spending on fire insurance rose."),
        (.italian, "La mia analisi mostra un aumento."),
        (.indonesian, "Pengeluaran untuk pariwisata naik."),
        (.indonesian, "Sesuaikan anggaran dengan kebutuhannya."),
        (.finnish, "Tarkista, mille tilille maksu kirjattiin."),
        (.swedish, "Utgifterna ökade från 2026."),
    ])
    func anOrdinaryWordIsNotAnAmount(language: AppLanguage, text: String) async throws {
        #expect(try await answer(text, language: language).state == .validated)
    }

    @Test(arguments: [
        "Dagligvarer sto for mest av utgiftene.", "Utgiftene økte i 2026.", "Utgiftene økte 1. desember.",
    ])
    func ordinaryNorwegianSentencesPass(text: String) async throws {
        let record = try await answer(text, language: .norwegian)
        #expect(record.state == .validated, "\(text)")
    }

    private func answer(_ text: String, language: AppLanguage = .english) async throws -> NativeAnalysisRecord {
        let harness = try ConversationHarness { _ in .init(sentences: [.init(text: text, evidence: [])]) }
        return try await harness.ask(language: language)
    }
}
