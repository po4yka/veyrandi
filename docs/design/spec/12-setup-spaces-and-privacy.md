# 12. Setup, spaces, and privacy

This file holds section 12 of the [Veyrandi design](../../../DESIGN.md) router.

**Owner decision (2026-12-24):** the first launch opens one welcome screen. It has
the name of the app, one sentence that says what the app shows, and two ways in:
Start with my data is the primary button and opens the setup, and Try an example is
the quiet button below it and opens the example. The welcome shows again until the
person selects one. It has no more pages, no feature list, no account, and no
permission request, and it does not show the light. One thread that parts into nine
is its drawing, with one part in the tint. It draws one time when the screen opens,
in the Lumen duration, and Reduce Motion shows it complete. The buttons stay at the bottom; at an
accessibility text size they follow the text in the scroll content. The
[service specification](../../specs/service-models.md) owns the behavior.

## First setup

**Owner decision (2026-12-24):** the first setup is one flow of 11 pages, with one question or one result on each
page. The [setup specification](../../specs/first-setup.md) owns the order, the saves, and the ways out.

- Forty threads are the one drawing of the flow. They never leave the page. Each answer gives them a new form: four
  ribbons for the four colors, a rosette of its own for each currency, the course of the balance for the account type,
  a level for the balance, a knot for the opened account, the 40 hours of a work week for the hourly rate, the ground
  of the country scene for the country, a stitch for each year for the birth year, and one current on the last page.
- The knot of the opened account is the one signature moment, and the durable save gives the one success haptic.
- A drag across the week moves the price, and a drag across the stitches moves the birth year. Minus and plus buttons
  do the same, and VoiceOver has one adjustable value.
- The threads move only after an answer or a page change, with the settle curve. With Reduce Motion they change with a
  fade. The threads are neutral or in the tint; the setup shows no light and no color wash
  ([section 9](09-visual-system.md), [section 10](10-motion-and-feedback.md)).
- Each page has a large title, one sentence that says why the app asks, and one docked primary button with the reason
  above it when it is off. Back, a progress line, and Skip are in the navigation bar. At an accessibility text size
  the drawing is small and the button follows the content in the page. In landscape on iPhone the question
  and the answers are in one column, and the drawing with the button is in the other, so the button covers no answer.

Validate input. Keep the currency visible with the balance. Show the date once in the date control next to the field.
**Design default:** start in a personal space. Shared-space creation and joining are accessible after setup. The
create action turns off at the first tap, so a second tap cannot create a second account.

**Owner decision (2026-12-18):** the first account of a book brings starter
categories in the language of the app: six for expenses (Groceries, Eating out,
Transport, Housing, Health, Subscriptions) and Salary for income. The same save
creates them, so the first record can take a category at once. A later account
adds none, and a book that already has a category gets none.

**Owner decision (2026-12-24):** the app offers the life-time profile one time, as the last questions of the first
setup. This replaces the full-screen form above the first screen of 2026-12-22. The
[life-time specification](../../specs/life-time-estimate.md) owns the behavior.

**Owner decision (2026-10-05):** setup stays short and has no feature tour. A What's
New sheet shows after an update with visible changes, starting with the first update
after the first release. It never shows at first launch, over unsaved entry, or over
the app lock.

**Owner decision (2026-10-04):** the currency page shows a fixed group of common currencies
(EUR, GEL, RUB, USD in code order). The group is the
same for everyone, depends on no language, region, or location, and preselects nothing.
All currencies shows the code and the name of the selection below its title. The row keeps that line free before the
selection, so that a tap on a common currency moves nothing. It opens the A to Z list, where search matches the
currency code and localized name. At an accessibility text size the row shows only the code. In the list the name is
then below the code, and a long word gets smaller and does not break. Group other codes separately. Keep restore
outside the list of currencies. Translate example names only when the app creates the example. Identify that book in
Settings.

