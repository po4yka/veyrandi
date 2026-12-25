---
paths:
  - Sources/VeyrandiUI/LifeTools/NativeLifeToolsPage.swift
  - Sources/VeyrandiUI/LifeTools/ToolMarks
---
# life-tools-page Specification

## Purpose

Show the five life tools of iPhone and iPad on one page, with the state of each shopping list, weekend budget, job, habit, and owned item before its page opens.

## Requirements

### Requirement: One drawn mark for each tool

Each row of the page SHALL show the name of the item, its state in words, and one mark across the row. The five tools SHALL have five different thread marks: lines with the weight, the ink, and the dash of `LumenThreadPaint`, and no picture of an object. In each mark the ink color SHALL show recorded data only, the mark color of the palette SHALL show the items in the basket, the part of today, or the newest part, and a pale line SHALL show the place that has no data. The words SHALL state the same state as the mark, and VoiceOver SHALL read the words and not the mark.

| Tool | Mark | Words |
| --- | --- | --- |
| Shopping list | Each item is a thread with a loose end; the thread of an item in the basket runs into one bundle. A list with more than 14 items has 14 threads, in proportion | The count in the basket and the count of items |
| Weekend budget | An arch stands on the line of the days; its height is the part of the budget that is left, and its lit part ends at the current day. A budget with no known amount left is a pale dashed arch at the full height | The amount left, the amount over the budget, or the amount spent when there is no budget |
| Job | Seven lines are the last seven days, with today at the bottom; a line is 24 hours, and each shift that starts on one of these days is a thread from its start to its end. The part of a shift after today has no line, and the words count the whole shift | The paid hours of the last seven days |
| Habit | One thread with the newest slot at the end: a loop is avoided, a gap is consumed, and a pale dashed line has no record | The current streak |
| Owned item | Each arc is one month, and the last arc of a year is longer; after 24 months an arc is one quarter, and after 72 months it is one year | The word "Acquired" and the time since the acquired date; an item with no acquired date uses the day of its linked purchase. In the first month the words count the day of acquisition as day 1. The arcs stop at the last day of the item with no lit end, and from that day the words state the days that it was with the person. The work time a day comes last, when [life-time-threads](life-time-threads.md) gives it a value |

#### Scenario: Two items in the basket

- **WHEN** a list has three items and two of them are in the basket
- **THEN** the row says "2 of 3", two threads run into the bundle, and one thread has a loose end

#### Scenario: Spending over the weekend budget

- **WHEN** the recorded spending of the window is more than its budget
- **THEN** the arch is below the line of the days in the overspend color, and the words state the amount over the budget

#### Scenario: A shift through midnight

- **WHEN** a shift starts at 18:00 yesterday and ends at 06:00 today
- **THEN** the line of yesterday has a thread for its last quarter and the line of today has a thread for its first quarter

#### Scenario: An item with no known start

- **WHEN** an owned item has no acquired date and no linked purchase
- **THEN** its arcs are pale and the row states no age

#### Scenario: An item after its last day

- **WHEN** an owned item has an acquired date of 1 August and a last day of 5 September, and today is 23 December
- **THEN** the arcs show one month and the words say that the item was with the person for 36 days

### Requirement: An empty tool invites the first item

A tool with no visible item SHALL show its pale mark and the action that creates its first item in one row. A tool with items SHALL keep the action as the last row of its section. A book that is read only SHALL show no create action, and an empty tool SHALL say "None" above its pale mark.

#### Scenario: First shopping list

- **WHEN** the book has no shopping list and the person selects the row of that tool
- **THEN** the form of a new shopping list opens

### Requirement: Archive switch only with an archive

The page SHALL show the switch for archived items after the five tools, and only when a list, a weekend budget, a job, a habit, or an owned item is archived. An archived item SHALL have the word "Archived", a mark at half strength, and no motion.

#### Scenario: Nothing is archived

- **WHEN** no item of the five tools is archived
- **THEN** the page has no archive switch

#### Scenario: One archived habit

- **WHEN** one habit is archived and the switch is off
- **THEN** the page has the switch, and the habit is not on the page

### Requirement: A mark moves once for a changed state

A mark SHALL move one time, for 900 ms, from its last shown state to its new state when the state changed: the thread of an item runs into the bundle or back, the arch changes its height, a shift is drawn from its start to its end, a loop is drawn or the thread breaks, and the arcs grow. When the count of the parts changes, the parts that stay SHALL slide to their new places, and the parts that go SHALL retract. A new day alone SHALL move the shifts one line up and SHALL NOT draw them again. The motion SHALL wait until the mark is on the screen, the app is active and unlocked, and no form or page that goes back is over it. The first view of the page SHALL show each state with no motion. With Reduce Motion or in Low Power Mode the two states SHALL crossfade in 100 ms.

#### Scenario: Return from a shopping list

- **WHEN** the person puts two items in the basket on the page of the list and goes back
- **THEN** the two threads run into the bundle one time, and the next return shows no motion

#### Scenario: A new habit

- **WHEN** the person saves a new habit
- **THEN** its mark starts as the empty mark and moves to its state after the form closes

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the state of a tool changed
- **THEN** no shape moves, and the new state replaces the old state with a crossfade

### Requirement: Hidden amounts on the page

When amounts are hidden, the name of each tool SHALL show each digit as "•" in its row and in the title of its page. A weekend budget SHALL show its dates in place of the amount, VoiceOver SHALL say that the amounts are hidden, and its arch SHALL be a pale dashed line at the full height. The row of an owned item SHALL state no work time. A change to or from hidden amounts SHALL have no motion.

#### Scenario: Hide amounts on the page

- **WHEN** amounts become hidden while the page is open
- **THEN** the page shows no amount, no part of the budget, and no overspend color at once
