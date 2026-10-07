import Foundation
import Testing

import VeyrandiCore

@Suite("Numeric contract vectors")
struct NumericContractTests {
    private func rational(_ numerator: String, _ denominator: String = "1") throws -> ExactRational {
        try ExactRational(numerator: ExactDecimal(numerator), denominator: ExactDecimal(denominator))
    }

    private func fraction(_ value: ExactRational) -> String {
        value.canonicalNumerator + "/" + value.canonicalDenominator
    }

    @Test(
        "Carry and borrow cross the 10^9 and 10^18 limb boundaries",
        arguments: [
            ("999999999", "1", "1000000000", "999999998"),
            ("1000000000", "1", "1000000001", "999999999"),
            ("999999999999999999", "1", "1000000000000000000", "999999999999999998"),
            ("1000000000000000000", "1", "1000000000000000001", "999999999999999999"),
            ("999999999999999999", "999999999999999999", "1999999999999999998", "0"),
            ("1000000000000000000", "999999999999999999", "1999999999999999999", "1"),
            ("1", "1000000000", "1000000001", "-999999999"),
            ("1", "1000000000000000000", "1000000000000000001", "-999999999999999999"),
        ])
    func limbBoundaryCarry(first: String, second: String, sum: String, difference: String) throws {
        let left = try rational(first)
        let right = try rational(second)
        #expect(try left.adding(right) == rational(sum))
        #expect(try left.subtracting(right) == rational(difference))
    }

    @Test(
        "Division crosses limb boundaries exactly",
        arguments: [
            ("1000000000000000000", "1000000000", "1000000000/1"),
            ("1000000000000000000", "999999999999999999", "1000000000000000000/999999999999999999"),
            ("999999999999999999", "1000000000", "999999999999999999/1000000000"),
            ("999999999999999999", "999999999", "1000000001/1"),
        ])
    func limbBoundaryDivision(numerator: String, denominator: String, expected: String) throws {
        let quotient = try rational(numerator).divided(by: rational(denominator))
        #expect(fraction(quotient) == expected)
    }

    /// 10^4095, the smallest value with the maximum accepted 4,096 digits.
    private static func limit() throws -> ExactRational {
        var huge = try ExactRational(ExactDecimal("1" + String(repeating: "0", count: 127)))
        for _ in 0..<5 { huge = try huge.multiplied(by: huge) }
        return try huge.multiplied(by: ExactRational(ExactDecimal("1" + String(repeating: "0", count: 31))))
    }

