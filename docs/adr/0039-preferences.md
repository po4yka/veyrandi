# 0039. Decisions in Preferences

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Currency preferences

- No account or interface locale selects the reporting currency. (`Sources/VeyrandiApplication/Preferences/NativeCurrencyPreferences.swift`)
- A manual rate of the same currencies and day wins over a feed rate. (`Sources/VeyrandiApplication/Preferences/NativeCurrencyPreferences.swift`)

### VeyrandiApplication: Notifications

- The store passes the device time zone. UTC is for synthetic values only. (`Sources/VeyrandiApplication/Preferences/NativeNotificationPreferences.swift`)
- Durable person choices stay separate from the OS authorization and the pending transport state. (`Sources/VeyrandiApplication/Preferences/NativeNotificationService.swift`)
- A saved time zone that matched the previous device zone follows the device, so the reminder keeps its local time after travel. Any other saved zone is an explicit choice and stays. (`Sources/VeyrandiApplication/Preferences/NativeNotificationService.swift`)

### VeyrandiApplication: Preferences

- Appearance choices do not change ledger values or access authority. (`Sources/VeyrandiApplication/Preferences/NativeAppearancePreferences.swift`)
- The region does not select a currency, source permission or timezone. (`Sources/VeyrandiApplication/Preferences/NativeInterfacePreferences.swift`)
- An interface choice changes formatting only. Billing calendars and display timezone keep their ownership. (`Sources/VeyrandiApplication/Preferences/NativeInterfacePreferences.swift`)
- Only a language that the person selected in the app sets the layout direction. With no selection the window has no direction override, so a right-to-left layout that the system forces stays. (`Sources/VeyrandiUI/Preferences/NativeInterface.swift`)

### VeyrandiApplication: Rate feed

- A feed request goes only to the central bank, with no key, and sends no financial data. Each feed needs a rights check before release (owner decision 2026-11-09). (`Sources/VeyrandiApplication/Preferences/NativeRateFeed.swift`)
- A feed rate never has the provenance "Manual". (`Sources/VeyrandiApplication/Preferences/NativeRateFeed.swift`)
- The ECB requires attribution with its rates. (`Sources/VeyrandiApplication/Preferences/NativeRateFeed.swift`)

### VeyrandiPersistence: Notifications

- A reminder that was never saved takes the device time zone. 20:00 then means 20:00 where the person is. (`Sources/VeyrandiPersistence/Preferences/SwiftDataNotificationStore.swift`)

### VeyrandiPersistence: Statistics storage

- Statistics facts are personal to the device. SwiftDataStatisticsStore keeps them local and never syncs them. (`Sources/VeyrandiPersistence/Preferences/NativeStatisticsStore.swift`)

### VeyrandiUI: Appearance

- NativeWindowAppearance applies the accepted mode to its own scene window. This keeps the stateful SwiftUI hierarchy intact. (`Sources/VeyrandiUI/Preferences/NativeAppearance.swift`)

### VeyrandiUI: Currency rates

- A new rate starts on the day of the book. The example book has its own today, and a rate dated after it would not apply there. (`Sources/VeyrandiUI/CurrencyRates/NativeCurrencyRateEditor.swift`)

### VeyrandiUI: Diagnostics

- The store reads a file. It does not tell this row about a change that the page made, so the row keeps its own state. (`Sources/VeyrandiUI/Preferences/NativeDiagnostics.swift`)
- Nothing leaves the device unless the person shares a report. (`Sources/VeyrandiUI/Preferences/NativeDiagnostics.swift`)

### VeyrandiUI: Hidden mode

- In hidden mode the stored income is not shown. A value that the person types now is shown. (`Sources/VeyrandiUI/Preferences/NativeStatisticsPages.swift`)

### VeyrandiUI: Notifications

- A field that the person did not change follows the accepted settings. A zone that the app moved to the device zone is then not written back by the next save. (`Sources/VeyrandiUI/Preferences/NativeNotificationEditor.swift`)

### VeyrandiUI: Personal facts

- Personal facts open only from Settings > Privacy (owner decision 2026-11-08). The comparisons read only the statistics sources that the person turned on (owner decision 2026-11-11). Private inputs stay in this hub. (`Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift`)
- The income inputs stay on this device. (`Sources/VeyrandiUI/Preferences/NativeStatisticsPages.swift`)

### VeyrandiUI: Rate feed

- A failed feed read also counts for the once-a-day limit. (`Sources/VeyrandiApplication/Preferences/NativeCurrencySession.swift`)
- When the bank answered but the rates were not saved, the session reports a save failure. It does not report an unreachable bank. (`Sources/VeyrandiApplication/Preferences/NativeCurrencySession.swift`)
- Each bank is off until the person accepts its disclosure (owner decision 2026-11-09). A request then goes only to that bank. (`Sources/VeyrandiUI/CurrencyRates/NativeRateFeedPage.swift`)

### VeyrandiUI: Statistics sources

- Each statistical office is off until the person accepts its disclosure. A request then goes only to that office. (`Sources/VeyrandiUI/Preferences/NativeStatisticsPages.swift`)
- Eurostat reuse terms require that a computed figure says so and carries the disclaimer. (`Sources/VeyrandiUI/Preferences/NativeStatisticsPages.swift`)
- A source is read only while it is on. A read happens at most once a day or when the person asks. (`Sources/VeyrandiUI/Preferences/NativeStatisticsSession.swift`)
- The reading set blocks a second read of the same source. The second read waits for none and sends nothing. (`Sources/VeyrandiUI/Preferences/NativeStatisticsSession.swift`)
- A failed read keeps the last table. It also counts for the once-a-day limit. (`Sources/VeyrandiUI/Preferences/NativeStatisticsSession.swift`)
- The person can turn the source off or choose another area during a read. Then the session keeps nothing from that read. (`Sources/VeyrandiUI/Preferences/NativeStatisticsSession.swift`)
- If the source is still on for another area, its own read could not start during this one. So it starts now. Without it, the new area would have no table and no failure. (`Sources/VeyrandiUI/Preferences/NativeStatisticsSession.swift`)
