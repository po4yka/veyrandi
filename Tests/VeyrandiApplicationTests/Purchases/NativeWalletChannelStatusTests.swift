import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Apple Pay capture status")
struct NativeWalletChannelStatusTests {
    private func capture(_ seconds: TimeInterval, state: NativeWalletCaptureState = .pending) throws
        -> NativeWalletCapture
    {
        try NativeWalletCapture(
            amount: Money("4.20", currency: .eur), merchant: "Synthetic Cafe", card: "",
            capturedAt: Date(timeIntervalSince1970: seconds), timeZoneIdentifier: "UTC", state: state)
    }

    @Test("No payment yet gives no last payment and nothing to review")
    func empty() {
        let status = NativeWalletChannelStatus(captures: [])
        #expect(status.lastPayment == nil)
        #expect(status.waiting == 0)
    }

    @Test("The status names the latest payment and counts only the drafts that wait")
    func latestAndWaiting() throws {
        let status = NativeWalletChannelStatus(captures: [
            try capture(100), try capture(300, state: .rejected), try capture(200, state: .confirmed(.init())),
        ])
        #expect(status.lastPayment == Date(timeIntervalSince1970: 300))
        #expect(status.waiting == 1)
    }
}
