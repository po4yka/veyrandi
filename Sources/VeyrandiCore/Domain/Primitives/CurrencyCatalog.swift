/// Pinned fiat currency catalog. Acceptance and minor-unit precision never depend on the operating system.
///
/// Provenance: the code set is a one-time snapshot of the CLDR ISO list shipped with the macOS 27 SDK (308 codes).
/// Metal, fund, unit-of-account, composite and test codes are removed. The rest are circulating fiat codes
/// and withdrawn fiat codes that dated records can still use. Minor-unit exponents follow ISO 4217: 0 for the
/// zero-exponent codes below, 3 for the three-exponent codes below and 2 for every other code. The SIX ISO 4217
/// XML lists were not fetched while writing this file; replace this snapshot with them when they are available.
enum CurrencyCatalog {
    static func minorUnits(for code: String) -> Int? { exponents[code] }
    static var supportedCodes: [String] { exponents.keys.sorted() }

    private static let zeroExponent = """
        ADP BEF BIF BYB BYR CLP DJF ESP GNF GRD ISK ITL JPY KMF KRW LUF MGF PTE PYG RWF TPE TRL UGX VND VUV
        XAF XOF XPF
        """
    private static let threeExponent = """
        BHD IQD JOD KWD LYD OMR TND
        """
    private static let twoExponent = """
        AED AFA AFN ALK ALL AMD ANG AOA AOK AON AOR ARA ARL ARM ARP ARS ATS AUD AWG AZM AZN BAD BAM BAN BBD
        BDT BEC BEL BGL BGM BGN BGO BMD BND BOB BOL BOP BRB BRC BRE BRL BRN BRR BRZ BSD BTN BUK BWP BYN BZD
        CAD CDF CHF CLE CNH CNX CNY COP CRC CSD CSK CUC CUP CVE CYP CZK DDM DEM DKK DOP DZD ECS EEK EGP ERN
        ESA ESB ETB EUR FIM FJD FKP FRF GBP GEK GEL GHC GHS GIP GMD GNS GQE GTQ GWE GWP GYD HKD HNL HRD HRK
        HTG HUF IDR IEP ILP ILR ILS INR IRR ISJ JMD KES KGS KHR KPW KRH KRO KYD KZT LAK LBP LKR LRD LSL LSM
        LTL LTT LUC LUL LVL LVR MAD MAF MCF MDC MDL MGA MKD MKN MLF MMK MNT MOP MRO MRU MTL MTP MUR MVP MVR
        MWK MXN MXP MYR MZE MZM MZN NAD NGN NIC NIO NLG NOK NPR NZD PAB PEI PEN PES PGK PHP PKR PLN PLZ QAR
        RHD ROL RON RSD RUB RUR SAR SBD SCR SDD SDG SDP SEK SGD SHP SIT SKK SLE SLL SOS SRD SRG SSP STD STN
        SUR SVC SYP SZL THB TJR TJS TMM TMT TOP TRY TTD TWD TZS UAH UAK UGS USD UYP UYU UZS VEB VED VEF VES
        VNN WST XCD XCG YDD YER YUD YUM YUN YUR ZAL ZAR ZMK ZMW ZRN ZRZ ZWD ZWG ZWL ZWR
        """

    private static let exponents: [String: Int] = {
        var result: [String: Int] = [:]
        for (text, exponent) in [(zeroExponent, 0), (twoExponent, 2), (threeExponent, 3)] {
            for code in text.split(whereSeparator: \.isWhitespace) { result[String(code)] = exponent }
        }
        return result
    }()
}
