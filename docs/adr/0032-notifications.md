# 0032. Decisions in Notifications

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiIntegrations: Notifications

- The disclosure is already projected for privacy. The codec never adds a name or an amount that the projection removed. (`Sources/VeyrandiIntegrations/Notifications/NativeBudgetWarningNotificationCodec.swift`)
- The codec decodes SDK values inside their callback. Only immutable application values cross the read boundary. (`Sources/VeyrandiIntegrations/Notifications/NativeDailyLoggingNotificationCodec.swift`)
- The record keeps the fire time of each added due reminder. A reminder whose time has come is not added again, so a late reminder never repeats one that the person already got. A time that came while notifications were off does not count. (`Sources/VeyrandiIntegrations/Notifications/NativeFiredDueReminders.swift`)
- A time after the last allowed publication is not evidence that the person got the reminder. forgetUndelivered removes it so the reminder can be added again. (`Sources/VeyrandiIntegrations/Notifications/NativeFiredDueReminders.swift`)
- The system keeps at most 64 pending requests per app and drops the others without an error. Each center schedules no more than its share. The three centers that schedule ahead lend unused shares; daily logging and budget warnings never lend. NativeNotificationGate runs bodies one at a time, so two centers cannot borrow the same free requests. (`Sources/VeyrandiIntegrations/Notifications/NativeNotificationBudget.swift`)
- A quarter of an unused share stays with its owner as reserve, so the owner can grow before the borrower gives the rest back. (`Sources/VeyrandiIntegrations/Notifications/NativeNotificationBudget.swift`)
- A center can always use what the others leave of its share. It borrows only when no center of higher importance is at its share. The total never passes the limit. (`Sources/VeyrandiIntegrations/Notifications/NativeNotificationBudget.swift`)
- A warning identifier is stored so each warning is sent once. A later period has a new identifier, so the same envelope can warn again. (`Sources/VeyrandiIntegrations/Notifications/NativeSentBudgetWarnings.swift`)
- The disclosure is already projected for privacy. The codec never adds a name or an amount that the projection removed. (`Sources/VeyrandiIntegrations/Notifications/NativeUpcomingDueNotificationCodec.swift`)
- fire gives the next reminder hour before the due date, or nil. A reminder with its fire day on the due date (monthly review) has that one time only. (`Sources/VeyrandiIntegrations/Notifications/NativeUpcomingDueNotificationCodec.swift`)
- A reminder with no reminder hour left fires at the first whole minute that is lateDelay after now. The earlier pending time stays, so a new publication does not move it later. (`Sources/VeyrandiIntegrations/Notifications/NativeUpcomingDueNotificationCodec.swift`)
- A reminder whose fired time has come is done. A later day does not announce the same payment again. (`Sources/VeyrandiIntegrations/Notifications/NativeUpcomingDueNotificationCodec.swift`)
- The lead time choices are 1 to 3 days, so the Russian form дня is the only plural form after 2 and 3. (`Sources/VeyrandiIntegrations/Notifications/NativeUpcomingDueNotificationCodec.swift`)
- The center sends each budget warning once and remembers the identifiers that it sent. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsBudgetWarningCenter.swift`)
- An accepted notification request is not delivery evidence. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsBudgetWarningCenter.swift`)
- A warning is remembered only after the system accepted it, so a failed or refused send tries again. One call sends no more than the budget share. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsBudgetWarningCenter.swift`)
- An accepted pending request is not delivery evidence. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsDailyLoggingCenter.swift`)
- One request with the identifier of the center replaces the pending one, so the reminder never doubles. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsDailyLoggingCenter.swift`)
- The center owns only requests with its own prefix. The text names no purchase and no amount, so a locked device shows nothing private. A pending request is not delivery evidence. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsPurchaseReminderCenter.swift`)
- A request with notBefore moves day by day until the fire time is at or after that instant, so a wait-ended notice never comes before the end. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsPurchaseReminderCenter.swift`)
- An accepted pending request is not delivery evidence. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsUpcomingDueCenter.swift`)
- Before the removal the record also holds the times of the pending requests. A late reminder keeps its time, so a new publication does not move it later. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsUpcomingDueCenter.swift`)
- Replacing a request with the same ID keeps its slot. At capacity, the code moves only one slot at a time and restores it if needed. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsUpcomingDueCenter.swift`)
- The center owns only requests with its own prefix. The text names no item, so a locked device shows nothing private. A pending request is not delivery evidence. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsWarrantyReminderCenter.swift`)

### VeyrandiIntegrations: Notifications concurrency

- NativeNotificationReadWait holds the mutex only for state transitions. SDK registration, timer cancellation and resumption run outside it. (`Sources/VeyrandiIntegrations/Notifications/NativeNotificationRead.swift`)
- claimRegistration is the registration boundary. Expiration while queued cannot start a later read. (`Sources/VeyrandiIntegrations/Notifications/NativeNotificationRead.swift`)
- Calls run one after another. Two replacements that interleave across their waits could leave a stale request. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsPurchaseReminderCenter.swift`)
- removeUpcomingDue waits for a running replacement, so that replacement cannot add requests after the removal. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsUpcomingDueCenter.swift`)
- Calls run one after another. Two replacements that interleave across their waits could leave a stale request. (`Sources/VeyrandiIntegrations/Notifications/UserNotificationsWarrantyReminderCenter.swift`)
