import Testing
import VeyrandiCore

struct CurrencyTests {
    @Test(
        "Precision that differs from the pinned catalog is rejected", arguments: [("EUR", 3), ("JPY", 2), ("KWD", 2)])
    func precisionMismatch(code: String, minorUnits: Int) {
        #expect(throws: DomainValidationError.invalidValue("currency precision")) {
            try Currency(code: code, minorUnits: minorUnits)
        }
    }

    @Test(
        "Excluded classes and malformed codes fail",
        arguments: [
            "XAU", "XAG", "XDR", "XXX", "XFO", "XFU", "XRE", "XEU", "CLF", "BOV", "USN", "UYI", "BTC", "ZZZ", "eur",
            "EU",
        ])
    func excludedCodes(code: String) {
        #expect(throws: DomainValidationError.self) { try Currency(code: code, minorUnits: 2) }
    }

    @Test(
        "Pinned fiat codes are accepted with ISO minor units",
        arguments: [
            ("DEM", 2), ("XAF", 0), ("XOF", 0), ("XPF", 0), ("XCD", 2), ("EUR", 2), ("JPY", 0), ("KWD", 3), ("BHD", 3),
            ("CHF", 2), ("GBP", 2), ("HUF", 2), ("COP", 2), ("ITL", 0), ("IQD", 3),
        ])
    func acceptedCodes(code: String, minorUnits: Int) throws {
        #expect(try Currency(code: code, minorUnits: minorUnits).code == code)
    }

    @Test("A supported code makes the same currency as the throwing initializer, and other codes make none")
    func supportedCode() throws {
        for code in ["EUR", "JPY", "KWD", "XAF"] {
            #expect(Currency(supportedCode: code) == (try Currency(code: code)))
        }
        for code in ["XAU", "BTC", "eur", "EU", ""] { #expect(Currency(supportedCode: code) == nil) }
        #expect(Currency.supported.map(\.code) == Currency.supportedCodes)
    }

    @Test("A currency quantization uses the catalog minor units", arguments: [("EUR", 2), ("JPY", 0), ("KWD", 3)])
    func quantization(code: String, minorUnits: Int) throws {
        #expect(try Currency(code: code).quantization == (try DecimalQuantization(scale: minorUnits)))
    }

    @Test(
        "A currency created from a code carries the catalog precision",
        arguments: [
            ("EUR", 2), ("JPY", 0), ("KWD", 3), ("BHD", 3), ("DEM", 2), ("XAF", 0),
        ])
    func catalogPrecision(code: String, minorUnits: Int) throws {
        let currency = try Currency(code: code)
        #expect(currency.code == code)
        #expect(currency.minorUnits == minorUnits)
        #expect(currency == (try Currency(code: code, minorUnits: minorUnits)))
    }

    @Test("The accepted code set is the pinned literal list, not operating-system data")
    func pinnedCodeSet() {
        var accepted: [String] = []
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for first in letters {
            for second in letters {
                for third in letters {
                    let code = String([first, second, third])
                    if (try? Currency(code: code)) != nil { accepted.append(code) }
                }
            }
        }
        #expect(accepted == Self.pinnedCodes.split(whereSeparator: \.isWhitespace).map(String.init))
    }

    private static let pinnedCodes = """
        ADP AED AFA AFN ALK ALL AMD ANG AOA AOK AON AOR ARA ARL ARM ARP ARS ATS AUD AWG AZM AZN BAD BAM BAN
        BBD BDT BEC BEF BEL BGL BGM BGN BGO BHD BIF BMD BND BOB BOL BOP BRB BRC BRE BRL BRN BRR BRZ BSD BTN
        BUK BWP BYB BYN BYR BZD CAD CDF CHF CLE CLP CNH CNX CNY COP CRC CSD CSK CUC CUP CVE CYP CZK DDM DEM
        DJF DKK DOP DZD ECS EEK EGP ERN ESA ESB ESP ETB EUR FIM FJD FKP FRF GBP GEK GEL GHC GHS GIP GMD GNF
        GNS GQE GRD GTQ GWE GWP GYD HKD HNL HRD HRK HTG HUF IDR IEP ILP ILR ILS INR IQD IRR ISJ ISK ITL JMD
        JOD JPY KES KGS KHR KMF KPW KRH KRO KRW KWD KYD KZT LAK LBP LKR LRD LSL LSM LTL LTT LUC LUF LUL LVL
        LVR LYD MAD MAF MCF MDC MDL MGA MGF MKD MKN MLF MMK MNT MOP MRO MRU MTL MTP MUR MVP MVR MWK MXN MXP
        MYR MZE MZM MZN NAD NGN NIC NIO NLG NOK NPR NZD OMR PAB PEI PEN PES PGK PHP PKR PLN PLZ PTE PYG QAR
        RHD ROL RON RSD RUB RUR RWF SAR SBD SCR SDD SDG SDP SEK SGD SHP SIT SKK SLE SLL SOS SRD SRG SSP STD
        STN SUR SVC SYP SZL THB TJR TJS TMM TMT TND TOP TPE TRL TRY TTD TWD TZS UAH UAK UGS UGX USD UYP UYU
        UZS VEB VED VEF VES VND VNN VUV WST XAF XCD XCG XOF XPF YDD YER YUD YUM YUN YUR ZAL ZAR ZMK ZMW ZRN
        ZRZ ZWD ZWG ZWL ZWR
        """
}
