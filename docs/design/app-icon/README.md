# App icon documentation

This directory holds the rules, the tools, the technique, the method, and the history of the Veyrandi app icons. Read it before you draw, change, add, or review an app icon. It records the work of 2026-10 to 2026-12-23, so that the next task does not repeat a rejected idea or a known dead end.

[DESIGN.md](../../../DESIGN.md) owns design decisions. The contract [application-icon](../../specs/application-icon.md) owns the required behavior of the icons. This directory explains how to do the work and why the icons are the way they are. When this directory and the contract disagree, the contract wins, and the difference is a fault of this directory.

## Icons in the app

| Icon | Document | Role | Selected by the owner |
| --- | --- | --- | --- |
| Coin behind glass | `App/VeyrandiCoinBars.icon` | Primary icon: a round coin with no sign behind three clear glass bars | 2026-12-23 |
| Spindle | `App/VeyrandiSpindle.icon` | Alternate icon: a bundle of 11 thin threads that spreads and gathers again, with no glass body (the contract says "about ten") | 2026-12-06 |

The primary icon also has three build variants: `App/VeyrandiCoinBarsDebug.icon`, `App/VeyrandiCoinBarsBeta.icon` and `App/VeyrandiCoinBarsRC.icon`. A release shows none of them. See [Build variants of the primary icon](pipeline.md#build-variants-of-the-primary-icon).

The owner removed the Glass coin (`App/VeyrandiCoin.icon`, with the dollar sign) and the Plain coin (`App/VeyrandiCoinPlain.icon`, with no sign) from the app on 2026-12-23. The commit `164ef65ad` of `main` holds the two documents and their previews. The other files of this directory keep their facts, because they are measured examples of a coin made of SVG layers.

No icon was inspected on a physical device. [Open points](open-points.md) lists this gap and each other gap.

## Read by task

| Task | Read |
| --- | --- |
| Add an alternate icon, replace the art of an icon, run the checks, record the evidence | [Icons in the app and the production pipeline](pipeline.md) |
| Draw the Debug, beta and release candidate icons again, or add a build variant | [Build variants of the primary icon](pipeline.md#build-variants-of-the-primary-icon) |
| Decide what an icon can show, or check a drawing against the taste of the owner | [Owner rules in force](owner-rules.md) |
| Write or change `icon.json`, prepare SVG layers, render with `ictool`, find the cause of a render fault | [Apple rules, Icon Composer and the renderer](icon-composer.md) |
| Draw threads, a coin, a sign, or a ground; select widths, counts, and colours; prepare the Dark and monochrome layers | [Drawing technique](technique.md) |
| Plan a round, write a brief, make comparison sheets, run blind readers and judges, run parallel sessions | [Working method](method.md) |
| Learn how the primary icon changed and what each round of the glass coin found | [History of the primary icon](history-primary.md) |
| Learn what the search for alternate icons tried and why the Spindle was picked | [Exploration of the alternate icons](history-alternates.md) |
| Check if an idea was tried before, or what readers see in a form | [Catalogue of readings and rejected ideas](readings.md) |
| Learn what outside icon references teach, or compare an icon with them and with system icons in numbers | [Study of the icon references](reference-study.md) |
| Find what is not verified, not decided, or kept in reserve | [Open points](open-points.md) |

For a new icon task, read [Owner rules in force](owner-rules.md), [Working method](method.md), and [Catalogue of readings and rejected ideas](readings.md) first. Read the other files when the task reaches their subject.

## Rules in short

Each line is a summary. The linked file holds the full rule, the words of the owner, the date, and the reason.

- The icon is a standalone mark with its own silhouette and material. It is not a crop of an app screen and not a flat generic glyph ([Owner rules in force](owner-rules.md)).
- The colour is in the light, in small areas. The ground is quiet. Do not use a bright or acid palette, metal, rope, or beige ([Owner rules in force](owner-rules.md)).
- Threads are thin and come in a bundle. Do not draw one thick tube. Threads do not go in steps and are not straight as a ruler ([Drawing technique](technique.md)).
- A coin has no digit and no ring of dots, beads, teeth, or notches ([Owner rules in force](owner-rules.md)).
- A line that ends at an object reads as a speed line. In an icon with an object (the coin), threads go from edge to edge and pass behind the object: 18 of 18 readers read a flying coin when a thread end was inside the canvas ([Catalogue of readings and rejected ideas](readings.md)). The Spindle has no object and its ends fade inside the canvas. Whether this is a general rule is an open point ([Open points](open-points.md)).
- Write the placement in numbers before you draw: axes, centers, ratios, and tangencies ([Drawing technique](technique.md)).
- Render each variant in the six appearances and at 1024, 180, 120, 87, 60, 40, and 29 px. Judge at 180 and 60 px, not only at 1024 px ([Apple rules, Icon Composer and the renderer](icon-composer.md)).
- Show the owner more than one variant, in the light and the dark appearance together, next to system icons ([Working method](method.md)).
- A panel of readers and judges finds faults. It does not select the icon. The pick of the owner differed from the leaders of the panel ([Working method](method.md)).
- A generated image is a reference only. It is never a layer of an icon ([Working method](method.md)).
- Do not use a sign that extremist groups use. Screen each rune and each historic sign before you draw it ([Owner rules in force](owner-rules.md)).
- An icon reaches the app through a spec update and a pull request, with renders and Home Screen captures as evidence ([Icons in the app and the production pipeline](pipeline.md)).

## Kinds of statement

The files keep four kinds of statement apart. Do not move a statement from one kind to another.

| Kind | How the text shows it | Weight |
| --- | --- | --- |
| Owner decision | The words of the owner in Russian in quotation marks, an English gloss, and the date | A rule. Only the owner changes it. |
| Measured finding | Counts of a panel or values of an audit, with the round | Evidence. A new measurement can replace it. |
| Tool fact | A behavior of Icon Composer, `ictool`, Xcode, or the Simulator, with the date of the test | True for the tool version of that date. Test it again after a tool update. |
| Inference of the coordinator | The text says that it is an inference or a rule of the coordinator | A working assumption. Ask the owner before you treat it as a rule. |

## Local research files

The research files of the icon work are in `.local-output/icon-research` of the checkout of the owner. They are local files outside Git: sketches, generator scripts, renders, comparison sheets, and panel summaries. They can be absent. These documents name them as the source of a statement, but each statement is complete without them.

## Keep this directory current

1. Record a new owner decision in [Owner rules in force](owner-rules.md) with the words of the owner and the date. Record it in the [decision log](../decision-log.md) too when it changes a rule of DESIGN.md.
2. Keep one home for each statement. The other files link to it.
3. Add each new round to the history file of its icon, and each new false reading or rejected idea to [Catalogue of readings and rejected ideas](readings.md).
4. Remove an open point from [Open points](open-points.md) only when its evidence exists, and name the evidence.
5. Write new English text in ASD-STE100 Simplified Technical English, one paragraph on one line.
