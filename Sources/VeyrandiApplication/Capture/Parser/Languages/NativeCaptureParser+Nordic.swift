extension NativeCaptureParser {
    static let nordicBalanceWords = [
        finnishBalanceWords, swedishBalanceWords, danishBalanceWords, norwegianBalanceWords,
    ].joined(separator: "|")
    static let nordicSummaryWords =
        "spenderat|mottaget|inkomster|utgifter|brukt|mottatt|inntekter|brugt|modtaget|udgifter|indtægter|"
        + "käytetty|saatu|menot|tulot"
    static let nordicStatementWords =
        "kontoutdrag|kontohändelser|transaktioner|kontoutskrift|transaksjoner|kontoudtog|posteringer|"
        + "tiliote|tilitapahtumat|tapahtumat"
    static let nordicHeadingWords =
        "totalt|summa|att|betala|från|till|sum|å|betale|til|fra|alt|i|at|per|pr|dato|saldo|"
        + "yhteensä|loppusumma|maksettava(?:a)?"
}