    @Test("Add, subtract, divide and quantize at the 4,096-digit limit")
    func digitLimit() throws {
        let limit = try Self.limit()
        let ten = try rational("10")
        #expect(limit.canonicalNumerator.count == 4096)
        // 10^4095 + 10^4095 = 2 * 10^4095 still has 4,096 digits; adding 9 * 10^4095 gives 4,097.
        #expect(try limit.adding(limit).canonicalNumerator == "2" + String(repeating: "0", count: 4095))
        #expect(throws: DomainValidationError.outOfRange("rational representation")) {
            try limit.adding(limit.multiplied(by: rational("9")))
        }
        #expect(try limit.subtracting(limit) == .zero)
        #expect(try limit.subtracting(.one).canonicalNumerator == String(repeating: "9", count: 4095))
        #expect(try limit.subtracting(.one).adding(.one) == limit)
        #expect(try limit.divided(by: limit) == .one)
        #expect(try limit.divided(by: ten).canonicalNumerator.count == 4095)
        let reciprocal = try ExactRational.one.divided(by: limit)
        #expect(reciprocal.canonicalDenominator.count == 4096)
        #expect(throws: DomainValidationError.outOfRange("rational representation")) {
            try reciprocal.divided(by: ten)
        }
        // 10^-4095 at scale 127 is zero when rounding to nearest, and 10^-127 when rounding away from zero.
        let nearest = try reciprocal.quantized(using: DecimalQuantization(scale: 127))
        #expect(nearest.value == .zero && nearest.wasRounded)
        let away = try reciprocal.quantized(using: DecimalQuantization(scale: 127, rounding: .awayFromZero))
        #expect(away.value.canonicalString == "0." + String(repeating: "0", count: 126) + "1")
        // 10^4095 needs more than 38 significant digits of range, so the decimal boundary fails explicitly.
        #expect(throws: DomainValidationError.outOfRange("decimal")) {
            try limit.quantized(using: DecimalQuantization(scale: 0))
        }
    }

    @Test(
        "Directed and nearest rounding of signed non-unit eighths",
        arguments: [
            ("3", DecimalRounding.halfEven, "0.38"), ("-3", .halfEven, "-0.38"),
            ("3", .floor, "0.37"), ("-3", .floor, "-0.38"),
            ("3", .ceiling, "0.38"), ("-3", .ceiling, "-0.37"),
            ("3", .towardZero, "0.37"), ("-3", .towardZero, "-0.37"),
            ("3", .awayFromZero, "0.38"), ("-3", .awayFromZero, "-0.38"),
            ("5", .halfEven, "0.62"), ("-5", .halfEven, "-0.62"),
        ])
    func signedEighths(numerator: String, mode: DecimalRounding, expected: String) throws {
        // 3/8 = 0.375 and 5/8 = 0.625 are exact ties at scale 2.
        let result = try rational(numerator, "8").quantized(using: DecimalQuantization(scale: 2, rounding: mode))
        #expect(result.value == (try ExactDecimal(expected)))
        #expect(result.wasRounded)
    }

    @Test(
        "An exact value is never rounded in any mode",
        arguments: [DecimalRounding.halfEven, .floor, .ceiling, .towardZero, .awayFromZero])
    func exactValues(mode: DecimalRounding) throws {
        for (numerator, expected) in [("4", "0.5"), ("-4", "-0.5")] {
            let result = try rational(numerator, "8").quantized(using: DecimalQuantization(scale: 2, rounding: mode))
            #expect(result.value == (try ExactDecimal(expected)))
            #expect(!result.wasRounded)
        }
    }

    @Test(
        "Whole-number ties follow half-even",
        arguments: [("1", "0"), ("3", "2"), ("5", "2"), ("7", "4"), ("-1", "0"), ("-3", "-2"), ("-5", "-2")])
    func wholeNumberTies(halves: String, expected: String) throws {
        let result = try rational(halves, "2").quantized(using: DecimalQuantization(scale: 0))
        #expect(result.value == (try ExactDecimal(expected)))
    }

    // Vectors from Python 3 `fractions.Fraction`, rounded at scale 5 with integer arithmetic only.
    // Generator: `random.Random(29)`, 24 pairs a = n1/d1 and b = n2/d2 with parts of up to 18 digits.
    // Columns: a + b, a - b, a * b, a / b, then a / b at scale 5 for halfEven, floor, ceiling, towardZero and
    // awayFromZero.
    struct Vector: Sendable {
        let firstNumerator: String
        let firstDenominator: String
        let secondNumerator: String
        let secondDenominator: String
        let sum: String
        let difference: String
        let product: String
        let quotient: String
        let rounded: [String]

        init(
            _ firstNumerator: String, _ firstDenominator: String, _ secondNumerator: String,
            _ secondDenominator: String, _ sum: String, _ difference: String, _ product: String, _ quotient: String,
            _ rounded: [String]
        ) {
            self.firstNumerator = firstNumerator
            self.firstDenominator = firstDenominator
            self.secondNumerator = secondNumerator
            self.secondDenominator = secondDenominator
            self.sum = sum
            self.difference = difference
            self.product = product
            self.quotient = quotient
            self.rounded = rounded
        }
    }
    private static let vectors: [Vector] = [
        Vector(
            "-2114180813", "199358472792189784", "-151605731921549", "3649683188952",
            "-1888992949383639669302048702087/45474704170299983654269754148",
            "472248237104782099462669301210/11368676042574995913567438537",
            "320521929569360517039337/727595266724799738468316066368",
            "964511271451371497247/3777985897802768067152725906927",
            ["0.00000", "0.00000", "0.00001", "0.00000", "0.00001"]
        ),
        Vector(
            "96393456039317371", "51", "57238775", "7502898", "241076756176828381139561/127549266",
            "80358918725608811673737/42516422", "5517443341706878152260525/382647798",
            "21916068743347946189126/88459925",
            [
                "247751382825024.39595", "247751382825024.39595", "247751382825024.39596", "247751382825024.39595",
                "247751382825024.39596",
            ]
        ),
        Vector(
            "-2888669683689207", "79180658939060", "-40804038495723791", "39162793317569",
            "-3344019029251228180283509954243/3100935780779329073198345140",
            "3117762281681132514574212398677/3100935780779329073198345140",
            "117869388974684669163050559823737/3100935780779329073198345140",
            "113128373785047832854648777783/3230890655466180347428861176460",
            ["0.03501", "0.03501", "0.03502", "0.03501", "0.03502"]
        ),
        Vector(
            "5655844443", "2588304126323350", "-835657011335", "1747601883522",
            "-540731151616254367147051001/1130831291572612770202209675",
            "540736093698455114265535124/1130831291572612770202209675",
            "-315089737587536517427/301555011086030072053922580",
            "-4942082200747118484123/1081467245314709481412586125",
            ["0.00000", "-0.00001", "0.00000", "0.00000", "-0.00001"]
        ),
        Vector(
            "-130358862546290533", "3008574820", "98116029023", "39584422579287",
            "-5160180301692363986372942989111/119092697036282321753340",
            "-5160180302282742815086916990831/119092697036282321753340",
            "-12790293940997109616818139259/119092697036282321753340",
            "-5160180301987553400729929989971/295189414356987000860",
            [
                "-17480912427.79829", "-17480912427.79830", "-17480912427.79829", "-17480912427.79829",
                "-17480912427.79830",
            ]
        ),
        Vector(
            "2", "4670101", "40841491488848", "77201652314547", "4435675456903840994/8384639852926006029",
            "-4435668275354788478/8384639852926006029", "81682982977696/360539513675818259247",
            "1795387263129/2217835933064657368", ["0.00000", "0.00000", "0.00001", "0.00000", "0.00001"]
        ),
        Vector(
            "517616493", "1", "301241237487083", "2108826668389802", "1091563464738044505691469/2108826668389802",
            "1091563464135562030717303/2108826668389802", "155927432895044035259919/2108826668389802",
            "1091563464436803268204386/301241237487083",
            ["3623552583.77801", "3623552583.77800", "3623552583.77801", "3623552583.77800", "3623552583.77801"]
        ),
        Vector(
            "-462966149268046", "11427", "2285553057550281", "4", "26115162924029988803/45708",
            "-26118866653224133171/45708", "-176355616333643720550331936821/7618",
            "-1851864597072184/26117014788627060987", ["-0.00007", "-0.00008", "-0.00007", "-0.00007", "-0.00008"]
        ),
        Vector(
            "-160409", "945917", "7860328", "3929317941729", "-630290526496926385/3716808639486470493",
            "-630305396932687937/3716808639486470493", "-180123907736/530972662783781499",
            "-630297961714807161/7435217880776",
            ["-84771.95582", "-84771.95583", "-84771.95582", "-84771.95582", "-84771.95583"]
        ),
        Vector(
            "-16628549", "44750709", "22546936788", "2347", "1008991368013978189/105029914023",
            "-1008991446068387195/105029914023", "-124974281059720204/35009971341", "-39027204503/1008991407041182692",
            ["0.00000", "-0.00001", "0.00000", "0.00000", "-0.00001"]
        ),
        Vector(
            "-1116895699", "14498007953185", "2931187356157", "2375", "8499275520367369310044984/6886553777762875",
            "-8499275520368430360959034/6886553777762875", "-3273830551054934468743/34432768888814375",
            "-530525457025/8499275520367899835502009", ["0.00000", "-0.00001", "0.00000", "0.00000", "-0.00001"]
        ),
        Vector(
            "-1167626959359", "1", "12402455479181447", "518063021997", "-604904338728236362838476/518063021997",
            "-604904363533147321201370/518063021997", "-4827147126580667428951937491/172687673999",
            "-604904351130691842019923/12402455479181447",
            ["-48772950.81979", "-48772950.81979", "-48772950.81978", "-48772950.81978", "-48772950.81979"]
        ),
        Vector(
            "35307", "108490738", "-37325776636178833", "455226", "-1012375263420545754871093/12346951174197",
            "1012375263420553791203284/12346951174197", "-439287065231188685577/16462601565596",
            "-8036332191/2024750526841099546074377", ["0.00000", "-0.00001", "0.00000", "0.00000", "-0.00001"]
        ),
        Vector(
            "-382174835718213", "82", "4846", "351335589665851", "-134271621262508098920264446891/28809518352599782",
            "-134271621262508098920265241635/28809518352599782", "-926009626945230099/14404759176299891",
            "-134271621262508098920264844263/397372",
            [
                "-337899049914206584561229.38773", "-337899049914206584561229.38774", "-337899049914206584561229.38773",
                "-337899049914206584561229.38773", "-337899049914206584561229.38774",
            ]
        ),
        Vector(
            "-37197952", "21491777", "-10299", "1337", "-271077473147/28734505849", "171610149499/28734505849",
            "383101707648/28734505849", "49733661824/221343811323",
            ["0.22469", "0.22468", "0.22469", "0.22468", "0.22469"]
        ),
        Vector(
            "48464", "51217775449", "-10287005579953", "3839350", "-526877541836456699715497/196642966170118150",
            "526877541836828840232297/196642966170118150", "-249274719213421096/98321483085059075",
            "-186070258400/526877541836642769973897", ["0.00000", "-0.00001", "0.00000", "0.00000", "-0.00001"]
        ),
        Vector(
            "-137124956288083876", "67582229", "197018", "58988475308263",
            "-8088792098146278904247784274266/3986572646643875658227",
            "-8088792098146278930877615460510/3986572646643875658227",
            "-27016084637965709081768/3986572646643875658227", "-4044396049073139458781349933694/6657457796561",
            [
                "-607498563665296837.36430", "-607498563665296837.36431", "-607498563665296837.36430",
                "-607498563665296837.36430", "-607498563665296837.36431",
            ]
        ),
        Vector(
            "-21957273", "112", "-9315588", "3643", "-81033691395/408016", "-78946999683/408016",
            "51136227217881/102004", "26663448513/347781952",
            ["76.66714", "76.66714", "76.66715", "76.66714", "76.66715"]
        ),
        Vector(
            "-850813275222", "958707845", "4315456835148", "680062319", "3558656273631800776242/651981080314192555",
            "-4715868371598717895878/651981080314192555", "-3671647963991436407102856/651981080314192555",
            "-96434341497243093303/689543720435876556010", ["-0.13985", "-0.13986", "-0.13985", "-0.13985", "-0.13986"]
        ),
        Vector(
            "152020828491263376", "993376393139", "356448929824435", "73446763306548663",
            "11165438161951202717054747902217753/72960280821193164229522823157",
            "11165437453775298222547218285114823/72960280821193164229522823157",
            "18062553875578269323106341797520/24320093607064388076507607719",
            "11165437807863250469800983093666288/354087952247253764808551465",
            ["31532950.32209", "31532950.32209", "31532950.32210", "31532950.32209", "31532950.32210"]
        ),
        Vector(
            "859778", "1829287", "-64742811291354959", "599776623268642",
            "-117917508293128172402757/1097163579849224318254", "118948857784329505365709/1097163579849224318254",
            "-27832222403229291969551/548581789924612159127", "-515674745600666481476/118433183038728838884233",
            ["-0.00435", "-0.00436", "-0.00435", "-0.00435", "-0.00436"]
        ),
        Vector(
            "76542231442214309", "401578214583113", "-66951799353857935", "293089887765637186",
            "22406867638682368458047113899642819/117698513841289555450549800440018",
            "22460640406777666634294422403746129/117698513841289555450549800440018",
            "-5124640121615688489525918210191915/117698513841289555450549800440018",
            "-22433754022730017546170768151694474/26886384047649088123654252051655",
            ["-834.39089", "-834.39090", "-834.39089", "-834.39089", "-834.39090"]
        ),
        Vector(
            "-12152267", "1358714", "10122737499765", "4385765489", "1957229738004855521/851285852945878",
            "-1972457450353916539/851285852945878", "-123014208868056717255/5959000970621146",
            "-7613856174530509/1964843594179386030", ["-0.00388", "-0.00388", "-0.00387", "-0.00387", "-0.00388"]
        ),
        Vector(
            "221642120422", "1", "4801", "12166852", "2696686876140656345/12166852", "2696686876140646743/12166852",
            "532051910073011/6083426", "2696686876140651544/4801",
            [
                "561692746540439.81337", "561692746540439.81337", "561692746540439.81338", "561692746540439.81337",
                "561692746540439.81338",
            ]
        ),
    ]

    @Test("Seeded vectors match an independent Fraction implementation", arguments: vectors)
    func differential(vector: Vector) throws {
        let first = try rational(vector.firstNumerator, vector.firstDenominator)
        let second = try rational(vector.secondNumerator, vector.secondDenominator)
        #expect(fraction(try first.adding(second)) == vector.sum)
        #expect(fraction(try first.subtracting(second)) == vector.difference)
        #expect(fraction(try first.multiplied(by: second)) == vector.product)
        let ratio = try first.divided(by: second)
        #expect(fraction(ratio) == vector.quotient)
        let modes: [DecimalRounding] = [.halfEven, .floor, .ceiling, .towardZero, .awayFromZero]
        for (mode, expected) in zip(modes, vector.rounded) {
            let result = try ratio.quantized(using: DecimalQuantization(scale: 5, rounding: mode))
            #expect(result.value == (try ExactDecimal(expected)))
        }
    }
}
