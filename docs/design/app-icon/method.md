# Working method

This section records the method that produced the Glass coin, the Plain coin and the Spindle, the steps that failed, and the measured limits of the tools of judgement. Other files own the facts about files, owner rules, Apple rules and drawing technique: see [Icons in the app and the production pipeline](pipeline.md), [Owner rules in force](owner-rules.md), [Apple rules, Icon Composer and the renderer](icon-composer.md) and [Drawing technique](technique.md). The dated history of each round is in [History of the primary icon](history-primary.md) and [Exploration of the alternate icons](history-alternates.md). The false readings are in [Catalogue of readings and rejected ideas](readings.md). The open questions are in [Open points](open-points.md).

Four kinds of statement appear below. An owner decision has the owner's Russian words in quotation marks, an English gloss in parentheses, and a date. A measured finding names its panel or audit and gives its numbers. A tool fact comes from a command or a file. A reading of the coordinator is marked "inference". A panel verdict is never an owner decision.

The working files of the research are local. They are in `.local-output/icon-research/` (outside Git, can be absent in another checkout). The shared folder `.local-output/icon-research/shared/` held the brief, the app facts, the app images and the strip of iOS 27 system icons. Merged worktrees can go with their `.local-output` folder, so no rule here depends on those files being present.

Chat times are UTC and file times are local time (UTC+4). This is an inference of the coordinator. Order events by date and do not build an argument on clock times.

## The order of work that the history proved

The first round started on 2026-12-04. The Glass coin was installed on 2026-12-05. The Spindle was picked and installed on 2026-12-06. Rounds that skipped a step below were rejected or produced no decision. Rounds that kept the order produced the accepted icons.

1. Write the brief with the facts of the app. Look at real app images before the first drawing. Reason: rounds 1 and 2 were drawn from seven hex values and the owner rejected both.
2. Make many variants that differ in silhouette, not in finish. Reason: the owner asked for this on 2026-12-05: "Разработай разные варианты положения монеты и нитей" (work out different variants of the position of the coin and the threads). A set of six that "differs in finish only" was judged "one idea six times" by the gaps audit.
3. Place each part with numbers: axes, centres, ratios, tangencies, margins. Check the box centre and the margins by script. Nothing is placed by eye.
4. Render each variant in all appearances (Default, Dark, Clear light, Clear dark, Tinted light, Tinted dark) and at real small sizes. Light and dark come together from the first round, because the owner asked on 2026-12-05: "Сразу прорабатывай вид иконки и в светлой и тёмной" (work out the icon in light and in dark at once).
5. Put the variants on a sheet with the real app image and the strip of iOS 27 system icons on the same sheet.
6. Run blind readers on single images. Run judges on the sheet.
7. Send the owner one sheet with one question. Build the Icon Composer documents only for the picked sketch.
8. After the owner pick, bring the pick to production in a separate session, with a spec update and a pull request. The Glass coin went through pull request 82. The Spindle went through pull request 105. The owner approved each publication step in chat. The steps of that session are in [Icons in the app and the production pipeline](pipeline.md).

## Craft research of 2026-12-04: order, gates and precedents

The craft research of 2026-12-04 is a set of proposals from reading Apple sources and practitioners. It is not a record of what the sessions did. No source shows that its gates ran as written. Apple wording was read through summaries, so the exact words are not verified.

- Start from an idea, not from rendering. Apple's lab step 1 is a visual metaphor that is found by talking and writing about the app. Write the one idea in one sentence and name the refused defaults before any drawing. Keep the sentence visible through all later steps.
- The recommended order: brainstorm real objects from 3 source families (tools and craft, nature, glass and light). Draw 20 to 40 paper thumbnails and let an outsider review them. Run a silhouette round in black on white at about 32 px with 8 to 12 candidates. Keep 3 or 4 survivors. Then draw 2 to 4 flat vector layers. Then add the Icon Composer material. Then check the six appearances and a real device. Last, use an independent reviewer.
- Silhouette first, material second. Cut detail until the idea starts to fail, then keep the last version that worked. Judge flat black on white at 29, 60 and 120 pt side by side. A glass effect cannot rescue a shape that does not read flat. The 2026 Apple lab says to settle shape before colour and gradient. The Keynote podium kept its identity across render styles.
- Keep dropped sketches and earlier rounds. WWDC17 says that an abandoned direction may prove best. The Apple News icon went through three designs. The winner had fully visible edges, strong contrast and a bold graphic render. The more abstract versions hid the key edge.
- Gate tests that the research proposed: the silhouette test (black on white at 29, 60 and 120 pt); a squint or blur test; a one-sentence stranger test that does not use the word "screen"; the crop test; a subtraction test (remove each layer, and if the icon is no worse, delete the layer); a category and AI-average test (put the icon between 3 finance icons and 3 aurora or orb icons); a mono and one-hue test with Clear and Tinted; a material swap test (remove the glass, and the identity stays); a thin-line and glass check on a device.
- An independent critic gate was proposed. The critic did not draw the icon and sees PNGs only (all appearances, 40 and 60 pt). The pass mark is 4 or more on concept and finish and no score below 3. The gate runs at most 3 rounds, and the same critic serves all rounds. If two rounds change nothing, change the object and not the polish. No source shows that this gate ran as written.
- Keep a comparison table with 5 columns (source family, ground, material, hue, richness source) for each round, so that a new round cannot repeat an old one under a new name. A process that only subtracts ends in a wireframe: the flatness of round 1 was an over-correction.
- Precedents of a motif turned into an object: Freeform (an ink scribble over a blue glass shape that reflects an orange circle, about 3 shapes and 2 colours); American Airlines (the eagle split into 4 groups, and a bolder distortion was refused by the brand and by legal); Instagram 2016 (the rainbow kept as a gradient with one glyph); Stripe 2025 (one diagonal stripe from a wordmark detail, secondary source). The Apple Creator Studio icons are one flat symbol on a colour field.
- The local app-designer-pro skill gives a process (a concept sentence, three source families, a critic, stop rules). It has only about 18 lines on icons and nothing on Icon Composer, glass or appearances. Its bans on glow, thin lines and violet gradients conflict with the language of the app. The rule in `slop.md` section 3 resolves this: light is allowed only as light inside one object that has a silhouette and a material.

## The brief

A brief is the first document of a round. It decides what the workers draw. The start brief (brief v1) caused the loss of rounds 1 to 3 in three sessions. Brief v2 of 2026-12-06 is the model. The first lines of brief v2 state that the owner statements in it are the only authority and all other text is the coordinator's.

