# 8. Trips and other contexts

This file holds section 8 of the [Veyrandi design](../../../DESIGN.md) router.

A context such as a trip, move, or renovation has its own page. Show name, dates,
space, budget, actual cost, linked operations, category breakdown, reports, and
supported insights. Show planned or projected costs separately from actual costs.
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
