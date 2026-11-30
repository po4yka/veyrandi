# Design

## Context

[The hem record](../../../docs/design/lumen-elements-hem.md) has the audit, the three variants, the owner decisions, and the lab evidence. [The integration plan](../../../docs/design/lumen-elements-integration.md) puts the hem third and gives its files and gates. The shared hero kit is on `main`.

## Goals / Non-Goals

Goals:

- One mark for the net worth history, in production code with host tests.
- The picture of the lab Sheet, with the paint, the clock, the band, and the hand-off of the kit.
- No second path: the plain trend line of the net worth history is gone.

Non-Goals:

- Light optics on the Capital root. That is the work of the light optics line.
- A device trace. The session that merges the elements arranges gates 4, 5, and 7.
- A change of the Assets and Liabilities blocks below the lead.

## Decisions

1. **The hem is the plot of the history chart, not a new block.** `NativeNetWorthHistoryPlot` draws `LumenHem`. The chart keeps its heading, range control, readout, gap text, and actions, so the list equivalent and the snapshot page stay. Alternative: a hem in the lead and the old plot on the Overview page; rejected, because it keeps two marks for one value.
2. **A row carries its assets and liabilities.** `NativeOverviewCapitalPoint` has them; `NativeNetWorthHistory.Row` gets the two values. A row with no net worth is an incomplete snapshot, and it breaks the hem. A row with a net worth and unknown sides keeps its lit part and gets dashed verticals in place of the parts with no light; the mark does not make up a split.
3. **Equal spacing by snapshot.** The points are month ends, so the spacing by index and the spacing by date agree. The mark has no amount axis: the readout gives the amounts.
4. **Still canvases, no cached pictures.** The lab drew each layer into a picture; the measured gain was about one point on the Simulator. The kit band needs a layer with no state, so production uses equatable canvases. The loop moves one mask above a still canvas.
5. **The light is a window across the sheet.** The kit running light goes along one thread; the hem light goes across the threads, from the oldest snapshot to the newest. It keeps the lab form and takes the clock of the kit.
6. **The mood of the root.** The Capital root passes `LumenHeroMood` of the sign of the net worth to its chrome. Hidden amounts and no net worth give the neutral mood, so the light does not show the sign of a hidden amount.
7. **The press and hold.** A press sends its point to the light optics responses when the environment has them. No new gesture type: the hem uses the long press of the chart selection.
8. **Accessibility.** The mark is one adjustable element. Its value is the spoken text of the selected snapshot, or of the newest one: the date, the net worth, the assets, and the liabilities. An accessibility text size keeps the mark; the list equivalent stays one action away.

## Risks / Trade-offs

- The mark has no axis labels. A person reads an amount only from the readout. The owner accepted this for the hero marks.
- The band and the ring do not show on the Capital root in the app, because that root has no light optics. The record must state this.
- The capital snapshot gives seven monthly points at most, so the rule for more than 40 snapshots has no data in the app today. The geometry has a host test for 60 snapshots, and a snapshot image covers it.
- The cost of the loop has only Simulator values. The device gate is open.