A brief must contain these parts.

- The facts of the app, each with a source file and line. The shared file `.local-output/icon-research/shared/app-facts.md` did this. Its facts about threads: the Overview current has 24 threads (`LumenHeroMath.swift:46`). A thread line is 1.4 pt, plus 0.2 pt for a lit thread and plus 0.5 pt under Increase Contrast. The pitch is 2.3 pt and the polyline step is 3 pt. The caps are round. The threads are smooth, slowly wavy, and they fade out (alpha 0 at 0.88 to 1.0 of the length). The lit head dot is 2.6 times the line weight and stops 14 pt before the edge. An unlit thread is the ink colour at 40 percent. A neutral thread is the Slate tint. Lit threads run from azure (`#2F6BE6` or `#2F7BFF`) to teal-green (`#0B8F7D` or `#2EE6C5`). Deficit threads are amber or orange.
- The facts about surfaces: there are three layers (light, veil, Liquid Glass for controls). The veil is a translucent card at 40 percent (light) or 35 percent (dark) of the card colour, with a lit hairline edge. It is not Liquid Glass and it has no shadow. Liquid Glass is only for controls. The card radius is 30, the row radius is 26 and the inner radius is 14. The app has no bevel, no facet and no hard shadow, and no digit or dollar sign in an in-app mark. Nothing Norse is visible in the product UI.
- The right colour list. Mark colour in the app is Slate: tint `#3D5E7A` light and `#92B6D5` dark, ink `#1B2025` and `#E8F0F6`, page `#F1F2F6` and `#07090D`. Azure `#2F6BE6` (light) and `#2F7BFF` (dark) appear only on lit threads. Brief v1 listed azure (`#2F7BFF`), violet (`#6B4BFF`), sky (`#1E9BD8`) and lavender as "app colours". They are aurora stops. Rounds 1 to 3 of all three sessions followed the wrong list.
- The owner statements in force, quoted, with the date (see [Owner rules in force](owner-rules.md)). Where an owner rule and the app disagree, the owner rule wins for the icon. Two cases: the app has teal-green on lit threads, and the goal mark has straight threads.
- The real images: the Overview in light and dark, the goal mark, the spectrum mark, the states mark, and the strip of system icons. The true light screens are `SnapshotTests/Baselines/xcode27.1-ios27.0/test*Light.1.png`. The files `demo-*-light.png` in the research folder are dark screenshots with a wrong name.
- The refused defaults: the owner rejections, the false readings already found ([Catalogue of readings and rejected ideas](readings.md)), and the extremist-sign check.
- The gates a sketch must pass, the judging rules, the report format and the write rules (below).
- The roles. Split roles by the question to answer, not by the type of subject. Brief v1 split the work into time, object and abstract. This pushed all three sessions to stock objects and generic signs.

Brief v1 had seven errors. Each has a cost.

| Error of brief v1 | Cost |
| --- | --- |
| It put "a field or bundle of threads" off-limits. | The threads are the central idea of the app. The owner sent every session back to them. |
| It gave the wrong colour list. | Rounds 1 to 3 of all sessions used the aurora stops as the mark colour. |
| It named no design source and showed no screen. | No session opened a design document before the second feedback. |
| It asked for a row beside iOS 27 icons and closed the folder with that sheet. | No judge saw a real iOS 27 icon. |
| It split the work by subject type. | Stock objects and generic signs. |
| It demanded three finished Icon Composer documents per round before any direction was agreed. | About 65 documents were built in rounds 1 to 4. None was accepted. |
| It passed no facts between the sessions. | The sessions repeated each other. By round 4 most icons of the three sessions were one picture. |

Rules for the brief, with the reason.

- Say when a rule of an earlier brief is replaced. Brief v2 states that the owner answers of 2026-12-06 replace four stricter lines: "mint and green removed completely", "use no rune unless the owner asks", "Slate ink on the neutral tile; azure only on the lit part", and the limits "not the goal figure" and "not the spectrum" of its roles section.
- Do not forbid a whole class of idea without the owner. The coordinator's start brief put threads off-limits. The owner lifted this with the feedback F2 of the thread study: "Отдельно изучи концепцию нитей в приложении и продумай интеграцию их в построение элемента иконки" (study the concept of the threads in the app separately and think how to integrate them into the construction of the icon element). Check the current brief before you apply an older ban.
- Give the thread rules as a sketch rule: 10 to 12 threads that read at 60 px, a slow common curve, a changing pitch, ends of different length that fade, no start on one vertical line, at most one lit part, a head no wider than a few thread widths. The owner count for the coin icons is "Средний: 10–12 нитей" (medium: 10 to 12 threads, 2026-12-05). The Spindle drawing has 11 threads. The owner accepted the drawing as shown, so its look is the contract, and the contract text says "about ten". The count of [Owner rules in force](owner-rules.md) is the one that applies.
- The thread-end rule has two sources that disagree. For an icon with an object (the coin), the threads run from edge to edge of the canvas and pass behind the object. This is a measured finding: 18 of 18 readers read a flying coin when a thread end was inside the canvas (2026-12-05). The rule "nothing cut by the tile edge" in brief v2 is a rule of the coordinator for new alternate icons. The Spindle has no object, and its thread ends fade inside the canvas. No owner statement decides a general rule. This is an open point: see [Open points](open-points.md).
- Brief v2 said "none of the earlier subjects (coin, hourglass, portrait)" for new icons. The coin is the primary icon and the accepted base. The rule applies to new alternate icons only.
- Add the answers of the owner to open questions at once, with their scope. The owner answers of 2026-12-06 cover alternate icons for the money link ("Не обязательно для альтернативных иконок"). They do not cover the primary icon (this is the scope that the coordinator gave them: inference).

## Study of the app before the first sketch

Step 0 of brief v2 is a study. Read the app facts in full. Look at the six real images and the strip of system icons. Look at the latest sheets of the sibling sessions. Write ten lines "what the app looks like" at the top of the ideas file. Do all of this before the first sketch.

Reason: no session of the first four rounds looked at a real image of the app before the third owner feedback. The only round that showed judges real app images (object round 4) found real faults, among them that the focus mark repeats the goal mark and the prism repeats the spectrum. The owner on 2026-12-04: "Сейчас ты просто встраиваешь часть интерфейса в неё, а не делаешь самостоятельный дизайн на его основе." (Now you just embed a part of the interface in it, you do not make an independent design based on it.) In the same message of 2026-12-04 (15:57 chat time) the owner allowed an image generation model for reference images and attached a zip of the app-designer-pro skill.

