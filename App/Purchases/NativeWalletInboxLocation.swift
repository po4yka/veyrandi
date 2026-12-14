import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

enum NativeWalletInboxLocation {
    static func inbox(namespace: UUID?) -> NativeWalletInbox? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let name = namespace.map { "WalletInbox-\($0.uuidString)" } ?? "WalletInbox"
        return NativeWalletInbox(directory: base.appending(path: "Purchases").appending(path: name), now: Date.init)
    }

    static func setActiveSpace(_ spaceID: UUID, namespace: UUID?) {
        UserDefaults.standard.set(spaceID.uuidString, forKey: key(namespace: namespace))
    }

    static func activeSpace(namespace: UUID?) -> UUID? {
        UserDefaults.standard.string(forKey: key(namespace: namespace)).flatMap(UUID.init(uuidString:))
    }

    private static func key(namespace: UUID?) -> String {
        namespace.map { "native.space.\($0.uuidString).wallet-active-space" } ?? "native.wallet-active-space"
    }
}

enum NativePurchaseComposition {
    @MainActor
    static func session(
        _ store: SwiftDataPurchaseDecisionStore, in selected: NativeStoreConfiguration, locale: Locale,
        isExample: Bool
    ) async -> NativePurchaseSession {
        let namespace = selected.isolatedNamespace
        let spaceID = selected.activeSpaceID.rawValue
        NativeWalletInboxLocation.setActiveSpace(spaceID, namespace: namespace)
        let inbox = NativeWalletInboxLocation.inbox(namespace: namespace)
        #if DEBUG
            if namespace != nil, ProcessInfo.processInfo.arguments.contains("-native-test-wallet-payment") {
                do {
                    try inbox?.append(
                        .init(
                            amount: "12.50", currency: "EUR", merchant: "Synthetic Cafe", card: "",
                            capturedAt: Date(), timeZoneIdentifier: TimeZone.current.identifier, spaceID: spaceID))
                } catch {
                    preconditionFailure("fixture: \(error)")
                }
            }
        #endif
        let session = NativePurchaseSession(
            store: store, inbox: inbox, spaceID: spaceID,
            reminders: isExample ? nil : UserNotificationsPurchaseReminderCenter(locale: locale))
        await session.load()
        #if DEBUG
            if namespace != nil { await applyTestSettings(to: session) }
        #endif
        await session.receiveWalletPayments()
        return session
    }

    #if DEBUG
        @MainActor
        private static func applyTestSettings(to session: NativePurchaseSession) async {
            let arguments = ProcessInfo.processInfo.arguments
            if let index = arguments.firstIndex(of: "-native-test-pay-rate"),
                arguments.indices.contains(index + 2)
            {
                do {
                    let rate = try Money(arguments[index + 1], currency: Currency(code: arguments[index + 2]))
                    await session.update { $0.settings.payPerHour = rate }
                } catch {
                    assertionFailure("-native-test-pay-rate needs an amount and a currency code")
                }
            }
            if let index = arguments.firstIndex(of: "-native-test-independence"),
                arguments.indices.contains(index + 6)
            {
                do {
                    let values = Array(arguments[(index + 1)...(index + 6)])
                    let currency = try Currency(code: values[5])
                    let inputs = try NativeIndependenceInputs(
                        spending: Money(values[0], currency: currency), saving: Money(values[1], currency: currency),
                        savings: Money(values[2], currency: currency), withdrawalPercent: ExactDecimal(values[3]),
                        realReturnPercent: ExactDecimal(values[4]))
                    await session.update { $0.settings.independence = inputs }
                } catch {
                    assertionFailure(
                        "-native-test-independence needs spending, saving, savings, rate, return, currency")
                }
            }
        }
    #endif
}
