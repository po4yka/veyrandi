# Design

## Context

Both lanes already keep their data per space: `lfKey()` and `pdKey()` read the key of the open space, and `pdRecords()`, `pdPlans()`, and `pdStore(key)` follow it. What was Personal-only was the entry (the Laptop plan card, the Analytics routes) and one default: `wbDefault()` set `cost: 'fixture'` for every space, and `wbRead` started with `cost: AN_LAPTOP.amount`, so the unavailable sentence of a shared space could name the Personal fixture.

## Decisions

- Entry in Planning, not Analytics. The owner decision puts the comparison in the Planning of its space. Personal keeps its Laptop plan card in Analytics and its Purchase decisions in Planning. A space with data gets one more block through `P1_SPACE_BLOCKS`; an empty space (`!recSpaceHas`) gets one group under its empty state, because Family and Home have no plans in the fixture and would otherwise never show the entry.
- A new route key `worktime`, not `laptop`. The page is `wbInsight(anLaptopValues())` for the open space. Keeping `insight-page:laptop` Personal-only keeps the privacy test strict: that key and the Laptop plan copy stay forbidden outside Personal.
- Default cost. `wbCostDefault()` is `fixture` in Personal, `plan:<id>` of the first priced purchase plan of the space, or `none`. An untouched default (`auto: true`) is recomputed on each read, so a plan added later becomes the default; saving the inputs sets `auto: false` and keeps the choice. `none` and an unavailable plan read as gaps ("Choose a cost", "The selected plan is unavailable."), and a `fixture` cost outside Personal reads as unavailable, so a restored or stale store cannot bring the fixture back.
- Cost options. A plan cost is `plan:<id>` (euro conversion with `recToEur`). The select lists the own priced plans and the own records outside Personal; Personal keeps its list.
- Own jobs and pay. The artifact keeps jobs in the Life tools of the open space, so it cannot prove "the viewing person's own jobs". It states the rule in one line (page and sheet) and the handoff names the native requirement. Rejected: reading the Personal jobs inside a shared space, which would put Personal data on a shared screen.
- Analytics routes. The two wrappers added by the privacy fix are ungated, because their counts are per space. The base `privateAnalytics()` stays Personal only.
- The privacy test lists change. `pd-reviews`, `pd-patterns`, and their copy are no longer forbidden outside Personal; `insight-page:laptop`, `wb-open`, `sa-hub`, "Laptop plan", and "Personal facts" stay forbidden. The new module checks that the pages behind the new entries hold no Personal data.

## Risks

The mockup and the native app differ on where jobs live (see the handoff). Another lane edits other regions of the same file in parallel; this change touches the named script regions only. Native checks are unrun.