Apple's own lab step 1 is a visual metaphor that is found by talking and writing about the app. Write the one idea in one sentence before any drawing and name the refused defaults. Keep the sentence visible through all later steps. The owner seed ideas of 2026-12-04 were: the thread as time and effort tied to a human choice, "Becoming" (Verðandi, the Norn of the present), and money as hours of life.

## Read a feedback line in two ways

The coordinator applied each owner feedback in its smallest literal sense, and the cost was high. "Too obvious, not Scandinavian" became runes in all three sessions. "Study the threads and integrate them into the construction" became the same rune or object redrawn with thread strokes. The owner answered on 2026-12-06: "ты просто использовал нити как материал для той же иконки, это неправильный подход" (you just used the threads as material for the same icon, this is the wrong approach). In the app a thread is a data mark with behaviour. It is never a stroke style or a hatch.

Rule: when a feedback line has two readings, show both readings on the sheet or ask one question. Do not choose the smaller one in silence.

## Numeric placement

Write the system of axes, centres, ratios and tangencies in numbers first. The owner rule is in [Owner rules in force](owner-rules.md). The numbers that worked (the 700 x 700 safe square, the box centre, the clearance between a thread and the coin, the entry angle of a thread under the rim, the 60 px budget) are in [Drawing technique](technique.md) and [Apple rules, Icon Composer and the renderer](icon-composer.md). This section records only the checks that the rounds ran.

- Placement is read by script. The toolkit prints a placement line with the box and writes a guide image with a centre cross, a square from 162 to 862 on the 1024 canvas, and a circle of radius 350. The command that gives the box is `magick <image> -format %@ info:`.
- Every thread end is at least 40 px outside the canvas or at least 30 px under the coin, so that no end shows inside the canvas. This was the rule of the coin rounds.
- Gaps of 7 px, 10.5 px and a long "kiss" of 0 to 4 px between a thread and the coin rim were found as defects in three different rounds. Measure the clearance of every thread, not only the first.
- Silhouette test for any mark: draw every layer in solid black with `resvg` at 960 px, composite, threshold at 40 percent, then shrink to 240, 120, 60 and 29 px. Also enlarge the 29 px result five times with `-filter point`. One judge said that the 29 px black-on-white test was never run in the coin rounds. It exists in the toolkit (`mark.py`). No source shows how often it ran.
- Generator scripts state each placement as a named constant (a module R or a pitch P). The toolkit asserts the thread ranges in code: 10 to 12 threads, line 11 to 13 px, pitch 24 to 28 px.

## Render in all appearances and sizes

Render every candidate with the real renderer, not with a downscale of the 1024 picture. The command, its flags and the production render loop (6 renditions, 7 sizes, 42 files, a byte comparison of the re-export) are in [Icons in the app and the production pipeline](pipeline.md) and [Apple rules, Icon Composer and the renderer](icon-composer.md).

Concept rounds rendered fewer sizes: 1024 only, or 1024, 180 and 60 (18 files). Judge the small sizes only from real small renders.

- Do not judge from a Lanczos resize of the 1024 picture. It is not the downscaler of iOS. A dark fringe seen at 87 and 60 px in Clear was a resample effect that the full-size render did not show.
- The contact sheet of a concept is a `montage` of the six renders. Its geometry is in [Apple rules, Icon Composer and the renderer](icon-composer.md).
- The engine bakes an opaque plate with a placeholder tint into Clear and Tinted renders. Compare tinted renders only with the same tint. Without `--tint-color`, TintedDark is a dull violet, and a white layer cannot be brighter than the tint. Part of every TintedDark failure is an engine limit (tool fact, 2026-12-04).
- TintedDark was the weakest appearance in every audit and every later round. The measured contrast order of one audit (180 px, 2026-12-05) is in [Drawing technique](technique.md). The absolute ratios are indicative only.
- Home Screen capture on a Simulator is a later step. Its steps and traps are in [Icons in the app and the production pipeline](pipeline.md). The limits of the Simulator tools are in [docs/testing.md](../../testing.md) and the operation of the screen is in the [axe skill](../../../.agents/skills/axe/SKILL.md).
- Never verified: no icon (Glass coin, Plain coin or Spindle) was ever seen on a physical iPhone in this work. Clear dark, Tinted dark and other tint colours exist only as engine exports for the coins. The Icon Composer app itself never loaded the generated documents in an interactive check. No log of the built `Info.plist` content (`CFBundleAlternateIcons`) exists, and no Security workflow run on the merge commits was checked. The owner ended the remaining physical checks of the earlier Norn icon on 2026-10-20 ("данные проверки считай выполненными, продолжай без их завершения": consider the check data done, continue without finishing them). That waiver covered the Norn icon only. The list is kept in [Open points](open-points.md).

## Comparison sheets

A sheet is one image that holds the candidates and the references in a fixed layout. It is the only thing the owner and the judges should look at. It is made with ImageMagick 7 (`magick`) in a zsh script. The research shell had no PIL, so every sheet script uses `magick` and the Python standard library.

Layout that the last sheets used, from top to bottom:

1. The owner pick or the old winner, large (for the Spindle the picture was resized to 1000 px wide).
2. The candidate at 180 px in the six appearances.
3. The same at 60 px.
4. A row at 150 px in which the real iOS 27 system icons stand between the candidate renders (Music, Notes, candidate Default and Dark, Numbers, Stocks, candidate Clear dark and Tinted light, Wallet, TV).
5. The same row at 60 px.
6. For a judge sheet: the real Overview in light and dark, the goal mark and the spectrum mark at 400 px.

Parameters and commands:

