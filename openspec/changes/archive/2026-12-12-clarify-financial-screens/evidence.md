# Financial screens verification

The review used synthetic books in the native app. Each new book had its own test store. No physical device or real financial data was used.

## Results by task

- 1.1. The month and search UI tests passed. Host tests cover a day or date range followed by a month selection, retained non-date filters, a mixed-currency day and separate estimates. The Russian large-text view showed exact income and estimated expenses. Hiding amounts removed the figures from the inspected accessibility tree.
- 1.2. With an opening balance and no records, the account and the first goal action were reachable. A single expense opened its record and its only category. A multi-category report kept its spectrum and category route. Both calendar presentations opened their sources. The largest text test passed with the agenda and the month grid.
- 1.3. The new-book UI test reached the goal name field directly. The first-account test saved the opening and opened the account again after relaunch. The rendered review covered currency search, signed opening input, the amount-first form, zero, a valid amount, save and the saved summary. The customization test retained order.
- 1.4. The review covered English and Russian, the Russian example at the largest text size, hidden amounts, the earning basis, the assistant language action and iPad layouts. The design review led to a correction for a selection hidden by a currency search, separate amount errors, shorter sample text, access to all categories and a shared bank import action.

## Checks

The selected Swift host tests passed (62 tests in seven suites). The repository lint, screen text and color checks passed. The review used AXe on iOS 27.0. It did not measure motion or contrast on a physical display or include a full VoiceOver session.

The chart accessibility and life-time iOS unit suites passed (23/23). Six UI tests passed in one run on iPhone 17, including first-record analytics, the first goal, first account, manual entry, category retention after correction and the privacy menu on all five roots. Two entry tests previously stopped at the keyboard check on iPhone 17e. The keyboard frame was outside the window. After the software keyboard was enabled in Device Hub on iPhone 17, both passed with the same readiness checks.

On iPhone 17e, a search for К in the full list returned Кафе and Продукты. Selecting Кафе, entering zero and correcting the amount to 0,5 produced a receipt for Основной, Кафе and −0,50 €. Saving a new 500 € goal from the empty book returned to Overview with the new goal. On iPad Pro 11-inch, the last search layout showed the complete filter label and the all-time scope side by side. It showed 11 records for all time and eight for the selected month.

The two Transactions tests passed again after the iPad layout correction. The goal form now keeps the Name label after typing. The test expected the old placeholder. The captured field had label Name, an empty prompt and an empty value. The revised test verifies all three and retains the geometry and interaction checks. The create, correct and reopen test then passed. All 15 selected UI scenarios passed across the targeted runs and reruns. This is not a full UI lane.

The unsigned iOS and Mac builds and semantic analysis passed for the selected 81 Swift files. A separate strict analysis of the last three UI files and the additional goal test helper also passed. The final lint passed.

Strict validation of the change passed before archive. All 35 current specifications passed normal validation. The optional strict check of all specifications reported 19 passes and 16 failures from long requirement warnings. The output matched the same check of 77ef54542 byte for byte.
