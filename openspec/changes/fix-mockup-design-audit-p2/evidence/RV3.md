# RV3 — Date capsule in every entry form (review of R11)

Review finding (medium): the planned-payment form still showed the browser date field; a
failed date check focused the hidden `#entry-date` input; a cleared date left the old label
on the capsule.

Fix: `recDateField(d, label)` takes the field label, and the planned-payment form uses it
for Due date. A failed date check focuses the capsule. An empty or invalid date shows
"Choose a date" (RU "Выберите дату") on the capsule and in its accessible name.

TDD: `EntryFormTests.test_date_capsule_in_every_form_focus_and_clear`. Red: the planned
form had no capsule (`{'btn': False, 'hidden': False}`). Green: capsule present with the
hidden date input, the cleared label "Choose a date", and focus on `entry-date-pick` after
a failed save.
