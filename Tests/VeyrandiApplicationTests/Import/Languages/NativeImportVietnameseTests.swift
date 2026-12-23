import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportVietnameseTests {
    @Test(arguments: [
        ["Ngày giao dịch", "Số tiền", "Loại tiền", "Tài khoản", "Danh mục", "Người thụ hưởng", "Nội dung giao dịch"],
        ["NGAY GIAO DICH", "SO TIEN", "LOAI TIEN", "TAI KHOAN", "DANH MUC", "NGUOI THU HUONG", "NOI DUNG GIAO DICH"],
    ])
    func vietnameseHeadingsMapToColumns(headers: [String]) {
        let columns = NativeImportSettings.guessColumns(headers)
        let targets: [NativeImportTarget] = [.date, .amount, .currency, .account, .category, .payee, .note]
        #expect(targets.map { columns[$0] } == headers.map(Optional.some))
    }

    @Test func dongSignsAndDatesWithTimeAreRead() throws {
        for text in ["-45.000 ₫", "-45.000đ", "-45.000 VND"] {
            #expect(
                try NativeImportValues.amount(text, decimalSeparator: ",") == (try ExactDecimal("-45000")), "\(text)")
        }
        for text in ["45.000 ₫", "45.000đ", "45.000 Đ", "45.000 VND", "45.000 VNĐ"] {
            #expect(!NativeImportValues.marksFit(text, currency: try Currency(code: "USD")), "\(text)")
            #expect(NativeImportValues.marksFit(text, currency: try Currency(code: "VND")), "\(text)")
        }
        #expect(NativeImportValues.dateFormats(for: ["24/09/2026 10:15:00"]).first == "dd/MM/yyyy HH:mm:ss")
        #expect(NativeImportValues.dateFormats(for: ["24-09-2026"]).contains("dd/MM/yyyy"))
    }
}
