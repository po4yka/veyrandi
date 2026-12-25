import Testing
import VeyrandiPresentation

struct NativeNameMaskTests {
    @Test("A hidden name keeps its words and shows each digit as a dot")
    func digitsBecomeDots() {
        #expect(NativeNameMask.masked("iPhone 15") == "iPhone ••")
        #expect(NativeNameMask.masked("Аренда 2024") == "Аренда ••••")
        #expect(NativeNameMask.masked("Groceries") == "Groceries")
        #expect(NativeNameMask.name("Account 2", hidden: false) == "Account 2")
        #expect(NativeNameMask.name("Account 2", hidden: true) == "Account •")
    }

    @Test("A note hides as a whole, because it is not a name")
    func aNoteHides() {
        #expect(NativeNameMask.note("Call the dentist", hidden: true) == nil)
        #expect(NativeNameMask.note("Call the dentist", hidden: false) == "Call the dentist")
        #expect(NativeNameMask.note("", hidden: false) == nil)
        #expect(NativeNameMask.note(nil, hidden: false) == nil)
    }

    @Test("Digits of other scripts become dots")
    func otherScripts() {
        #expect(NativeNameMask.masked("إيجار ١٢٣") == "إيجار •••")
        #expect(NativeNameMask.masked("किराया ४५") == "किराया ••")
        #expect(NativeNameMask.masked("Rent ５０") == "Rent ••")
    }

    @Test("Separators inside a number and an adjacent sign become dots")
    func separatorsAndSigns() {
        #expect(NativeNameMask.masked("Rent 1,200.50") == "Rent ••••••••")
        #expect(NativeNameMask.masked("Аренда 1 200 ₽") == "Аренда ••••• ₽")
        #expect(NativeNameMask.masked("Аренда 1\u{202F}200\u{00A0}₽") == "Аренда •••••\u{00A0}₽")
        #expect(NativeNameMask.masked("Loan -$500") == "Loan •••••")
        #expect(NativeNameMask.masked("Save 15%") == "Save •••")
        #expect(NativeNameMask.masked("Loan 1'000") == "Loan •••••")
        #expect(NativeNameMask.masked("Wi-Fi, home") == "Wi-Fi, home")
        #expect(NativeNameMask.masked("A, 5") == "A, •")
        #expect(NativeNameMask.masked("Share .5") == "Share ••")
    }

    @Test("A masked name has no digit for any reader")
    func noDigitRemains() {
        let names: [String] = ["€12.5k bonus", "1st goal", "Car ٢٠٢٤", "Plan Ⅻ", "x²", "½ share"]
        for name in names {
            #expect(!NativeNameMask.masked(name).contains { $0.isNumber }, "\(name)")
        }
    }
}
