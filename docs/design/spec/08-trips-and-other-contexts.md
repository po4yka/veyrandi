# 8. Trips and other contexts

This file holds section 8 of the [Veyrandi design](../../../DESIGN.md) router.

A trip or event has its own page. A relocation, a repair, and other plans are
spending plans and have no such page. Show name, dates, space, budget, actual cost,
linked operations, category breakdown, reports, and supported insights. Show planned or projected costs separately from actual costs.
**Design default:** a clear summary precedes detail; Add and Link existing records
are distinct visible actions. Add sits in the trailing toolbar and opens entry with
a removable context chip. A toolbar menu holds Link existing records and Close trip;
Link existing records also stays as a content button.
A read-only space hides the editing controls and states the reason in one line.

Trips can have a cover and map. They enhance place and memory while text carries
the financial meaning. A missing cover or denied location permission leaves the
page usable. Multiple currencies retain original values and expose conversion
basis when showing a total. Maps have a location/list equivalent.
**Owner decision (2026-10-11):** a place keeps its map position. The location
consent says that the place and its position are saved with the record. Place
search, the current place, and the map use Apple Maps. The Location level says
that Apple Maps receives the search text or the map area. In a shared space, it
also says that members see the place. A record refers to its place, not to a
name, so two places with one name stay apart. A name saved without a search
result is a place without a map position. The Analytics Places report shows the
scoped expense on a map with a list equivalent. A refund lowers the total of its
place, and a record left out of reports counts nowhere.

A context is not a second ledger copy. Access, linking, and moving records across
spaces follow the book and record contracts. A shared trip does not expose a
participant's unrelated personal transactions.

**Owner decision (2026-12-22):** an active trip with a budget answers "How much can
I spend today?" first. The amount below "Available today" is the first and largest
amount of the trip page and of the trip card. The amount for each later day follows
it as text. Planned, spent, and left are secondary. Before the trip, after it, with
no budget, and with an incomplete cost, no amount takes this place. The
[trip contract](../../specs/capital-life-models.md) owns the calculation.

**Owner decision (2026-12-22):** a large expense of today has an action on the trip
page, below the amount available today. Its sheet compares "Today only" and "Evenly
over the days left" with the amounts before and after, for today and for each later
day. All amounts are text. The entry form has no such step.

**Owner decision (2026-11-11):** the context card of the current or next trip
shows on Overview under Trips and events and on Planning below Upcoming. Its cover
also leads the trip page. When the book has more than one trip, a Trips and events
row under the Planning card opens the list of all trips and events. Before the trip, the cover hero gives the days to the
start. During the trip, it gives the day of the trip, such as "Day 3 of 9". After
the trip, the cover says "View trip or event". A shared trip's balance shows one
Settled row for each currency: the settled amount of the total that the members
owe, on a 4 pt neutral track with a label-color fill. Hidden mode removes the fill
and the amounts.