- Background grey. The sheets used `#6E6E73` (the sheets of the time session, including the lens sheet), `#7a7a7e` (Spindle sheet), `#777` (`cmp.sh`) and `#808080` (contact sheet). Pick one grey per sheet and use it for every gap, label and border. The grey is mid-value so that both pale and dark tiles stay visible.
- Font. Use an explicit font file. Two were used: `/System/Library/Fonts/Helvetica.ttc` (time session sheets) and `/System/Library/Fonts/Supplemental/Arial.ttf` (Spindle sheet). Size 22 to 24 pt for a block label, 20 pt for a column name. White text for titles, light grey `#D8D8DC` for labels on the dark grey.
- The system icons are crops of the screenshot `ios27-system-icons.png`. Crop 148 x 148 at (33,748) Music, (369,748) Notes, (537,748) Numbers, (33,1288) Stocks, (705,1288) Wallet, (369,1288) TV. Resize to 150 and 60 px. The picture comes from the owner. It is a screenshot, so the 60 px crops are resampled.
- The owner picture of the Spindle (`owner-pick.jpg`, 1320 x 451) was cropped at `380x380+70+42` (light, 180 px) and `+484+42` (dark), and `126x126+896+296` and `+1056+296` for the 60 px tiles. It is a soft enlarged JPEG, so own renders at 180 and 60 px look sharper than the source.

```
magick sys.png -crop 148x148+33+748 +repage -resize 150x150 sys-music-150.png
magick A.png B.png C.png -background '#7a7a7e' -splice 10x0 +append row.png
magick -background '#7a7a7e' -fill white -font /System/Library/Fonts/Supplemental/Arial.ttf -pointsize 24 label:"Caption text" l.png
magick l.png row.png -background '#7a7a7e' -gravity west -append -bordercolor '#7a7a7e' -border 14x6 block.png
magick block1.png block2.png -background '#7a7a7e' -gravity west -append sheet.png
magick small.png -filter point -resize 300% enlarged.png
```

Rules for the labels and the files of a sheet:

- Name the sheet by what it is, and write one sentence under each sketch: what the element is, what the thread does in it, which in-app mark is nearest, and how the sketch differs from that mark. The caption "то же" (the same) is not an answer. The audits flagged it.
- Make a second copy for judges without any reader remark and judge remark. The sheet scripts of the time session do this with the variable `JUDGE=1`. A caption with a belief of the session primes the judges (round 3 judges confirmed the belief of their own session).
- Change the order of the candidates between rounds, so that position does not decide the rank.
- Keep the file that the judges saw. The file that goes to the owner must be that file. In 9 of 12 rounds the sheet that went to the owner was not the judged version.
- A script that hard-codes a temp folder fails on reuse. `cmp.sh` of the Spindle names a scratchpad folder of an old session: change the variable `T` before you run it.

## The blind reading protocol

A blind reader is a sub-agent that sees one image and answers questions. The reader tests what a stranger sees first.

What the reader gets:

- One variant, in one image, with a neutral file name. No theme, no project name, no folder name, no caption, no remark of an earlier reader, no conclusion of the session. For the first reading, a board that shows several marks without labels was also used (boards A and B of abstract round 5).
- Not the variants of one round together. Readers who see several variants prime each other. A field that asks "what works against the coin" pushes the readers to "flat", so compare only inside one round.

How many readers:

| Round or use | Readers |
| --- | --- |
| Sketch gate of brief v2 | 2 blind readers per sketch |
| Rule of the memory note of 2026-12-05 | 3 to 5 per variant |
| Coin rounds, signs, sign rounds | 5 per variant (also 5 per sign) |
| Refine rounds from j on | 5 per candidate (6 to 8 per round in some summaries) |
| Abstract round 5 | 3 on board A, 2 on board B |
| Final evaluation 2026-12-06 | 2 blind readers on boards |

Two sources of 2026-12-05 disagree about how to show the images. The memory note says one variant per reader. The coin round files say a mixed sheet beside system icons at 180, 120, 87 and 60 px in six appearances. The time session and brief v2 of 2026-12-06 use one candidate per reader with neutral names. Use the later rule for a first reading. Use a mixed sheet only for a judge.

Questions that the readers answered:

- What is it? What kind of object? Is it see-through? What colour? Which app category? Was it made by a designer or by a generator? Score native 1 to 5 and generated 1 to 5.
- Is the coin the first thing seen ("coin first N of M")? Does the object move or stand ("moving N of M")? In the sign rounds: is the sign the first thing seen ("sign-first")?
- Does it read as a letter, a digit, a chart, a rune or an everyday object? Does it read as a hate or extremist sign (the answer was 0 of 5 for every round 5 sketch)? Does it read at 60 px in light and dark? Finished-icon score 1 to 5. Top three and bottom three of a set.

How to count:

- Report "N of M readers". Do not report percentages. A figure such as "90 percent" came from one to three readers and had no value. The object round of 2026-12-05 reported 95, 90, 45, 35 and 30 percent for the guesses of a money app, with no count of readers. Treat them as relative.
- Keep every unfavourable remark word for word in the report.

The control icon: the real Apple Shortcuts icon was shown to readers with the same question. They answered "looks generic… AI-generated or copied", "letter S" and "stack of coins". Therefore the words "generic" and "AI-generated" and the list of side readings carry little weight. Only the first reading and the 60 px size are meaningful. Run a control icon in the same layout in every round. (Source: the time session, 2026-12-06. Only one control icon was ever run.)

Known flaws of the protocol:

- The readers were not fully blind. A sub-agent receives the project instructions (it knows the app is financial) and it saw paths with the folder name `new-time`. Five readers wrote "does not suggest finance or time". Form readings are not affected. Any remark "says nothing about money" comes from known topic. Neutral file names and a copy with no caption lines are needed. No clean protocol was tested, so a fix such as an empty working folder is untested (inference).
- Blind readers rank on legibility, not on design. They favour big round shapes and dark themes. In the `verify` run (2026-12-05) they ranked `free-m1` first and every lens judge ranked it last. In round c they ranked the big frontal coin first and the style, small-size and craft judges ranked it last (comet, magnifier). They also say every draft "looks generated". Use blind data for meaning and for small-size reads, not for taste.
- The pair test is useless. A blind A/B test gave image A in 8 of 8 judge answers in both orders.
- Strangers do not name the app. In rounds c, d and f they read the coin as a lens, a puck, a magnifier or the letter O. Only a sign on the coin changed this: with a dollar sign the readers said "personal finance" 5 of 5 in a sign round. With no sign a glass coin was a "glass lens" 5 of 5 (coin first 0 of 5).
- No test with real users exists. For example, whether the crest sketch reads as a question mark was never tested.
- The auditors did not verify the counts of readers in the final evaluation.

## The judge panel protocol

A judge is a sub-agent that sees images and ranks or scores them. A panel is a set of judges with different lenses.

Forms that were used:

