# Spec Delta

## ADDED Requirements

### Requirement: Category chip order in the entry form

The category chip field of an Expense or Income form SHALL show six active categories that the record type permits, then All. The chips SHALL be in order of the number of records of the space, dated in the last 90 days, that use each category, with the most used first. Categories with an equal count SHALL be in order of their names. The app SHALL compute the order from the records and SHALL store no order.

#### Scenario: Most used first

- **WHEN** in the last 90 days the space has 9 expense records in Groceries, 4 in Transport, and 1 in Health, and the person opens an Expense form
- **THEN** the first three chips are Groceries, Transport, and Health, in that order

#### Scenario: Record before the period

- **WHEN** Rent has 30 records that are all older than 90 days, and Cafes has 2 records in the last 90 days
- **THEN** Cafes comes before Rent

#### Scenario: Period boundary

- **WHEN** today is 2026-11-23 and a category has one record dated 2026-08-26 and one dated 2026-08-25
- **THEN** the count of that category is 1

#### Scenario: Equal counts

- **WHEN** Cafes and Books each have 2 records in the period
- **THEN** Books comes before Cafes

#### Scenario: Category of the other type

- **WHEN** Salary is an income category with 12 records in the period and the person opens an Expense form
- **THEN** Salary is not one of the chips

#### Scenario: Archived category

- **WHEN** the most used category is archived
- **THEN** it is not one of the chips, and the next categories move up

#### Scenario: No records in the period

- **WHEN** the space has no record in the last 90 days
- **THEN** the chips are the first six permitted categories in order of their names

#### Scenario: Removed record

- **WHEN** a record is removed and the form opens again
- **THEN** the count of its category does not include the removed record
