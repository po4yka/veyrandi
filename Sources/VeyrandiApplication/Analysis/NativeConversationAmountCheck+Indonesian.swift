extension NativeConversationAmountCheck {
    static let indonesianWords = NativeAmountWords(
        exact: [
            "rupiah", "rp", "dolar", "perak", "jt", "rb", "ribu", "seribu", "ribuan", "juta", "sejuta", "jutaan",
            "miliar", "miliaran", "milyar", "triliun",
        ],
        numbers: [
            "nol", "dua", "tiga", "empat", "lima", "enam", "tujuh", "delapan", "sembilan", "sepuluh", "sebelas",
            "seratus", "ratusan", "puluhan",
        ],
        counted: [
            "hari": .day, "minggu": .week, "bulan": .month, "tahun": .year, "transaksi": .record,
            "kategori": .category, "rekening": .account,
        ])
}