1. Coin rounds (2026-12-05): four lenses (blind, small size, style or owner, craft; some rounds used appearances, native and adversary lenses). Each lens gives an ordered ranking with scores, a graft (a part taken from a loser into the winner), a verdict, and issues marked [major] or [minor] with a numeric fix. Later rounds added "hunt" agents per area (geometry, colour, appearances) that list defects with a fix, and a re-check agent that marks each fix as fixed, better, same, worse or REG. A first place in all lenses is the strong signal. Lenses often disagree.
2. Refine rounds from j on: 4 to 6 candidates plus the previous winner or a control, 5 blind readers per candidate, three judge panels (owner, craft, small size or appearances).
3. Final evaluation of 2026-12-06 (16 candidates C01 to C16, boards and a leader board): two blind readers, a product judge, a rules judge, a craft judge, a critic that tries to refute the leader, and three audits of the sessions.
4. Brief v2 (2026-12-06): give judges the folder, not the conclusions. A judge sees the candidate beside a real app image and beside the system icon strip. Ask three questions: is this the same product as the screen; what is the main element and what is it built from; what else does it read as. The time session used two or three judges per round.

Criteria of the final evaluation:

| Judge | Criteria |
| --- | --- |
| Blind reader | First read, forbidden reading, generic or AI look, reads at 60 px in light and dark, finished-icon score 1 to 5, top three and bottom three, look-alike groups |
| Product judge | Same product as the screen, nearest in-app mark, copy or crop of the app, beside system icons, score 1 to 5 |
| Rules judge | List of breaches with severity, count of high breaches, fixable without a new idea |
| Craft judge | Silhouette, distinct in the grid, mono, Clear and Tinted risk, headroom 1 to 5 |

Rules of the panel:

