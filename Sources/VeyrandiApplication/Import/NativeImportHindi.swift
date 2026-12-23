import VeyrandiCore

extension NativeTableHeaders {
    static let hindiWords: [NativeImportTarget: [String]] = [
        .accountType: ["खाते का प्रकार", "खाता प्रकार"],
        .date: ["तारीख", "तारीख़", "दिनांक", "लेन-देन की तारीख", "txn date", "tran date", "value date"],
        .amount: [
            "रकम", "राशि", "निकासी", "निकाली गई राशि", "डेबिट", "withdrawal", "withdrawal amt.", "withdrawal amount",
            "debit", "debit amount", "transaction amount",
        ],
        .currency: ["करेंसी", "मुद्रा"],
        .account: ["खाता"],
        .group: ["समूह", "कैटेगरी समूह"],
        .category: ["कैटेगरी", "श्रेणी"],
        .payee: ["प्राप्तकर्ता", "भुगतान पाने वाला", "व्यापारी", "नाम"],
        .repeat: ["दोहराव", "दोहराएँ", "आवृत्ति"],
        .note: ["विवरण", "नोट", "टिप्पणी", "narration", "particulars", "remarks", "transaction remarks"],
    ]

    static let hindiSpending = [
        "निकासी", "निकाली गई राशि", "डेबिट", "withdrawal", "withdrawal amt.", "withdrawal amount", "debit",
        "debit amount",
    ]
}

extension NativeImportRepeat {
    static let hindiWords: [Self: [String]] = [
        .daily: ["रोज़", "रोज़ाना", "हर दिन", "दैनिक"],
        .weekly: ["हर हफ़्ते", "हर सप्ताह", "साप्ताहिक"],
        .monthly: ["हर महीने", "मासिक"],
        .quarterly: ["हर तिमाही", "तिमाही"],
        .yearly: ["हर साल", "सालाना", "वार्षिक"],
    ]
}

extension NativeImportAccountTypes {
    static let hindiWords: [AccountType: [String]] = [
        .bank: ["बैंक खाता", "बैंक", "चालू खाता"],
        .cash: ["नकद", "नकदी", "वॉलेट"],
        .savings: ["बचत खाता", "बचत"],
        .deposit: ["फ़िक्स्ड डिपॉज़िट", "सावधि जमा"],
        .credit: ["क्रेडिट कार्ड", "लोन"],
        .investment: ["निवेश", "डीमैट"],
    ]
}
