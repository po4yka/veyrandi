## Behavior checks

| Task | Scenario | Regression check |
| --- | --- | --- |
| 1.1 | Only a person with export permission can receive a CSV. Unreadable access data blocks delivery. | NativeRecordCSVTests.exportRowsCheckCurrentRole |
| 1.2 | The same Wallet payment in different books stays in both inboxes. | NativeWalletInboxFileTests.identicalWalletPaymentsAreDeduplicatedWithinEachBook |
| 1.3 | Two books with matching names and UUID prefixes keep distinct monthly files. | NativeSpreadsheetDeliveryTests.sameName and stableCopy |
| 1.4 | The balance changes on the day of settlement. | NativeTripBalanceTests.settlementsFirstAffectBalancesOnTheirFinancialDay |
| 1.5 | An entry request that survives a restart reuses its draft. A deleted draft stays deleted. | NativeEntryDraftTests.shortcutReplayReturnsOnlyTheFirstDraft and NativeAutomationActionTests |
| 1.6 | A bank notice without a payment leaves the queue unchanged. | NativeMessageCaptureTests.aBankNoticeWithoutAPaymentLeavesTheQueueUnchanged |
| 1.7 | A partial failure at the notification limit keeps valid requests. A retry schedules the missing change. | NativePendingReminderTests.aPartialReplacementPreservesUnchangedRequestsAndRetriesOnlyMissingChanges |
| 1.8 | Siri can report a known payment but needs a complete 14-day period to report its absence. | SystemSurfaceUpcomingNextTests.theNextOccurrenceOfATitleIsTheEarliestOne |
| 1.9 | Setup remains interactive while the notification center delays its response after a time zone change. | NativeSetupTests.testTimeZoneChangeKeepsSetupAvailableWhileNotificationAuthorizationIsPending |

## Local results

- The targeted SwiftPM run passed 123 tests across four test bundles.
- On an iPhone 17 simulator with iOS 27.0, the Shortcuts catalogue in both languages, viewer access, recovery after app termination, and setup during a delayed notification read passed. The setup test checked that the request was still pending after the account screen opened.
- The separate test for opening a Shortcut draft and then locking the app timed out twice while waiting for the form. Manual inspection confirmed the expense review and EUR 7.25. The test did not reach the lock and unlock steps.
- Source checks passed, including 537 Python tooling tests. In the full SwiftPM run, 6,088 tests ran and 101 issues reported a protected temporary file write failure. A separate Foundation program reproduced the same host error with synthetic data. An atomic write succeeded, and an atomic write with complete file protection returned Cocoa error 513 with POSIX error 1. The package coverage gate did not run.
- The filtered iOS unit lane passed 175 of 175 tests on iPhone 17 with iOS 27.0. It covered the audit fixes and the iOS test suites that exercise protected files. The macOS CLI suite runs only on the host.