**Owner decision (2026-10-04):** Settings groups its rows by scope. The current
space owns categories and tags, payees, templates, Trash, and export. The person on
all spaces owns these rows. They are appearance and palette, reporting
currency and rate sources, privacy and lock, language and region, notifications,
backup, sync, and connections. Since 2026-10-05, the person on all spaces also owns
haptics. Since 2026-12-01, the Appearance group has the Tilt and touch effects
switch below Haptics; its value is for the device
([section 10](10-motion-and-feedback.md)). The
person in one space owns the dashboard layout and the default account.
Since 2026-12-16 there is no Entry mode setting (section 6). The default account is
one explicit account unit for this person in this space; it includes the currency. Selecting it requires
an active unit and account. If it later becomes unavailable, entry asks for a new
choice. With no account set here, entry uses the rule of
[section 6](06-entry-editing-and-review.md). A save of one preference preserves the
other scopes.

**Owner decision (2026-11-11), open native gaps in the first release:** Settings starts with the
spaces of this device and New space; a space other than Personal has Rename space.
Setup guides shows Shared spaces only when Settings has Sync and backup and Members and sharing.
Sync and backup is the first row of All spaces. It holds the sync status, a conflict choice with
both versions, the devices of this person with Remove, the records that wait, the nightly
encrypted backup (off by default, kept on this device, the last 7), Back up now, restore, and
file sync to a folder in Files, which the nightly run also updates. Connections holds Apple Pay, bank messages through a Shortcuts
automation, the share sheet for text, Shortcuts and Siri, the Personal data API with named
tokens, and spreadsheet delivery to a folder. Read connections to banks stay out of the first
release. Diagnostics is off by default; a report stays on the device until the person sends it.
About holds the version, the privacy policy in the app, and the licenses. The App icon group of
Appearance lets the person select the coin behind glass (the primary icon) or the spindle
([section 3](03-information-architecture.md#system-surfaces)).

**Owner decision (2026-12-23):** the space is the head of Settings, and the rows have drawn icons, short groups,
and values. On iPhone and iPad the page has this order:

1. The head: one mark for each space of this device, then New space. The mark of the open space is large and in the
   tint, with its own woven pattern. The other marks are folded rings. The name stands below each mark. A tap on a
   mark opens its space. When the marks do not fit, the row scrolls to the open mark and fades at each edge that
   hides more marks: an alpha mask with no color, as on the period row
   ([section 3](03-information-architecture.md)). At an accessibility text size the marks are rows with a check
   mark for the open space.
2. The notice of the example book, only in that book. The head names it Example book.
3. Hide amounts. Its eye shows the state. At an accessibility text size the rows have no icon, and the switch alone
   shows it.
4. This space: Unfinished changes (only while a change waits), Members and sharing, Categories and tags, Payees and
   rules, Spending rules, Templates, Import and export, Trash, Rename space.
5. Only you: Customize Overview, Default account. These settings belong to this person in this space.
6. All spaces: Sync and backup, Spaces on this device, Connections, AI analysis, Privacy, Purchases and access.
7. App: Appearance, Entry mode, Reporting currency, Language and region, Notifications. These settings also apply to
   all spaces of this person. Entry mode leaves this group with the work that removes the setting (above, 2026-12-16).
8. Help: What's new, Setup guides, Diagnostics, About Veyrandi.
9. Delete local space, alone at the end.

A row shows its current value at the trailing edge when the value answers a question without a tap: the state of
sync, the route of AI analysis, the appearance, the reporting currency, and the language. The last backup is a second
line of Sync and backup. A value that is not read yet, or whose read failed, shows nothing. A row that opens a sheet
has the same chevron as a row that opens a page. [Iconography](../../iconography.md) owns the icons, and
[section 10](10-motion-and-feedback.md) owns the motion of the head and of the eye.

Space membership follows [shared-book authority](../../features/experience/f-070-shared-books.md).
Show members and permitted actions. Invite previews identify the exact space and
rights. Read-only or revoked access changes the available controls and explains
unresolved edits. Optional collaboration does not expose unrelated personal data.
Role matrices, invitation transport, ownership transfer, and synchronization
mechanisms remain implementation decisions owned by those contracts.

Normal app opening is the default. Settings offers optional protection and
clearly explains its timing and system-authentication fallback. A visible privacy
action hides amounts and sensitive derived facts across the relevant surfaces.
Apply privacy to accessibility values, detail popovers, app previews, widgets,
notifications, and share previews where implemented. A percentile remains
sensitive even if exact money is hidden.

Financial notifications show the kind of fact in plain text, with no names or
amounts. The one exception is the opt-in weekly life-time reminder (change
`add-life-time-outputs`, in Git history): it shows the day count of the life-time estimate and the
work time of this month, with the period and the as-of date. Its switch explains that
the system can show it on the Lock Screen and on a paired device. Hidden mode, the
app lock, the opt-out, and a deleted profile remove its pending and delivered
notifications. A budget warning appears once for each envelope and period. Settings
shows delivered notifications in an inbox with each notification's kind, title,
time, and body. A row opens its entity.

**Owner decision (2026-10-04):** hidden mode also hides direction words and the
sign of a difference, such as "less" or "more". It also hides a chart part that
shows for only one sign, such as a Difference node that shows only when positive.
Typed digits stay visible only in the active amount field while the person types;
the saved result follows hiding.

**Design default:** Hide changes the hidden state in the model and previews. It
revokes the prior shared snapshot before the screen changes. Financial
notifications always show generic content; widgets follow the privacy rule of
section 16 (owner decision 2026-11-22). The table below is the one list of
what hidden mode does to each component; other sections name a component and agree
with it.

| Component | Outcome in hidden mode |
| --- | --- |
| Hero figure and amount text | The currency symbol stays in locale order next to the hidden value; no sign and no color |
| Summary sentence | The hidden variant names the subject and says that amounts are hidden; no amount, sign, direction word, or entity chosen by rank, so no chip (section 4) |
| Overview tiles | The column tracks and the threads of the goal mark stay, with no light; no figure, share, direction, or category name (section 4) |
| Charts | The tracks stay and the marks hide; the share strip, the income dots, the pace tick, and the words about pace hide; a part that shows for only one sign hides; the Difference and shortfall nodes of Flow show as one neutral node (section 5) |
| Ledger rows and totals | No amount sign and no color (section 6) |
| Names of records, accounts, categories, tags, payees, budgets, goals, debts, investment assets, trips, templates, and spaces | The name stays, and each digit shows as "•"; so do the separators inside a number and a sign or currency mark next to it (owner decisions 2026-12-17 and, for investment assets, 2026-12-24). A note is not a name and hides. Analysis, Places, export, and restore keep their own stricter rules |
| Status words that reveal a sign: Deficit, Over, the Deficits line, Cover overspend, Cover with a transfer | Hidden |
| Search | Amount matching is off, and a caption says so (section 6) |
| Story page | The cover stays; one sentence says that amounts are hidden; paragraphs with amounts, signs, direction words, or a ranked entity hide (section 7) |
| Ask AI | Amounts are structured values and are masked before they show (section 7) |
| Amount field | Typed digits show only in the active field while the person types; the saved result follows hiding |
| Accessibility values and detail popovers | They say that amounts are hidden and give no value |
| Widgets, previews, and snapshots | Hidden before the snapshot leaves the app (section 16) |
| Inactive scene | An opaque cover shows the app name only (decision of 2026-10-08, below) |
| Motion | Hide replaces values at once; show fades them in (section 10) |

**Owner decision (2026-10-08):** while amounts are hidden and the scene is not
active, an opaque cover shows the app name only. The cover uses the timing of the App lock row in
section 10: it appears at once and fades out over 0.2 s. The first stage
covers only while amounts are hidden. The lock stage widens the trigger, and so
does the Hide in the app switcher switch, which is off by default. Turning that
switch off asks for device-owner authentication. This cover is for iPhone and iPad;
[section 17](17-mac.md#settings) owns the cover of the Mac book.

**Owner decision (2026-12-17):** the hidden flag stays after a relaunch, until
the person shows amounts. It replaces the reset at relaunch of the decision of
2026-10-08. The example book keeps its own flag. The app reads it before the first
frame, so the first frame and the app switcher image never show an amount. The
Mac app still starts with amounts shown ([section 17](17-mac.md#settings)).

The lock timing choices are Immediately, After 1 minute, After 5 minutes, and After
15 minutes. Each change asks for device-owner authentication. A delayed lock still
covers the scene while it is not active, and a restart always locks an enabled app.

Follow [display privacy](../../features/experience/f-077-private-display-lock.md)
and [fact privacy](../../features/insights/f-149-fact-privacy-controls.md).
Hidden values do not alter stored inputs. Shares have an explicit preview.
Country/profile disclosure and optional remote processing remain controlled
choices; a provider failure does not authorize another recipient.

**Owner decision (2026-10-05):** the first release does not share a day or a trip
as an image. People share records through export.