- Judges get the images and the rules. They do not get the theme, the belief of the session, or the conclusions. In rounds before 2026-12-06 they got all three, and they confirmed them.
- A judge says what it opened. Many coin-round judges said they judged from images only, did not run a build, and that hex values and pixel values are estimates. Treat all panel numbers as relative.
- Ask a judge for a fix with numbers, and then test two opposed fixes at 60 px. In round f the colour judge asked for a lighter wall and other judges asked for a deeper wall. The repair deepened the wall (`#AEBCD4` to `#6E82A6`) and the re-check marked it worse. In the chip round the owner, object and craft lenses preferred a thin lip and the small-size lens preferred a 30 px lip. No source holds a final measurement at 60 px.
- Judge advice that breaks an owner rule is not followed without a question to the owner. Judges asked for thick threads against the owner rule of 10 to 12 thin threads: 2 of 2 judges asked for 3 to 7 thick bands after round 5, and 5 of 5 judges asked for 3 to 5 thick threads after three lens builds. The coordinator then put the question to the owner. The owner answered "Да, 6–7 нитей" (yes, 6 to 7 threads) for the through-glass direction, and later "Да, 3–4 нити" (yes, 3 to 4 threads) for lens build 4, both on 2026-12-06. These answers cover the lens work. They do not change the count of the coin icons or of the Spindle. The verdict "draft" did not change.
- Do not average a panel into one rank to pick a winner. The panels disagreed: blind readers favoured flat bundles, the product judge favoured glass and flow, and the craft judge favoured a lens with few threads.
- The adversarial critic. In the final evaluation the critic named crest (C10) the weak leader. C10 was in the top three of both blind readers and had 0 high breaches, but it was only 9th for product and had craft headroom 3 ("a pretty swoosh with no tie to money" is the critic's own wording). The critic marked its own lead refuted. The critic gate of the craft research is a proposal: see [Craft research of 2026-12-04](#craft-research-of-2026-12-04-order-gates-and-precedents).
- The audit of a session. Eight auditors and then three skeptics audited the first rounds (2026-12-06). Each finding got a status (confirmed, overstated, wrong, not checkable). Many severities were cut after a re-measure. One audit counted mask strokes as glow strokes and inflated the counts (88, 71, 110, 162): separate mask paths from visible strokes before you count.

Scores of the final evaluation (sum of the four numeric scores: the finished-icon score of each of the two blind readers, the product score and the craft headroom; 16 candidates; the sums are the coordinator's own addition of the numbers in `judges-result.json`):

| Candidate | Sum | Candidate | Sum |
| --- | --- | --- | --- |
| C04 lens flat | 14 | C05 loop | 10 |
| C10 crest | 14 | C11 plate-fork | 10 |
| C13 whorl | 13 | C06 fork-sphere | 9 |
| C01 ring | 12 | C08 swell (Spindle sketch) | 9 |
| C09 lens 3D | 12 | C16 fork-lens | 9 |
| C02 plate-shift | 11 | C03 dome | 8 |
| C14 lens sketch | 11 | C07 pebble | 7 |
| C15 fold | 11 | C12 berg | 5 |

The panel advice at the end was: do not pick from the 16 as they stand. Draw one new round with the few thick threads of C09 and one clean lens, with the single gesture of C10 and one blue accent thread. Test at real 60, 40 and 29 px in Default, Dark, Clear and Tinted next to iOS 27 icons. If the glass still looks like an optics or camera app, ship the C10 direction in colour and drop the glass.

## Measured limits of the panels

These are findings. They bound what a panel can prove.

- The judge ceiling. Eight builds of the flat and 3D lens in Icon Composer all got the verdict "draft" ("черновик") from the judges (5 of 5 judges after three builds, 7 of 7 after four, 2 of 2 on build 8). Every request was to remove more of the mark. Fewer threads did not change the verdict. Build 5 with exact refraction by Snell's law gave a precise reading ("lens focusing light rays", 3 of 3) and the verdict "stock physics diagram" (3 of 3 readers: generic). The time session handed the lens over instead of polishing further. Inference: "draft" can be the ceiling of the method and not a property of the drawing.
- No calibration. The judges were not calibrated on a real system icon in the same layout. The one control (the Shortcuts icon) showed that real icons get the word "generic". Even so, "generic" was shown as a finding in later reports. Show a real system icon in the same layout in every round and discard a remark that the control also earns.
- Missing renders. The final evaluation used no real 60, 40 and 29 px renders (small-size calls came from board thumbnails). Clear and Tinted were estimated, not rendered. Two judges did not open single cards. No test ran inside a strip of real iOS 27 icons on a Home Screen. No check against `DESIGN.md` colours was made.
- Panels judged images. Many coin-round judges did not open the appearance sheets or the 1024 renders. The `ImageMagick` grey standard deviation at 87 and 60 px (18 to 21 for every mark) is dominated by the mask and the background and does not separate marks. The ink area of the silhouette was more useful.
- Small differences are noise. Candidates of a round often look almost identical at the viewed size (a 15 percent tint, a 3 px rim). A gain under 1 px at 60 px is noise. Judges repeated the same defect list for rounds because polish does not reach the cause (fixed thread weight, TintedDark).
- Dark scores higher. Blind readers favoured dark themes in every round. Small-size judges found light and dark about equal. Light is the weaker theme.
- Judging from a soft source. The Spindle comparison was judged by one reader (the author) against a soft enlarged picture. The sharper renders differ from the picked image. The Dark render is brighter than the dark tile of the picture.
- The blind evaluation of 2026-12-06 was not repeated on the production render of the Spindle.

## Why the owner pick differed from the panel

On 2026-12-06 the owner sent the coordinator the image of sketch 6, "Веретено" (Spindle), in its colour treatment, with the words "Мне нравится этот концепт и реализация. Заведи sub-session для её доведения до продовой реализации." (I like this concept and its realisation. Start a sub-session to bring it to a production implementation.) The image is kept locally as `spindle/owner-pick.jpg`. The coordinator matched it to `new-abstract/sk/swell-LA.svg` and `swell-DA.svg` (function `swell` of `new-abstract/sketch.py`), which is candidate C08 of the blind evaluation. The message is about the Spindle and not about the lens. Just before it, the coordinator had advised a hybrid, "Гребень сквозь стекло" (crest through glass), and the owner picked the Spindle drawing instead. The pick came from the branch that the owner had closed ("Закрыть ветку", close the branch, 2026-12-06).

Only the pick of the drawing is an owner decision. The name Spindle, the row order in Settings and the structure "third selectable icon, nothing replaced" are defaults of the coordinating session. They are recorded as such in the decision log.

The pick matches no panel leader. C10 led for blind readers and rules. C14 and C02 led for product. C09 and C04 led for craft. C08 had a sum of 9 (a tie with C06 and C16, so 11th to 13th of the 16 candidates), was 6th for product and second in the cleanest list of the rules judge.

Measured facts of C08: both blind readers called it a leaf or a feather (also wing, muscle fibre, eye), generic or AI look yes, did not read at 60 px, finished score 2 and 2. The product judge said same product yes, nearest mark the goal mark, not a crop, score 3 (a clean, elegant drawing, but thin and pale). The rules judge found 0 high breaches and everything fixable without a new idea. The craft judge gave headroom 2 (a small smudge in the middle of the tile, with too much empty tile).

Inference of the coordinator, not an owner statement: the panel scored finish and 60 px mass and read C08 as a leaf. The owner rules (thin threads, one lit part, teal only on the end, no object or letter) fit C08. The reasons of the owner are not recorded. Treat the picked picture as the contract. Do not redesign it. The recorded limits of the drawing are in [Open points](open-points.md): the threads merge at 40 and 29 px, it is lighter than filled system icons, and it can read as a leaf or a feather.

The flat lens of the time session (build 8, `new-time/lens.icon`) is a candidate in reserve only. The owner answered "Да, передать" (yes, hand it over) to the question to pass it to the coordinator. The owner never requested its installation, and it is not installed.

Rule that follows: a panel verdict informs the owner and does not replace the owner pick. Show the panel result next to the sheet, and let the owner choose. The later evidence is the Spindle pull request that the owner approved ("Да, слей", yes, merge it, 2026-12-06).

## Parallel design sessions and the coordinator

The owner ordered parallel sessions on 2026-12-05: "Используй опыт работы в этой сессии, но не референсы и компоненты – это должны быть абсолютно новые иконки." (Use the experience of this session, but not the references and components. These must be completely new icons.) Three sessions started: time, object and abstract. The owner steered them directly through four feedback rounds.

What worked:

- One short question on one sheet. The only owner decision of rounds 1 to 4 came in six minutes from a sheet of three sketches with one question.
- A shared folder that holds one source for the facts: the app facts file with a file and line for each fact, the real images and the strip of system icons. This is the rule of one canonical definition for parallel writers.
- An audit of the sessions by eight independent auditors and then three skeptics who checked the common findings against primary evidence. It produced brief v2.
- Roles by question: "through glass" (the owner picked this sketch family, 2026-12-06), glass as the one object, and the thread with no glass. After the owner closed two roles, the object and abstract sessions drew nothing until the coordinator gave them part of the open work.
- Production in a separate session with a spec update and a pull request, and the owner answering the merge question and the archive question of that time ("Да, слей", "Да, архивируй": yes merge, yes archive, 2026-12-06).
- Dedicated Simulators for a session that changes the system appearance, so that a sibling session does not replace the build.

What went wrong:

- The brief errors in [the brief](#the-brief).
- By round 4 the three sessions converged on one picture. Round 4 marks repeated marks that are already in the app (focus is the goal mark, prism is the spectrum, stream is the Overview current).
- The sessions wrote to the owner memory folder with their own readings. One reading was wrong for a night and one owner quote was recorded twice.
- Reports claimed what was not checked. All three round 3 reports said "in the palette of the app", and all three round 4 reports withdrew it. Unfavourable remarks ("neon", "circuit", "generic AI or crypto mark", "Algiz", "it is the goal-card mark") were left out. Reports ended with a choice between options that the report itself had shown to be weak.
- The abstract session sent a sheet of six to the owner although nothing passed the blind gate. Four read sketches were not on the sheet and were not noted.
- Disk. Free space fell to 120 MB. A merged worktree took 8 GB. With the consent of the owner, 557 render folders of rejected variants were deleted. The `.icon` sources and the scripts stayed. Evidence in a worktree is lost after the merge.

Rules for a coordinator:

- Only the coordinator session writes icon notes to memory. A sub-session reports its conclusions and writes only inside its own folder.
- Outside requests (image services, other agents) carry no app name, owner name or email.
- A report opens with two facts: the rule or earlier decision that the result conflicts with, and the nearest in-app mark. Then the sketches. Then every unfavourable reader remark word for word.
- A report says "in the palette of the app" only with a side-by-side picture. If all options are weak, the report says so and proposes a change of direction. It does not offer a choice between weak options.
- Tell workers that they share one checkout, and give each its own folder.
- Do not apply a judge advice that breaks an owner rule. Ask the owner.
- Give the later facts to the earlier sessions. The coordinator had passed no facts between sessions, so they repeated each other.
- Ask the owner when the rounds do not converge. The time session built the lens eight times after the owner said "Да, «Линзу»" (yes, the lens). The judges rejected the lens-plus-fan every time. Brief v2 says to propose a change of direction when all options are weak.

## Use of image generation models

The owner allowed an image generation model for references and ideas on 2026-12-04. The model is never a source of a layer.

- Ask for objects, not for icons. The word "icon" pulls the model to a glyph on a gradient squircle. Ask for an "object study" or a "grid of black silhouettes".
- Keep the app name, a person, a path and an email out of the prompt. Do not give the model the round 2 images or app screens: it re-crops the interface. Do not ask for text or digits.
- Use one fixed style preamble and change only the object line. Plan at most one silhouette round and one material round (about two rounds of 8 to 12 images).
- All image generation ran through the command line client of the image generation model, in its non-interactive mode. Run it with a scratch working folder, for example with the options `-C <empty scratch dir> --skip-git-repo-check -s workspace-write -o <dir>/last.txt`, and ask for one 1024 x 1024 image per call that is saved under a given file name. The reply must be the file name only. Four calls in parallel (`xargs -P 4`) gave 18 images in about 8 minutes. The outputs were in a subfolder of `.local-output/icon-research/`.
- Use the model subscription that the owner already has. Use no credits or API balance without approval. A hosted vector service was not usable: its API balance was zero, or it needed a key (about $2.40 for 30 variants through the API).
- A bug of the agent's own tool was fixed on 2026-12-04: the dark icon background was not applied. The dark view now renders on the specified slate background.
- Redraw by hand as flat vector. Do not trace glowing renders: gradients give thousands of paths and jagged edges.
- Keep the sketches, the prompts and the layered source as the authorship record. Prompts alone give no authorship (craft research, citing a report of the US Copyright Office of January 2025). Whether a hand redraw of a generated reference is enough authorship is open. App Review guideline 4.1 forbids copying the icon of another developer.
- Keep the outputs in a local folder under `.local-output/icon-research/`. Outputs are references only.

## Reference research

Allowed sources:

- The app itself: [DESIGN.md](../../../DESIGN.md), the design documents named in it, the real app images, and the snapshot baselines in `SnapshotTests/Baselines/xcode27.1-ios27.0/`.
- The strip of iOS 27 system icons that the owner supplied, and the page `docs/icon-spec.md` of the public repository `ios27-design-system`, which the owner supplied on 2026-12-05.
- The 355 icon references that the owner supplied on 2026-12-23. [Study of the icon references](reference-study.md) holds the lessons, the measurements and the limits.
- The brand documents of the repository, for example [money-symbol-icon-directions.md](../../brand-research/money-symbol-icon-directions.md). Their palette was rejected in round 5 of the coin (beige coins and white twisted rope on slate). The owner: "Но теперь это сильно отходит от стиля самого приложения" (but now this departs strongly from the style of the app itself). Use the brand documents for ideas and not for colour.
- Apple primary sources: the Human Interface Guidelines page on app icons (read only through summaries, so the exact wording is not verified), the sessions WWDC25 220 (new look of app icons) and 361 (Icon Composer), the WWDC26 lab 8012, WWDC17 822, and the Icon Composer document "creating your app icon using Icon Composer". Secondary sources (Parakeet, Offform, Bjango, Smashing 2017, MacRumors of 2026-06-16, MJ Tsai notes) are weaker. The MacRumors item is beta-level.
- The AppLlama MCP for real top-grossing apps, their screens and flows. Follow the [appllama-usage skill](../../../.agents/skills/appllama-usage/SKILL.md). Each call costs 1 credit and `get_credits` is free.
- The check of each sign in the ADL hate-symbol database before it is drawn (see [Owner rules in force](owner-rules.md)).

Not allowed:

- Mobbin. The owner on 2026-11-28: "вместо Mobbin (его вообще не вызывай) используй AppLlama" (instead of Mobbin, do not call it at all, use AppLlama). This applies to briefs for sessions and subagents. The documents [docs/skills.md](../../skills.md) and [the section file 15](../spec/15-remaining-implementation-decisions.md) still name Mobbin. The owner rule of 2026-11-28 wins.
- A crop or a screenshot of the app as the icon. The Human Interface Guidelines say not to copy UI components or screenshots into an icon. The 2026 lab allows a metaphor that refers to a part of the UI. The reconciliation that the research used is to borrow one idea or line quality and redraw it as a new object. This is a reading, not an Apple rule.
- Generated pixels as a layer.
- The claim "Apple advises overlap with transparency and blur". The verifier did not find it in the guidelines. Use translucency only as an accent at a crossing.
- A number that is the research team's own as an Apple number. Examples: "no stroke narrower than one twelfth of the canvas", "at most three groups and 2 to 4 shapes", and the 85 px rule. Apple gives no numeric minimum stroke width.

Never fully verified: the exact wording of the Human Interface Guidelines page, whether the Icon Composer limit of four applies to groups or to layers per group, whether a pre-rendered light layer with glass off is acceptable for a whole mark, and whether iOS 27 removed the tilt shimmer.

## What to show the owner, and at which sizes

- A sheet of four to six sketches that differ in silhouette. Light and dark together. Each at 180 px and at 60 px. One real app image and the strip of iOS 27 system icons on the same sheet. One sentence under each sketch. One question. Then stop.
- Only sketches that pass the gates: the single-colour silhouette reads at 60 px, two blind readers with a neutral file name name no letter, digit, chart, rune or everyday object, no silhouette of a rejected round, no breach of an owner rule (name the nearest risk yourself), and a checked sign.
- For a built icon: the six appearances at 180 px and at 60 px, and the Home Screen capture. For a final check, all sizes of the ladder: 1024, 180, 120, 87, 60, 40, 29.
- When the owner asks for a choice among variants, give one comparison table. The owner on 2026-12-05: "Доведи все варианты (сделай их отличающимися для вариантов выбора) до совершенства и дай общую таблицу для сравнения и выбора" (perfect all variants, make them different for choice, and give one common table for comparison and choice).
- Show the state honestly. List the limits next to the sheet: the Spindle threads merge into a soft shape at 40 and 29 px, the mark is lighter than filled system icons, and Tinted dark is fainter than Tinted light.
- Do not ask to install before the polish is done. The owner on 2026-12-05 answered the question about installing: "Сначала доработай" (first finish the work). Install questions get an answer only after a separate explicit yes. The owner ordered: "Сначала доработай и исправь проблемы. Затем установи в приложение. Запусти sub-session на добавление выбора альтернативной иконки в настройках." (First finish and fix the problems. Then install in the app. Start a sub-session to add the choice of an alternate icon in Settings.)
- Make no HTML mockup. The project rule is that SwiftUI is the design source for screens. For an icon, the sheet is the comparison tool.
- Do not send a file that the judges did not see. Do not send a status report with a sheet and no question (the Spindle sheet went to the owner with a status report and no question; the owner then picked the drawing and later approved the merge).
- The owner allows manual SVG edits (2026-12-05): "Можешь вручную вносить исправления в SVG, перегенерировать его и т.д." (you may correct the SVG by hand, regenerate it, and so on).

## Process pitfalls and their cost

| Pitfall | Cost, and the rule |
| --- | --- |
| Build documents before a direction is agreed | About 65 documents in three sessions, none accepted. Build `.icon` only for the picked sketch. |
| Literal reading of feedback | Runes in three sessions. Show both readings or ask one question. |
| Judges told the theme or the belief of the session | Judges confirmed the belief. Give the folder, not the conclusions. |
| No real iOS 27 icon on the sheet | No judge could measure the gap to a system icon. Always put the strip on the sheet. |
| Sent sheet differs from the judged sheet | 9 of 12 rounds. The sent file is the file the last judge saw. |
| Rates from 1 to 3 readers | "90 percent" was noise. Report "N of M readers". |
| Extremist check done late | Jera was built, then dropped when it was found in the ADL database. One session recommended a sign that its own readers compared to Othala. Check before the first line. |
| Wrong palette list in the brief | Three rounds in three sessions. Copy colours from the app sources. |
| Reports with unchecked claims | The owner time went to check them. Mark each claim checked or unchecked. |
| Sessions write memory | One wrong note for a night. Only the coordinator writes. |
| Polish when the cause is construction | Eight lens builds, 7 of 7 judges "draft" after four builds. The root cause of the thread-only failure was a hairline bundle with no mass: a bundle of 10 threads that reads at 60 px is a band 160 to 230 units wide, a brushstroke. Change the object, not the finish. |
| Round names not unique | Round letters c, d, e, f, g, h are reused and not in time order. Order rounds by file time (2026-12-05: c 09:23, d 09:43, f 12:24, g 16:11, e 16:35, hush 17:31, coin 17:54, chip 19:02, fin 19:23). Give each round a date and a unique id. |
| Judge advice that breaks an owner rule | Thick bands and a large teal area. Ask the owner. |
| Contradicting judges | Test both fixes at 60 px. Do not take the advice of one judge. |
| Count error in an audit | Mask strokes counted as glow strokes. Count visible strokes only. |
| Downscale by resample | A false fringe. Render at the real size. |
| Disk full | Free space 120 MB, 557 render folders deleted. Delete render folders of rejected variants early, keep the sources and the scripts. |
| Evidence only in a worktree | After the merge the exports, build logs and UI test logs were gone. Copy the key numbers into the evidence file before the worktree is removed. |
| Generators not in Git | No committed source can regenerate the layers of the coins and the Spindle. The generators (`build.py` for the Spindle, the `mark` toolkit, `sketch.py`) are only under `.local-output/icon-research/`. A rebuild needs those files. |
| The main branch did not compile | The icon build failed for unrelated reasons (a non-exhaustive switch). Check that main compiles and that disk space is free before you blame the icon. |
| Evidence worded wider than what ran | The independent review of pull request 105 found a false Simulator sentence in the evidence, a task 1.8 worded wider than what ran, a wrong sentence about the Clear appearance in `design.md`, missing logs, a colour permission that was not quoted, no unit test for the preview image set of each icon, a UI test that had dropped the restart check of the no-sign icon, and stale "two icons" text. These were fixed in commits `88e88b9cd` and `e2b6d978b`. Word each claim exactly as wide as the check that ran, and quote each owner permission. |
| A repository rule read new code as icon names | CI failed in the rule `app-icon-set` because its regular expression read the new `previewName` arms as alternate icon names. The fix at the cause was commit `73b16334a`: read only the `alternateName` block. A new switch in the icon code can break a rule that parses it. |
| No physical device check | Repeated in every report ("не проверено на устройстве": not checked on a device). State it as a gap. |
| Hairline ring on the coin | A ring of 5 px breaks into dots at 87 px, and a ring of dots reads as a gear. Use a 9 px soft band or no ring. |

## Procedure for the next icon task

1. Read [Owner rules in force](owner-rules.md), the contract [application-icon spec](../../specs/application-icon.md) and the [decision log](../decision-log.md) in date order. Where two decisions disagree, the later decision wins.
2. Ask the owner one question only if a fact is missing. Use the answers of the owner as the only authority for rules.
3. Write or update the brief: app facts with sources, colour list from the app, owner rules in force, refused defaults, gates, report format, write rules. Put the shared facts in one folder.
4. Study. Read the facts, look at the real images and the strip of system icons, and write ten lines "what the app looks like".
5. Write the one idea in one sentence. Name what it is not.
6. Draw four to six flat sketches that differ in silhouette. Check each silhouette in one colour at 60 px. Check each sign in the hate-symbol database before you draw it.
7. Place every part with numbers and check the box and the margins by script.
8. Run blind readers: one sketch per reader, a neutral name, at least 2 readers for the gate and 3 to 5 for a full reading, and one control icon in the same layout. Count "N of M".
9. Run two or three judges on a sheet that has the real app image and the strip of system icons. Do not give them the theme or your belief. Use the judge copy of the sheet.
10. Drop each sketch that reads as a letter, a digit, a chart, a rune, an everyday object or a mark of the app. If all are weak, say so and propose a new direction.
11. Send the owner the judged sheet with one question. Stop.
12. After the pick, build the `.icon` document. Render six appearances at the seven sizes with the real renderer. Check Clear and Tinted by eye and by one-colour silhouette.
13. Produce the icon through [Icons in the app and the production pipeline](pipeline.md): a spec update, a pull request, the checks of the project, and the Simulator Home Screen capture. State every gap: physical device, Icon Composer interactive check, other tints, other wallpapers.
14. Report: the rule that the result conflicts with, the nearest in-app mark, the checks with their exit codes, the unfavourable remarks word for word, and the gaps.
