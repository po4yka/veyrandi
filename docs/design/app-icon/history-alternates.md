# Exploration of the alternate icons

This file records how the alternate icons were explored on 2026-12-05 and 2026-12-06, and how Spindle was built. The Glass coin and the Plain coin come from a separate line of work: see [History of the primary icon](history-primary.md). Rules that come from this work are in [Owner rules in force](owner-rules.md) and [Drawing technique](technique.md). The protocols of the readers and the judges are in [Working method](method.md). The catalogue of false readings is in [Catalogue of readings and rejected ideas](readings.md). Open questions are in [Open points](open-points.md).

Each statement has one of four kinds. An owner decision is quoted in Russian with an English gloss and a date. A measured finding comes from a panel or an audit and has its numbers. A tool fact comes from a command or a file. An inference belongs to the coordinator and carries the word "inference". A panel verdict is never an owner decision.

Order the events by date and by the order of the rounds. Clock times in the text are file times. They are local time (UTC+4) and the chat times are UTC (inference of the coordinator). Do not build an argument on a clock time.

Research files are local and can be absent. They are under `.local-output/icon-research` and outside Git. The folders are `new-time`, `new-object`, `new-abstract`, `shared`, `spindle`, `mark` and `lumen`. The generator scripts are not in the repository.

## Frame of the exploration

### Three parallel directions

The coordinator started three role sessions with one brief. The direction "time" drew marks for the idea of time. The direction "object" drew one everyday or Norse object. The direction "abstract" drew a mark with no depicted object. Each session wrote its own `ideas.md`, built sketches and Icon Composer documents, and used blind readers and judges. The exact text of the first brief is not in the items that this section uses. Only the facts of brief v2 (2026-12-06) are known.

The brief v2 facts about the app are these:

- The page is `#F1F2F6` in light and `#07090D` in dark.
- There is one accent, Slate: `#3D5E7A` in light and `#92B6D5` in dark.
- Strong colour exists only as light: the glow behind the page, the lit part of a thread, azure `#2F6BE6` (light) and `#2F7BFF` (dark), and teal at the end of a thread.
- A thread is 1.4 pt thick, and the Overview shows about 24 threads.
- The app has no bevel, no facet, no hard shadow and no painted 3D body.
- Liquid Glass is only for controls.
- Nothing Norse shows in the product UI. The theme lives in the name.

The brief rules in force on 2026-12-06 were: no flat generic glyph, no AI look, no crop of an app screen, no bright or acid palette, high SVG quality, 10 to 12 thin threads in a bundle and never one thick tube, no ring of dots, bead, tooth or notch, no digit, no stair-stepped or ruler-straight thread, muted colours, closeness to iOS 27 system icons, no mint or green, not a tablet, sticker or chip, every variant in light and dark together, and no sign with extremist use. Brief v2 added the thread rules for a sketch: no start on one vertical line, ends of different length that fade, at most one lit part, a head no wider than a few thread widths, and "nothing cut by the tile edge". The last rule is a rule of the coordinator for new alternate icons. It is not an owner statement (see [Conflicts between sources](#conflicts-between-sources)).

The first brief had a colour error. It listed azure `#2F7BFF`, violet `#6B4BFF`, sky `#1E9BD8` and lavender as app colours. These are aurora stops and lit-thread colours. The mark colour in the app is Slate (ink `#1B2025` light and `#E8F0F6` dark). Rounds 1 to 3 of all three sessions used the wrong list. Violet was the mismatch (measured finding of the round 4 check against the app screens and `docs/design/color-tokens.json`).

### Owner answers of 2026-12-06

The owner answered five questions on 2026-12-06 (brief v2 section 3). [Owner rules in force](owner-rules.md) is the one home of the verbatim words and their effect on each rule. In short:

| Question | Owner words | Gloss | Effect on this work |
| --- | --- | --- | --- |
| Is a Norse sign needed, or is the meaning enough? | "Можно использовать и то и другое – строги правил нет" | Both may be used, there are no strict rules. | A Norse sign is permitted, not required. The line "use no rune unless the owner asks" of brief v2 is superseded. The check for extremist use stays. |
| Does the removal of mint and green apply to the lit end of a thread? | "нет, для конца нити разрешено" | No, it is allowed for the end of a thread. | Teal is allowed on the end of a lit thread. Mint and green stay removed elsewhere. |
| How close to the goal mark and the spectrum may the mark be? | "Пока это корректно и не AI-generated выглядит" | As long as it is correct and does not look AI-generated. | Nearness is allowed. A crop of an app screen stays forbidden. |
| Slate ink with one lit accent, or aurora colours? | "Можно использовать разные варианты" | Different variants may be used. | Both are allowed. |
| Must an alternate icon show a link to money? | "Не обязательно для альтернативных иконок" | Not required for alternate icons. | The answer does not cover the primary icon. |

A sixth answer came later that day for the through-glass direction only: "Да, 6–7 нитей" (yes, 6 to 7 threads). See [Round 6](#round-6-six-thicker-threads-2026-12-06).

The panel advice sometimes broke an owner rule (thicker threads, a big teal area). The audits stated that the sessions must not follow such advice without asking the owner.

### Method that the three sessions used

- A blind reader sees one candidate with a neutral file name and no theme. The reader gives a first reading and a guess of the app type. The protocol is in [Working method](method.md). The sessions used 1 to 5 readers for each variant (3 to 5 is the target that the earlier coin tests set).
- A judge sees a sheet with the candidate beside real app screens and a strip of real iOS 27 system icons. The sessions used two or three judges, changed the order of candidates between rounds, and asked for a ranking and a verdict for each size.
- The sketch gate was: the one-colour silhouette reads at 60 px, and two blind readers name no letter, digit, chart, rune or everyday object. An author dropped a mark before the readers when the author saw a bad reading (ball with stripes, sail, drop, knot, an order sketch with an X).
- The rule after round 4 was: show a sheet of 4 to 6 sketches that differ in silhouette. Show light and dark, 180 px and 60 px, beside a real app image and the iOS 27 strip. Ask the owner one question. Build an `.icon` document only for the sketch that the owner picks. Reason: the three sessions built about 65 Icon Composer documents in rounds 1 to 4 and the owner accepted none. The one owner decision came in six minutes from a sheet of three sketches with one question (source: the memory note of the process pitfalls; it gives no further detail).
- A mark that the owner did not ask for, and that repeated an in-app mark, was a failure of round 4: focus equalled the goal mark, prism equalled the spectrum, stream equalled the Overview current.
- The owner feedback was applied in the smallest literal way. "Not Scandinavian" became runes in all three sessions. "Integrate threads" became runes redrawn with strokes. The rule that followed: show both readings when one feedback line has two readings, or ask one question.

Limits of the method (audit finding of 2026-12-06):

- The blind readers were not fully blind. A reader received the project instructions and knew that the app is financial. Some readers saw folder names such as `new-time`. Five readers wrote "does not suggest finance or time". Form readings stay valid. Any remark that a mark says nothing about money comes from the known topic.
- Judges were told the theme or the belief of the session. None saw a real iOS 27 system icon in the first rounds.
- A control test gave Apple's real Shortcuts icon to the same readers. They answered "looks generic… AI-generated or copied", "letter S" and "stack of coins". The words "generic" and "AI-generated" and the list of side readings therefore carry little weight. Only the first reading and the 60 px size are meaningful.
- Percentages came from 1 to 3 readers. Report "N of M readers".
- The blind A/B pair test of the coin rounds was useless: 8 of 8 judges chose image A in both orders (see [History of the primary icon](history-primary.md)). The three sessions did not repeat it.
- The sheet that went to the owner was not the judged version in 9 of 12 rounds. The sent file must be the file that the last judge saw.
- Readers who see several variants prime each other. Compare variants only inside one round. This finding comes from the coin tests and also holds here.

## Direction time

The time direction had seven rounds. From round 4 it was the "through glass" role. This section lists the rounds in order.

### Round 1: obvious objects (2026-12-05)

The round built sunbars, fanlight (a fanlight window as a day gauge), sweep (a clock hand with a glass slice) and shell (a nautilus shell). It dropped before drawing: candles, pendulum, sprout (green is banned), tally marks (digits are banned) and month grid. The judges and blind numbers of this round are not recorded. Only the owner reaction is.

Owner decision (2026-12-05): "слишком очевидные предметы, при том не относящиеся к скандинавской тематике приложения" (the objects are too obvious, and they do not relate to the Scandinavian theme of the app). The rule that followed: one everyday word must not name the mark, and the meaning opens to a person who knows the app name.

### Round 2: Norse signs (2026-12-05)

The round built Dagaz, Fehu, sunstone, Jera, Draupnir and norns drafts. Rune safety applies to every Norse round (see [Rune screening for extremist use](#rune-screening-for-extremist-use)). Ideas that the session dropped or set aside before it drew them: Primstav (the cuts read as teeth), Jörmungandr (a Viking cliche with no money), the web of wirð (a field of lines, near the banned threads), amber (gold and beige are banned), the well of Urd (a circle with a dark centre reads as a lens) and Sol and Mani (two discs). The measured results of the judges and readers:

| Candidate | Norse link | Reading of the blind readers | Verdict |
| --- | --- | --- | --- |
| Dagaz | 6 to 8 of 10 | A lying hourglass (banned subject), letter H or M | Ranked first by the judges, but the subject is banned. |
| Fehu | 8 of 10 | Named as Fehu or Ansuz, then letter F or P, a branch, a Wi-Fi antenna | Ranked second. Only 5 of 10 after round 3 changes (sharper corners, fewer threads). |
| Sunstone | 1 to 2 of 10 without the story | Glass tile or map | Best material, ranked third. No culture reads in it. |
| Jera | not scored | Code brackets, Sowilo | Dropped: it is in the ADL hate-symbol database. |

Owner decision (2026-12-05): "ты отходишь от минималистичного дизайна и цветовой гаммы приложения. Отдельно изучи концепцию нитей в приложении и продумай интеграцию их в построение элемента иконки" (you move away from the minimal design and the colour range of the app. Study the thread concept of the app on its own and plan how to build it into the icon element). The same words were the verdict on the abstract direction round 2 and on the faceted glass runes in periwinkle. They started the thread rounds. No facet, bevel or new material may appear.

### Round 3: threads as material (2026-12-05)

The round drew `t-fehu` and `t-dagaz`. The rune stayed the main idea and the threads were only hatching. The colour came from the aurora (violet neon). Blind readers saw optical fibre, neon and a circuit board. The Norse link was 1 to 2 of 10 for the rounded version.

Owner decision (2026-12-05, after round 3): "ты просто использовал нити как материал для той же иконки, это неправильный подход. Также обрати внимание на дизайн приложения и его цветовую гамму, иконки ей не соответствуют" (you only used threads as material for the same icon, this is the wrong approach. Also look at the design of the app and its colour range, the icons do not match it).

Lesson: a thread in the app is a data mark. It is a unit of money through time. It is not a stroke style. A known sign hatched with threads is wrong. The thread behaviour is: lower threads (money that came and went) fade on the way, upper threads (the surplus) detach and keep burning, and in a deficit they descend into the stream. Glass acts on the bundle: a prism divides it by category and a lens gathers it to the goal point. A bundle on a bare page reads as a grating, so a soft body must lie under each group. The source documents of these facts are `docs/design/overview-visual-foundation.md`, `docs/design/decision-log.md`, `docs/design/lumen-elements-plan.md` and `LumenThreadPaint.swift`.

### Round 4: flow sketches (2026-12-06)

The sketches were `f-through`, `f-gather` and `f-turn`. Glass is the main element and the threads show what it does. The knot sketch (a bundle that loops) read as the digit 6 or a snail, and the author dropped it. `f-turn` risked the letter V or a tick. The session read the real app screens (baseline snapshots, `docs/design/color-tokens.json`) and found that the app is paper and ink with the accent Slate, not violet. The session wrote the light page as `#E7E8EC`. The token is `#F1F2F6`, so use the token. The owner answered the session question "«Сквозь стекло» или «Поворот»?" (Through the glass, or Turn?) with "Сквозь стекло" (Through the glass), that is `f-through`. Brief v2 records this answer as F4.

### Round 5: glass sketches (2026-12-06)

The script `glass.py` made 10 candidates. Six went to readers and four went on the sheet (Подъём, Пластина, Клин, Развилка). Blind readings: 8 of 9 named wind or speed. The prism wedge read as a Pink Floyd cover. The vertical capsule read as a pill or a microphone (2 of 2). An arch of threads read as a rainbow or a radar. Nobody saw money. Reading rule (finding): a bundle that turns in glass reads as refraction, and a bundle that spreads reads as wind.

The judges on the sheet: 4 of 4 said that threads at 60 px merge into a grey spot. System icons have one large form and a colour field. The pale tile is the weakest and only the dark versions hold. A second pair (2 of 2) said "change direction". Both wanted 3 to 7 thick bands in place of hairlines, and the form of the goal mark. This advice conflicted with the owner rule of 10 to 12 thin threads. The control icon of Apple's Shortcuts is described in [Method that the three sessions used](#method-that-the-three-sessions-used).

### Round 6: six thicker threads (2026-12-06)

Owner decision (2026-12-06): "Да, 6–7 потолще" (yes, 6 to 7, thicker). The same answer is also recorded as "Да, 6–7 нитей". The script `glass6.py` drew 6 threads of weight 34 on the 1024 canvas, a bundle of about 340, a teal lit end, and fields L (pale), D (dark), S (Slate), A (aurora) and M (one colour). The other thread rules stayed: one shared slow bend, nothing ruler-straight, no start on one vertical, no bead, at most one lit part. The rule is in brief v2 section 3 and applies to the through-glass direction only.

Eleven blind reads (`blind/s22` to `s29`):

- Lens: 4 of 4 said "light or data streams focused by an optical lens". Also 4 of 4 said generic or AI. At 60 px it turned to noise, mush or smear.
- Rise (a ball that turns a bundle upward): 3 of 3 said wind or speed.
- Fork: first a planet or glass ball with speed lines, then a magnifier over data after the sharp-start second pass.
- Plate: wind or airflow past a pane, also an italic I, a phone seen edge-on and a comb.

Two judges on `j6.png` ranked the Lens on the plain dark field first. On the Slate field the threads turn white and lose the blue-to-green colour. On the aurora field the violet glow is not in the app and looks like the Shortcuts icon. On the pale field thin threads wash out. The judges said that sketches 2 and 4 read as planets and that sketch 3 reads as a plus sign. The Slate and aurora fields were removed after this round.

The needle-start test (`s30` to `s32`) gave "wind, air or data streams" and "glass ball moving fast with speed lines". A thin, fading or pointed thread start on the left reads as a motion trail. The starts went back to round and crisp.

### Round 7: Lens, Fork, Plate (2026-12-06)

The script `glass7.py` changed the drawing after the judge remarks. A thread became a filled tapered shape, width 22 at the entry and 38 where lit. A veil in the glass tint lay over the threads, and the image inside the rim moved so that each thread breaks at the edge ("draped over it"). The rim became thicker and brighter with an inner light line. The fields were L (pale), D (dark) and M (one colour).

The two judges ranked 1,5,3,2,4 and 1,5,2,3,4 (Lens on dark first). Both said "develop 1" and "not good enough to finish as it stands". The Lens faults were: it reads as an eye or a leaf with wind lines, thin left threads dissolve into "a blob with a teal tail", the glass is a low-contrast grey mass, and the bundle crowds the top right. The judges asked to pull the left tail into the safe zone, to tint the pale tile blue-grey and to use 4 or 5 threads. A Fork in a lens read as a lens (2 of 2). A fork in a ball read as a coin or a ball. A round-start lens read as a lens in 8 of 8 readings, while ball bodies read as a flying ball, a coin or a planet whatever the threads do. A coin is a rejected subject.

### Lens builds 1 to 8 (Icon Composer, 2026-12-06)

After round 7 the owner said "Да, «Линзу»" (yes, the Lens) and the session built `lens.icon`. The document has four groups, top to bottom: `rim` (a flat ring, stroke 24 to 30), `seen` (threads inside the glass with a glass-tint veil, clipped to the lens path), `lens` (the glass body with Liquid Glass on and shadow 0.3) and `threads` (the bundle outside the glass, masked by the lens shape). Each layer has a light, a dark and a one-colour (M) drawing. The `build.py` function `write_doc` writes `icon.json`: per group three SVG assets L, D and M with opacity specializations, glass false for M, shadow neutral or none, translucency off, specular false and platform squares iOS. Layer files are named `NN-name-L.svg`.

| Build | What changed | Reading of the readers | Verdict of the judges |
| --- | --- | --- | --- |
| 1 | Semi-transparent thread ends made dots in Clear and Tinted. Fix: one contour for each thread. | 3 of 3 "light or data streams through a lens" | 5 of 5 judges across builds 1 to 3 said "draft". |
| 2 | A heavy gradient rim read as chrome with a double edge (2 of 2). | same | same |
| 3 | One flat rim, lighter incoming threads. | 3 of 3 lens; 3 of 3 generic or AI | The light version does not hold at 60 px (2 of 2). ClearLight, ClearDark and TintedDark fail. Dark holds. 5 of 5 ask for 3 to 5 thick threads (4 of 5 say 3 to 4). 2 of 2 suggest the app ribbon in place of the lens, which is close to the owner ban on a crop of an app screen. |
| 4 | Owner "Да, 3–4 нити" (yes, 3 to 4 threads). Four threads of width 46 to 66 with gaps, rim of one line of 30, solid lens in white layers with the threads cut out. | 2 of 2 lens, 2 of 2 generic | 2 of 2 draft. Light fails at 60 px. TintedDark fails. They ask for 2 to 3 threads and a filled lens or none. After four builds 7 of 7 judges said "draft". The six-thread build stays in `lens_icon6.py`. |
| 5 | Owner "Продолжай улучшать линзу и её качество, добавь также корректное физическое преломление" (keep improving the Lens and its quality, and add correct physical refraction). A biconvex section of two circle arcs (R=474), glass n=1.7, each thread a ray with the vector Snell law at both faces (an assert checks sin(i)n1 = sin(t)n2). The rays meet the axis at x=810 to 911 (spherical aberration, not tuned). | 3 of 3 "lens focusing light rays", 3 of 3 generic ("stock physics diagram", "textbook ray diagram") | 2 of 2 draft: "a diagram, not a crafted object", "no depth or material finish". TintedDark and ClearLight fail. |
| 6 | Owner "Да, объёмную" (yes, the 3D one). The lens is the intersection of two spheres (RX 150, RY 330, R 438, n 1.7), orthographic camera, yaw 12 deg, pitch 8 deg. The outline is the convex hull of the projected surface and the rim is an exact ellipse. Newton iteration finds the thread parts in the glass. | 3 of 3 "lens focusing light", no more speed lines, 3 of 3 generic | 2 of 2 draft. Default and Dark pass. Light is weak at 60 px. ClearLight and TintedDark fail. |
| 7 | Owner "Ещё править" (keep editing). Three threads of 50 to 60 (inside the allowed 3 to 4), wider dark rim on the light tile, white-layer lens with a 15 px gap around each thread through a mask 30 wider. | 2 of 2 "lens focuses light rays", 2 of 2 generic or AI | 2 of 2 draft. Default and Dark pass. Light does not hold at 60 px. ClearLight, ClearDark and TintedDark fail. The judge requests are only deletions: remove the lens or flatten it, drop the rim, use 1 to 2 threads or many thin ones like the app. |
| 8 | Owner "давай возвращаться к плоскому варианту" (let us go back to the flat variant). Flat section lens, four threads, dark lens edge on the light tile (rim 24, `#27457F`), 8 px gap around the threads in the white layers. The count of four threads did not change. | The readers did not read this build. | 2 of 2 draft. Default and Dark pass. Light does not hold at 60 px. The 8 px gap is invisible at 60 px. ClearLight, ClearDark, TintedLight and TintedDark fail. They want three thicker threads. |

Tool facts of the 3D build: at a yaw of 30 deg and more, total internal reflection (critical angle 36 deg at n 1.7) hides the far side, and the entry threads looked like speed lines. The fix was a small yaw with the threads on the near side. The dense flint n=1.7 was chosen because crown glass (n 1.52) puts the focus outside the tile. Accuracy of the physics did not add craft. Straight rays after the glass also conflict with the rule that nothing is ruler-straight.

Rendering facts of the lens builds: TintedDark that `ictool` renders without `--tint-color` is a dull violet, and a white layer cannot be brighter than the tint colour. Some TintedDark failures are therefore limits of the engine. Compare tinted renders only on the same tint. The exact test with `--tint-color` was not run. A flat rim in one colour works: `#27457F` at 24 px on the pale tile and `#CFE2F5` on the dark tile. A glass body drawn as an outline dissolves on the pale tile, so draw it as a coloured mass (azure tint `#2F6BE6` light and `#92B6D5` dark). In the one-colour layers the lens is a light mass with fill-opacity 0.62 and a gap mask around the threads, and the outside threads must be weaker than the lens.

Handover. Owner decision (2026-12-06): "Да, передать" (yes, hand it over), the answer to the question "Передать плоскую «Линзу» координатору как кандидата в альтернативные иконки?" (hand the flat Lens to the coordinator as a candidate for an alternate icon?). The flat lens (`lens.icon`, `lens_icon.py`, `sheets/lens-build8.png` in `new-time`) went to the coordinator. It is a candidate in reserve only. The owner never asked for it and nothing was installed or committed. The judges called it a draft in every pass. It is not the concept that the owner picked (see [The owner pick of Spindle](#the-owner-pick-of-spindle-2026-12-06)).

Eight builds gave the same verdict "draft", and the request was always to remove more of the mark. The judges were not calibrated on a real system icon in the same layout. Inference: "draft" can be the ceiling of the method and not a measure of the Lens. Further tweaks changed details, not verdicts. The session did not polish the build further.

Scripts of the time session: `build.py` (round 1 documents and render helpers), `drafts.py`, `norse.py`, `threads.py`, `flow.py`, `glass.py`, `glass6.py`, `glass7.py` (sketches through `rsvg-convert`), `lens_icon*.py` (`_3d.py` for the volume build), `sheet*.sh`, `view*.sh` and `compare.sh`.

## Direction object

### Round 1: stock objects (2026-12-05)

The session built a clasp purse, a receipt, a money jar, a counting frame and an account book. The blind readers named a money app in this share of guesses: purse 95%, receipt 90%, jar 45%, counting frame 35%, account book 30%. The judges ranked jar, purse, receipt. The session kept those three. It discarded the pouch with a drawstring (stock emoji), a bank card (Apple Wallet), a key (password manager), scales (law), a safe dial (gear) and a tape roll (toilet paper). Judge-driven fixes: the jar holds notes of frosted paper in place of a pool of light (a single glowing pool in glass reads as a potion), the receipt lost its top curl (it read as a scroll) and got a second slip behind it, and the purse body became more translucent with shorter gathers.

Owner decision (2026-12-05): the same words as in the time round 1 ("слишком очевидные предметы, при том не относящиеся к скандинавской тематике приложения"). The objects are too obvious and do not relate to the Scandinavian theme. The new rule: the link to money must come from what the object was for, not from a stock money sign. The Norse object round took skid (a carved slat), baugr (an arm ring), vaxtafla (a wax tablet) and the sunstone.

### Round 2: Norse objects (2026-12-05)

The session built baugr, skid and the tablet. Each carried the runes ᛅᚢᚦ (auð, wealth) with the last rune in a muted azure accent and no glow. Blind readers guessed a finance app for 35% of the arm ring, 35% of the slat (through a price tag) and 0% of the tablet (a language or notes app). Each read as Norse from the runes. The judges ranked in two rounds of three: arm ring 2,1,2 then 1,1,2; slat 1,2,1 then 2,3,1; tablet 3,3,3 then 3,2,3.

Remaining faults: no Norse object showed a link to money without its story. The slat read as a luggage tag or key fob. The arm ring read as a cup or a can at 60 px with a flat ellipse inside. The tablet read as a notebook, and each judge put it last or second last. Every judge said that no candidate has the finish of a system icon.

Rune inscriptions that failed: ᛅᚢᚦᚱ with a lit ᚱ (read as the Latin letter R), ᚢᛁᚱᚦ (read as "NIR" at 60 px) and five runes on the tablet (noise at 60 px). Three runes is the most that survived (inference from these three failures). A change that the session reverted: three tally notches in place of the tie hole read as a rendering fault, and the finance guess fell from 35% to 0%.

Judge-caused changes that stayed: no glow on the accent rune (it was louder than the object in dark theme), a lower view of the arm ring with a taller wall, larger runes, rounded ends and the far edge seen through the wall, pale recessed wax on the tablet in place of opaque navy panels, and white-alpha bodies reduced from about 0.6 to 0.3 so that the runes hold in Tinted dark.

The sunstone (Sólarsteinn, an Iceland spar that shows a line twice) was dropped after the first blind read: no reader saw a culture in it. The arm ring replaced it. The files `sunstone.icon` and `obj_sunstone.py` stay as rejected drafts. See the conflict about the sunstone in [Conflicts between sources](#conflicts-between-sources).

Rejected before drawing: runestone (reads as a gravestone), longship, horn and hammer (game cliche, no record link), one big ᚠ on a tile (letter F), ᛟ Othala (extremist use), baugr with ornament (fantasy ring), key of the house (password manager), karvstock (a row of notches reads as teeth or a gear), primstav (a ruled row of cuts), folding scales (law), silver ingot (gold bar) and the quern Grótti (two discs).

### Round 3: objects built from threads (2026-12-05)

After the owner feedback of round 3 the session drew `tbaugr`, `tspindle` and `tskid` from threads (thread 12 to 14 px on the 1024 canvas, a frost glass body, one lit thread). The judges of round A ranked slat 1,1,1, arm ring 2,2,2 and spindle 3,3,3. After the fixes of round B they ranked arm ring 1,1, spindle 2,2 and slat 3,3. The blind first reads were: ring "swirl or loading spinner", spindle "sailboat or plumb bob", slat "price tag". The arm ring read as a horseshoe, a crescent or an arch, and its threads merge at 60 px. The owner verdict is the same quote as for the time round 3: threads as material are wrong. Whether any of these icons was handed on is not stated. Both judges of round B called the arm ring of gathered threads minimal and calm and said that it "nearly" passes beside system icons. The audit of the object session names it the best earlier candidate. The remaining faults: no visible link to money or to the Norse world without the story, the threads merge at 60 px, the slat reads as a card or a UI chip, its last rune ᚦ reads as a play arrow and its runes are lost at 60 px.

### Round 4: marks of the app plus one glass object (2026-12-06)

The owner had said that round 3 used threads only as material. Round 4 drew `focus` (seven threads of 16 px through a rock-crystal lens to a head), `focusin` (threads start inside a tile), `prism` (a leaning slab that divides into three) and `dayline`. Dayline read as a chart and was last for every judge. With real app screens beside, the lens was first for both judges. In round B the order was `focusin`, `focus`, `prism`. The icons were still only "nearly" beside the system icons.

Faults: the lens edge is a hairline at 60 px and nearly gone in Clear and Tinted. Tinted dark is dim. It reads as an optics diagram to a person who does not know the app. The Norse link lives only in the story. The prism has three parts plus caps that compete, its colour is stronger than any signature mark of the app, and it is busy at 60 px. Fixes after round A: 7 threads of 16 px in place of 11 of 11 px, a smooth turn in the lens, one clean edge and a weaker body in dark. Inference: round 4 repeated marks that already exist in the app (see [Method that the three sessions used](#method-that-the-three-sessions-used)).

### Brief v2 round: glass as a container (2026-12-06)

The session drew eight glass silhouettes, each carrying a thread bundle: stone, shard, drop, sail, wave, dome, berg and pebble. All were weak, and none passed the blind gate. The blind readings were:

| Silhouette | Readings |
| --- | --- |
| Stone | Pill, fingerprint, mouse |
| Shard | Sticker, feather, trend line |
| Drop | Water drop, flame, clip art |
| Wave | Shark fin, sneaker, letter B or R (2 of 2) |
| Dome | Bell, helmet, hill, shower cap |
| Berg | Mountain app (2 of 2), tent, letter A |
| Pebble | Bean, brain, soap, blob |

The finance guess was 5 to 55% in round 1 and 15 to 30% in round 2. The wrong guesses were weather, wellness and hiking. Two judges saw the real Overview screen and the strip of system icons. Both said (2 of 2) that the whole direction is weak. Both named the berg strongest and the pebble weakest, and both said that the berg is not strong enough to develop. Judge 2 called the pebble the plainest crop of an app screen. The judge advice: keep threads only as 3 to 5 bold strokes and let colour return. The threads must be the icon, not a detail in a container.

Five causes of the failure of glass as a container (finding of the session):

1. A plain glass body has no source in the app, so a reader names the nearest everyday object.
2. Ten to twelve threads inside a body become hatching at 60 px (4 of 4 readers).
3. A lit thread with a head on a neutral ground reads as a chart line or a cursor.
4. A pale body on a pale tile has no mass beside the system icons.
5. A bundle in a container is a crop of the Overview current.

Owner decision (2026-12-06). The question was "Закрыть роль «стекло как отдельный предмет» и перейти на «Сквозь стекло»?" (close the role "glass as a separate object" and move to "Through the glass"?). The answer was "Закрыть роль" (close the role). No more sketches of a glass body with the bundle inside.

Tool facts of the object session: `gen.py` builds documents from `obj_<name>.py` modules (`PALETTES` and `draw(P)` return groups, top first, and a glass value turns on translucency and specular). `kit.py` has the SVG helpers. `appkit.py` has the Slate palette and the thread group (W 11, PITCH 26). `threadkit.py` has the round 3 palette (W 12, PITCH 24). `runes.py` has the Younger Futhark long-branch stroke paths. `render.sh` makes six renditions and a duo sheet. `v2/sketch.py` made the glass silhouettes. `drafts_rejected.py` holds the abacus and the ledger.

## Direction abstract

The territory rule: no depicted object. Forbidden: letters, digits, a currency sign, a coin, a plain disc, threads (in round 1), chart glyphs, a ring of dots or teeth, mint or green, beige or gold metal and acid colour. Each concept needs a named reading of money (balance, growth, accumulation, share of a whole or held flow).

### Round 1: stock signs (2026-12-05)

Three blind readers (10 plus 3 readings) kept three drafts. Level (a diamond with a flat filled bottom) read first as a budget or savings app, earlier as a flask, funnel or water tracker. Vault (arches) read as a door, a portal or a tunnel, with finance third. Tiers (a stack of layers) read as a design tool, with finance third. Three judges ranked Level, Vault, Tiers. The owner said (2026-12-05): "слишком очевидные знаки, при том не относящиеся к скандинавской тематике приложения" (the signs are too obvious and do not relate to the Scandinavian theme of the app).

Rejected in round 1: Layout (three tiles) read as a widget grid. Merge (a glass body plus a drop) read as a camera lens, a lightbulb or an AI-assistant orb and as "generated". Balance (a slab on an offset support) read as a slider with a pointer. Eddy (a swirl) reads as 6 or 9 or a comma. Roly-poly read as an egg or a toy. Counterweight read as two blobs or scales. Rosette and guilloche read as a flower or a stamp. Knot read as a rope or the Command key. Cascade read as Wi-Fi. Prism read as a Pink Floyd cover. Bowl read as a moon, a smile or a boat. Core read as an egg, a cell or an eye. Fan read as Huawei or Shell. Fold is a fintech cliche and a letter.

### Round 2: carved glass runes (2026-12-05)

The round used carved glass bars (two faces and an edge) as runes: Ing (a diamond between two crossing angles), Perto (a stem with two hooks, a lot-cup, hlutr meaning share or fate) and a double Fehu. Blind readers: Ing "Norse rune" then "woven knot", finance or wallet 30%. Perto was named by name but resembles the Latin K, password manager 35%. The double Fe read as a rune, a branch or a circuit track, developer tool 35%. The judges ranked Ing first (3 of 3). The flaw that remained: all three are writing signs. The owner verdict is the quote "ты отходишь от минималистичного дизайна…" in the time round 2.

Rejected objects of round 2: a Norn tally stick (a row of notches reads as a bar chart or a comb), Draupnir (eight rings: two rings give the digit 8, and they look like ordinary rings), the Urnes knot (one loop gives 6 or 9, two give 8, a pretzel or a ribbon), the Norn trefoil (three-fold symmetry is near the triskelion and the valknut, and has a Celtic look), a chopped silver ring (an open ring is a ring chart or the letter C), a weight (a cuboctahedron reads as a gem and dots on faces read as digits), a clinker hull (a fan of arcs reads as a wing, a feather or Wi-Fi), the Gotland stele (a keyhole or a gravestone), a single Fe (letter F) and the sunstone (an object with no money link). Ar (the younger form of Jera) was rejected: Jera is in the hate-symbol base, the year belongs to the time territory, and a stem with a slash reads as a cross. Gebo reads as an X mark, a multiplication sign or a foreign logo. Home marks (bumerke) collide with banned runes (an arrow is Tiwaz, a fork is Algiz, a diamond on a stem is Jera) or with the digit 4.

### Round 3: runes of threads (2026-12-05)

The round built the runes from bundles of 5 threads (line 13 px, pitch 26 px on the canvas, outer threads full strength, inner 72%, crossing gap 24 px, azure top and violet bottom): Ing of threads, Income and spend (one bundle lit and one faded to muted violet) and Perto of threads. The judges ranked 2,1,2 / 1,2,3 / 3,3,1. At 60 px the threads merge into a soft band: the shape reads, but single threads do not. The judges saw a slanted cross and a diamond in Ing. Perto still read as K. The second bundle was weak in dark theme. All three judges called a grey bundle foreign to the palette. A rounded Ing read as a DNA spiral or rope, and Fe of threads as circuit tracks. The owner verdict is the quote "ты просто использовал нити как материал…" in the time round 3.

Thread facts of the app that the abstract session used in this round (source: the app facts that the session wrote from `docs/design/overview-visual-foundation.md`, `docs/design/decision-log.md` and `LumenThreadPaint.swift`):

- A thread is a line of 1.4 pt with round ends. An unlit thread is ink at 40 percent.
- In the dark theme a lit thread has a glow. In the light theme it has none.
- Full-strength threads on a bare page read as a grid. Because of this, the outer threads of a bundle are stronger and the inner threads are softer.
- Lower threads are spent money. They fade on the way. Upper threads are the difference. They detach from the flow and stay lit.
- Glass acts on the bundle. A lens gathers it to the goal point. A tilted plate splits it into the spectrum. The veil is not glass.

### Round 4: events in the thread flow (2026-12-06)

The principle: do not pre-draw a sign. The icon element is an event in the thread flow, that is, what the threads do. The northern link (inference of the session): the norns spin the threads of fate, and Verdandi means "becoming", the present, which is where the flow of the app changes. The ends of the threads carry a light dot that means "now". The palette was corrected to the app (see [Three parallel directions](#three-parallel-directions)). This conflicted with the mint ban of the brief. The conflict ended on 2026-12-06 when the owner allowed teal on the end of a thread.

| Draft | Construction | Blind readers | Judges |
| --- | --- | --- | --- |
| Stream (`r4lift`, `stream.icon`) | 10 threads in a wave, the 6 lower fade (spent), the 4 upper detach and converge to one light point. | Growth line 40%, ribbon or comet 35%, finance 45% | First for all three on the first sheet. Final order 1. |
| Present (`r4split`, `present.icon`) | Grey threads through a tilted glass plate, five fade, four converge. | A prism into a growth line, finance 40% | Final order 2. |
| Aurora (`r4hem`, `aurora.icon`) | A bright edge that ends in a "now" dot with fine rays upward, mint through azure to violet. | Equaliser 40%, chart 40%, finance 40% | Final order 3. |

Fixes: the lower bundle of Stream went from 6 to 4 threads, dimmer and shorter, with the figure raised and enlarged and a bigger dot. The thick slanted plate of Present (it read as K, a tick or a dirty rectangle) became a thin lens like the goal mark of the app. The frequent rays of Aurora became a soft sheet of light with few rays. No judge accepted a system-icon finish. The light version was pale and the threads thin. Stream and Present read as a growth line with a dot. The lens becomes a stroke at 60 px. The rays vanish at 60 px and in Tinted. The Norse link cannot be read without the story.

Rejected in round 4: Spinning (a lens that gathers a bundle to a point reads as a megaphone or a small flag, and repeats the goal mark), flow round an island (an eye), a twisted ribbon of threads (Dagaz and a sideways hourglass), loom warp and weft (a barcode or a harp) and a symmetric rise (a tree or a source, near Algiz and banned).

### Round 5: thread without glass (2026-12-06)

Setup (brief v2): the sign is the path of one small bundle. Construction: 10 to 11 threads of weight 13 on the 1024 canvas, pitch 17 to 30, one shared slow bend, ends of different lengths with a fade, one lit part of three threads and a head one thread wide. Tile `#F1F2F6` and `#0A0D12`, ink `#3D5E7A` and `#92B6D5`, light `#2F6BE6` and `#2F7BFF`, no glow. No Icon Composer document was built. The scripts were `sketch.py` (to `sk/`), `board.sh` (neutral boards for the readers) and `sheet5.py` (`sketch-thread.png`). After the owner answers, a colour reading was added to every sketch: aurora stops `#5B55C9` and `#3F82C9` (light) and `#8089F2` and `#58A2DE` (dark), an azure lit part, teal only on the last 150 units and thread width 15 (`SKA=1 python3 sketch.py <id>` makes `sk/<id>-LA.png` and `-DA.png`).

Blind readings of the sketches (3 readers on board A, 2 on board B, no theme named):

| Sketch | Gesture | Readings |
| --- | --- | --- |
| loop | One turn | Letter Q 3 of 3, magnifier 2 of 3, pretzel 2 of 3 |
| whorl | Inward spiral, 1.3 turns | Shell or snail 3 of 3, "6 or 9" 2 of 3 |
| crest | An arch that rises then curls | Wave or wing 3 of 3, cane or hook 2 of 3 |
| wing | Opening from a root | Feather, brush or comet 3 of 3, growth line or chart 3 of 3 |
| ring | A circle | Open ring or loading indicator 3 of 3, "C" 3 of 3, "0 or 6" 3 of 3 |
| fold | A fold back | Folded ribbon 3 of 3, "D or P on its side" 2 of 3, speedometer 2 of 3 |
| crest2 | An arc, lower threads drop, three go over | Rainbow or flourish 2 of 2, rainbow, feather or comet 2 of 2, chart 1 of 2 |
| fold2 | A fold back, second version | Hook or wave 2 of 2, "J, U, C, G" 2 of 2 (weak), ribbon or cable |
| twist | A flat bundle that flips | Hourglass or butterfly 2 of 2, "S, X" 2 of 2 (hourglass is a rejected subject) |
| swell | Opens and closes (this is the Spindle sketch) | Eye, leaf or fish 2 of 2, chart 1 of 2 |

No reader named an extremist or hate sign for any sketch (0 of 5). None of the ten sketches passed the gate "two blind readers name no letter, digit, chart, rune or object". Rejected before drawing: a half turn (a sideways hourglass, Dagaz), a figure eight (the digit 8), an S-wave (letter S, near the Overview flow), an arch of nested arcs (rainbow, Wi-Fi), a spread around a void (an eye), a symmetric rise (Algiz), a looped square (the Command key drawn in threads), a tangle (an object, a globe), a braid (DNA, rope), a criss-cross weave (a grid, the letter X) and a knot (a rope, a pretzel, the triskelion).

Judge pair 1 (ink-only Slate sheet beside the real screen and system icons): both said that the set is weak and none is ready. "Same product as the screen" was "partly" for all six, because the ink is a cold grey-blue with no teal or glow. At 60 px the threads merge into a grey-blue stain, and system icons have solid coloured masses (2 of 2). Each sketch is "the Overview ribbon bent into a new shape" (2 of 2). Worst: Swell (2 of 2). Best: Ring (1 of 2) and Loop (1 of 2, "but it is a magnifier"). Judge readings: Loop was a magnifier, a search icon or a Q. Whorl was a snail or a vortex and "one of the most stock marks". Crest was a wave or a "surf-brand logo". Ring was a loading indicator, a C or the Activity rings. Fold was a paper clip, a D or an undo arrow. Swell was an eye, a leaf, a feather or an "airline-style flourish".

Judge pair 2 (final sheet `sketch-thread.png` with both colour readings): both said that the set is weak and none is ready. Four judges over two rounds named four different "least bad" sketches (Fold, Ring, Crest, Swell), so there was no consensus. At 60 px "none of the sketches hold beside the system icons". Ink on the light tile washes out almost to blank. Colour holds slightly better. Swell in colour was "same product: yes" for 1 of 2, and Swell in ink was "no" for 2 of 2. A blue-to-violet gradient on hairlines over a white tile looks like a stock tech or AI logo ("the violet is not from the product"). It is not acid or neon (2 of 2). Teal is not too much but too little ("teal is only a tiny tip"). Five sketches are letters or generic marks: Q, @, C, a wave, D.

Root cause (conclusion of the session): a bundle of 10 threads that reads at 60 px is a single band 160 to 230 units wide, that is, a brushstroke. Every simple stroke has a twin among the letters and stock marks, and hairlines have no mass like the system icons. Mass must come from a body (glass), from thick bands or from a large colour area. The last two break owner rules. The cause is the construction, not the finish.

Judge advice (thicker, fewer lines, a filled shape, a big teal area) conflicts with the owner rules (thin threads, 10 to 12, not a tube, teal only on the thread end). The sessions must not follow it without asking.

Owner decision (2026-12-06). The question was to close the branch "thread without glass" or to continue with a heavier bundle (6 to 7 threads twice as thick). The owner said: "Закрыть ветку" (close the branch). The session drew no more thread-only sketches and built no Icon Composer document for it. The session drew nothing for "Сквозь стекло" until the coordinator assigned work that does not repeat the time session. One later event reopens the facts: the owner picked the swell sketch of this closed branch. See [The owner pick of Spindle](#the-owner-pick-of-spindle-2026-12-06).

Sketch engine (`sketch.py`), as a tool fact:

- `thread()` strokes a path with round joins (width 13, or 15 in colour mode). The start fades in over 90 to 110 px through a `linearGradient` from alpha 0 to 1. The end fades out over 110 to 140 px to alpha 0, so ends go into the page. A thread with no fade-out ends in a round dot of radius `max(head, W/2)`.
- A lit thread is in the base ink colour up to arc length `s` (0.5 of the thread by default, 0.42 to 0.52 in other sketches). Then a 110 px gradient runs from ink to `lit0` (azure), then `lit0` stays solid, then the colour moves to `lit1` at the end (in the plain reading this gradient spans the rest of the thread). In the colour reading (`SKA=1`, the teal flag) `lit0` stays solid up to the last tail. The teal is only that tail, `min(150, b-s-120)` px, reached by a gradient from `lit0` to teal. A lit thread has a fade-in but no fade-out. It ends in a head. The head radius is W x 0.95, about one thread wide, so it is not a bead.
- `bundle()` offsets thread j from the centreline by `(j-(n-1)/2)*pitch(u)`, cut to its own span, so threads start and end at different places. The outer threads use full ink and the inner threads use `#6F899F` (light) and `#6B869E` (dark). The centreline is a Catmull-Rom spline resampled every 4 px. The tile is 1024 with rx 230.
- `swell()` is the Spindle: centreline through (214,640), (360,560), (512,500), (664,452), (812,420); n=11; `pitch(u) = 9+25*sin(pi*(.08+.84u))^1.4`, so the bundle opens in the middle and closes at both ends; spans start at .02 to .12 and end at .98 minus up to .15; lit threads 8, 9, 10; lit at .5, fade-in 110 and fade-out 130.
- The over-pass of the loop draws the first bundle, paints a halo band in the tile colour over the crossing, and draws the second bundle on it. It still read as the letter Q 3 of 3.
- The outputs are `sk/<id>-<L|D|S>.svg` and `.png` (L light, D dark, S a one-colour silhouette, LT and DT with teal), rendered with `rsvg-convert -w 1024 -h 1024`. The S silhouette is the cheap one-colour check for Clear and Tinted behaviour. The whorl is a polar spiral of 1.3 turns, radius 176 to 38, pitch 23.5.

## Closed branches and the owner words

| Branch | Date | Owner words and gloss | What stays closed |
| --- | --- | --- | --- |
| Obvious objects and signs (jar, purse, receipt, fanlight, sweep, shell, Level, Vault, Tiers) | 2026-12-05 | "слишком очевидные предметы, при том не относящиеся к скандинавской тематике приложения" (the objects are too obvious and do not relate to the Scandinavian theme) | A mark that one everyday word names. Stock signs. |
| Runes and signs drawn as faceted or carved glass | 2026-12-05 | "ты отходишь от минималистичного дизайна и цветовой гаммы приложения…" (you move away from the minimal design and the colour range) | Facets, bevels, new materials. |
| Threads as material for the same icon | 2026-12-05 | "ты просто использовал нити как материал для той же иконки, это неправильный подход…" (you only used threads as material for the same icon, this is wrong) | A known sign hatched with threads. Threads as a stroke style. |
| Glass as a separate object (container) | 2026-12-06 | "Закрыть роль" (close the role) | Any glass body with the bundle inside, as a silhouette. |
| Thread without glass | 2026-12-06 | "Закрыть ветку" (close the branch) | New thread-only sketches in the same session. The owner later picked one sketch of it (Spindle). |
| 3D lens builds | 2026-12-06 | "давай возвращаться к плоскому варианту" (let us go back to the flat variant) | The 3D lens. The flat lens went on as a candidate only. |

The owner closed no branch by a panel verdict. Each closed branch above has an owner word. The branches that the panel marked as weak without an owner word are not closed: the glass plane family and the glass-body-over-threads family have panel verdicts only (see [Blind evaluation of 16 candidates](#blind-evaluation-of-16-candidates-2026-12-06)).

### Rune screening for extremist use

Rule (2026-12-05): check each new sign in the ADL hate-symbol database before it is drawn. Do not use Othala or Odal, Algiz, Tiwaz, Sowilo, Jera, Eiwaz, the valknut, the triskelion or the sun wheel. Avoid the Viking cliches: longship, hammer, raven, horned helmet and drinking horn. Jera was built, then dropped: it is in the ADL database, and blind readers read it as code brackets and as Sowilo. The check came after the build, which is the reason for the rule "search before a sign is drawn". No entry was found for Dagaz or Fehu. The check stays in force for any sign. On 2026-12-06 the owner permitted a Norse sign but did not require one (see [Owner answers of 2026-12-06](#owner-answers-of-2026-12-06)). No reader of any sketch named a hate sign (0 of 5 for every round 5 sketch, 0 of 2 for each sketch of judge pair 1).

### Threads as material and glass as a container: summary

- A thread is a data mark with behaviour (a bundle that the glass divides or gathers, threads that lift or go out). It is not a stroke style.
- The glass must act on the threads. The threads must give the form at the full size of the tile. Glass as a container with a small bundle inside is a crop of the Overview and has no source in the app.
- Material that the sessions rejected: faceted glass, carved glass, periwinkle runes, a pale grey bundle, a violet neon aurora, a chrome rim, a physical-refraction diagram. Struck beige coins and white twisted rope on slate belong to the coin line. The owner answered that round (round 5 of the coin work) with "Но теперь это сильно отходит от стиля самого приложения" (but now this departs strongly from the style of the app itself, 2026-12-04, from the memory note written at that time). See [History of the primary icon](history-primary.md).

## Blind evaluation of 16 candidates (2026-12-06)

### Setup

The evaluation is in `shared/eval-2026-12-06` (local files `judges-summary.txt`, `judges-result.json`, `board-1`, `board-2`, `leaders.jpg` and a colour board). It compared 16 candidates, C01 to C16, from the three role sessions. The files were written at 15:48 file time and the owner pick followed at 15:49 file time. The panel had blind reader 1, blind reader 2, a product judge, a rules judge and a craft judge. A critic tried to refute the leader. Three audits judged the three sessions.

| Session | Candidates |
| --- | --- |
| Abstract | C01 ring, C05 loop, C08 swell, C10 crest, C13 whorl, C15 fold |
| Time (through glass) | C02 plate-shift, C04 lens flat b8, C06 fork-sphere, C09 lens 3D b7, C11 plate-fork, C14 lens sketch, C16 fork-lens |
| Object | C03 dome, C07 pebble, C12 berg |

### Criteria

- The blind readers gave the first read, the forbidden reading, the generic or AI look, whether it reads at 60 px in light and dark, a finished-icon score 1 to 5, a top 3, a bottom 3 and look-alike groups.
- The product judge gave "same product as the screen", the nearest in-app mark, "copy or crop of the app", the look beside system icons and a score 1 to 5.
- The rules judge gave a list of breaches with severity, a count of high breaches and whether a fix needs a new idea.
- The craft judge gave the silhouette, how distinct it is in a grid, the risk in one colour, Clear and Tinted, and the headroom 1 to 5.
- The panel used boards (`board-1`, `board-2`, a colour board and `leaders.jpg`), not single cards.

### Scores

Sum of the scores per candidate. Each sum adds four numbers from `judges-result.json`: the finished-icon score of blind reader 1 and of blind reader 2 (1 to 5), the score of the product judge (1 to 5) and the headroom of the craft judge (1 to 5). The highest possible sum is 20. The rules judge gives no score, only a count of high breaches. The sums are an arithmetic of this documentation and not a number of the panel (inference).

| Candidate | Sum | Candidate | Sum |
| --- | --- | --- | --- |
| C04 lens flat | 14 | C15 fold | 11 |
| C10 crest | 14 | C05 loop | 10 |
| C13 whorl | 13 | C11 plate-fork | 10 |
| C01 ring | 12 | C06 fork-sphere | 9 |
| C09 lens 3D | 12 | C08 swell (Spindle sketch) | 9 |
| C02 plate-shift | 11 | C16 fork-lens | 9 |
| C14 lens sketch | 11 | C03 dome | 8 |
| | | C07 pebble | 7 |
| | | C12 berg | 5 |

Leaders by judge:

- Blind reader 1 top 3: C04, C10, C13. Blind reader 2 top 3: C10, C13, C01.
- Blind bottom 3: reader 1 C07, C12, C03. Reader 2 C07, C12, C09.
- Product ranking: C14, C02, C16, C11, C04, C08 (sixth), C01, C13, C10 (ninth), C15, and C12 last.
- Rules, cleanest: C10, C08, C14, C16.
- Craft, best candidate: C09 (headroom 5).

Panel disagreements. The blind readers favoured flat bundles (C10, C13, C04, C01). The product judge favoured glass and flow (C14, C02). The craft judge favoured a lens with few threads (C09, C04). C09 was best for craft but in the bottom 3 of reader 2 and had 3 high breaches. C14 was the product pick (score 4) but "stock AI look, busy" for the readers. C13 (whorl) got 4 from reader 2, but the rules judge called it "snail shell, rejected subject". Colour: purple-to-teal read better at 60 px (reader 1), read as a "common AI gradient" (reader 2), lost its hue in Tinted (craft judge) and the violet is outside the palette (rules judge).

Family verdicts: the glass body over threads (C03 dome, C07 pebble, C12 berg, C06 ball) ranked worst. Pale glass on a pale tile fails at 60 px and in one colour, and the shapes read as a dome, a pebble, a mountain and a bubble or orb. The craft judge said to drop the family. The glass plane family (C02, C11, C14, C16) becomes stripes at 60 px, and the glass vanishes in the mono modes.

### The row of the Spindle sketch (C08 swell)

| Judge | Result |
| --- | --- |
| Both blind readers | A leaf or feather (also wing, muscle fibre, eye). Generic or AI look: yes. Does not read at 60 px in light or dark. Finished score 2 and 2. |
| Product judge | Same product: yes (a bundle of fine lines that narrows to a blue lead point). Nearest mark: the goal mark. Not a crop. Score 3. A clean, elegant drawing, but thin and pale with no filled colour, and a little empty beside system icons. |
| Rules judge | 0 high breaches. Fixable with no new idea. Leaf or feather: medium. Hairlines vanish: medium. The head bead is slightly large with a dark rim. One lit thread of 10. |
| Craft judge | Headroom 2. At 60 px the mark is a small smudge in the middle of the tile, with too much empty tile. The fading ends vanish and the mark shrinks in one colour. |

### The critic and the final advice

The critic named C10 (crest) the weak leader. It was top 3 for both blind readers and scored 4 from both, with 0 high breaches. But it was only ninth for the product judge and middle for craft (headroom 3). The critic called it "a pretty swoosh with no tie to money" that reads as a wave, a hook or a question mark. The critic marked its own lead "refuted".

The final advice of the panel was: do not pick from the 16 as they stand. Draw one new round that joins the few thick threads and one clean lens of C09 with the single gesture of C10 and one blue accent thread. Test at real 60, 40 and 29 px in Default, Dark, Clear and Tinted next to iOS 27 icons. If the glass still looks like an optics or camera app, ship the C10 direction in colour and drop the glass. Craft guidance: threads at least as thick as the strokes of the Stocks and Voice Memos icons, 3 threads and 4 at most, no fine fade lines, no baked-in tile bevel or sheen (the system draws the edge and the specular light), the lens as one glass layer with Icon Composer glass above the threads, a lens tint that differs from the tile by value and not only by hue, one accent thread only, a one-colour check at 60, 40 and 29 px, and colour last.

The audits (grades from the audit files):

- Time session, grade 3: eight Icon Composer builds followed one flat sketch family while the judges rejected the lens plus fan every time. The brief says to propose a change of direction when all options are weak. Dead ends: a ball or sphere body (flying coin, planet, comet), fine tapered or needle thread starts (wind or speed lines), the prism triangle (Pink Floyd), hair-fine threads at 60 px, the 3D lens at 30 deg (total internal reflection, speed lines) and the physical-refraction lens (a textbook diagram). Best finding: the glass body must be one solid mass with a hard bright edge and 2 to 3 thick threads (the judges asked 5 of 5).
- Object session, grade 4: eight glass bodies all read as everyday objects, and the bundle is a grey smear at 60 px. The owner closed the role. Norse objects with runes read as a luggage tag, a cup or a notebook. Threads as stroke material were rejected. Key finding: the glass must act on the threads and the threads must give the form at the full tile size.
- Abstract session, grade 3, honest: the sheet of six went to the owner though nothing passed the blind gate. Four read sketches (crest2, fold2, twist and one more) were not on the sheet and not noted. Hairlines merge at 60 px. The violet gradient was called an "AI gradient". Rounds 1 to 4 of `ideas.md` were not marked superseded. The mint of rounds 3 and 4 predates the owner answers. Best finding: the root cause is a hairline bundle with no mass. Put glass as the main mass and let 6 to 7 thicker threads pass through it, with teal only on the lit end.

Process rules that the audits flagged:

- A sketch goes on the sheet only if it passes the gates.
- The sheet that goes to the owner is the file that the last judge saw.
- Blind readers must be blind. No project path such as `new-time`, no theme hints.
- Do not tell the judges the rules or the conclusions.
- A sheet caption must answer "how it differs from the nearest in-app mark" and not say "same".
- If all options are weak, propose a change of direction and do not iterate.
- Calibrate the judges on a real system icon in the same layout. Show the candidates beside the real app screen and a strip of iOS 27 system icons at 60 px in Default, Dark, Clear and Tinted.

### Limits of the evaluation

- No real 60, 40 or 29 px renders were made. The small-size calls came from board thumbnails.
- Clear and Tinted modes were estimated, not rendered.
- No test ran inside a strip of real iOS 27 system icons on a Home Screen.
- Two judges did not open single cards. The colour board had six candidates and fewer reviewers.
- No real user was asked whether C10 reads as a question mark.
- There was no check against the palette in `DESIGN.md`.
- No variant with 3 or 4 threads through glass was drawn as the critic proposed.
- The judges were not calibrated against a real system icon.
- The auditors did not verify the reader counts (board of judge 5) or the claim that the sent sheet equals the judged sheet.

## The owner pick of Spindle (2026-12-06)

Just before the pick, the coordinator had advised a hybrid named "Гребень сквозь стекло" (crest through glass), (this follows the final advice of the panel, an inference). The owner picked a different drawing. The owner sent the coordinator the image of sketch 6, "Веретено" (Spindle), in its colour treatment, with these words. Owner decision (2026-12-06): "Мне нравится этот концепт и реализация. Заведи sub-session для её доведения до продовой реализации." (I like this concept and its realisation. Start a sub-session to bring it to production.) The image is kept locally as `spindle/owner-pick.jpg`, with the 1024 px card `source-1024-card.png`. The coordinator matched the image to `new-abstract/sk/swell-LA.svg` and `swell-DA.svg`, which are the output of the function `swell` of `new-abstract/sketch.py`. This is candidate C08 of the blind evaluation. The match is a match of the coordinator, not an owner statement. The message is about the Spindle and not about the lens. The sketch has violet and azure threads and teal lit ends. It came from the branch that the owner had closed ("Закрыть ветку"). Spindle is a thread-only mark with aurora colours and a teal lit end, accepted for an alternate icon. Treat the picked look as the contract. Do not redesign it. The reasons of the owner are not recorded.

The flat lens of the time session (build 8) was never requested by the owner. It is a candidate in reserve only: handed over, not installed.

Two further owner words of the same day apply. On slate ink against aurora colours: "Можно использовать разные варианты" (different variants may be used). On teal at the thread end: "нет, для конца нити разрешено" (see [Owner answers of 2026-12-06](#owner-answers-of-2026-12-06)).

The decision to offer Spindle as a third icon that the person can select, with nothing replaced, is a default of the coordinating session and not a statement of the owner. The name Spindle and the row order are also defaults of the coordinating session. The decision log records them as such (`docs/design/decision-log.md`, 2026-12-06). Only the pick of the drawing is an owner decision. Do not cite the structure of three icons as an owner ruling. The row order is: dollar sign, no sign, Spindle.

Why the pick differs from the panel leaders. This is a fact and an inference. Fact (measured finding): the pick matches no panel leader. The panel leaders were C10 (blind readers and rules), C14 and C02 (product), and C09 and C04 (craft). C08 had a sum of 9 (a tie for ranks 11 to 13 of 16), was sixth for the product judge, second cleanest for the rules judge, and was named "least bad" by one judge of judge pair 2 only. Inference: the panel scored finish and mass at 60 px and read the sketch as a leaf or a feather. The owner rules (thin threads, one lit part, teal only on the end, no object or letter) fit C08, with 0 high breaches and "same product: yes". The owner reasoning is not recorded in the files. [Working method](method.md) has the lesson for the next pick.

## Production of Spindle (2026-12-06)

The document is `App/VeyrandiSpindle.icon`. The contract is in [the application-icon contract](../../../openspec/specs/application-icon/spec.md). The design and the evidence of the change are in `openspec/changes/archive/2026-12-06-add-spindle-app-icon/` ([design](../../../openspec/changes/archive/2026-12-06-add-spindle-app-icon/design.md) and [evidence](../../../openspec/changes/archive/2026-12-06-add-spindle-app-icon/evidence.md)). [Icons in the app and the production pipeline](pipeline.md) has the steps to add an alternate icon. [Apple rules, Icon Composer and the renderer](icon-composer.md) has the format facts. This section keeps only what the iterations changed.

### Iterations of 2026-12-06

Four fast renders ran within about two minutes (file times 15:53 to 15:55). The build script `build.py` took these environment knobs: `W`, `FIN`, `FOUT`, `HEAD`, `SCALE`, `TAIL`, `DX`, `DY`, `MFLOOR`, `MFADE` and `GLASS`.

| Document and render | Settings | What changed and why |
| --- | --- | --- |
| `doc` / `r1` | W 17, head 0.95, fades 110 and 130, mono floor 0.2 | First production render. The weight was too thin against the soft look of the picked picture. The mono floor 0.2 and the fade factor 0.6 shrank the mark in Tinted. |
| `doc2` / `r2` | W 20 (stroke 21.6), head 1.1 (head radius 23.76), mono floor 0.06 | The heads of the three lit threads read as beads (round dots) on the 1024 render. The mono floor 0.06 kept the extent. |
| `doc3a` / `r3a` | W 19 (stroke 20.52), head 0.85 (radius 17.44), fades 140 and 170, tail 190, mono fade 0.85 | The three heads merge into one teal cap. This is the production look. |
| `doc3b` / `r3b` | The same as `doc3a` with `GLASS=1` | Glass test. All 18 renders (1024, 180 and 60 px, six appearances) are byte-identical to `r3a`. |
| `doc-final` | Equal to `doc3a` | Used for the final export. |

Production values against the sketch `swell()`: thread weight 15 to 19 px (the sketch thread is 0.9 px at 60 px), scale on the tile 1 to 1.08 about the centre, fades 110 and 130 to 140 and 170 px, teal end 150 to 190 px, head 0.95 to 0.85 of the weight. The reason: match the soft look of the picked picture at 180 and 60 px, and sit beside bold system icons. The final values are `W=19 HEAD=.85 TAIL=190 FIN=140 FOUT=170 MFLOOR=.06 MFADE=.85`. The curve, the 11 threads, the spans and the pitch are the same as in the sketch.

Result of the glass test: glass on or off for the thread layers makes no difference. Production keeps glass false, shadow none, specular false and translucency off. The system draws the glass of the tile.

### Build facts that came from the iterations

- Icon Composer cannot blur. The soft fade is one stroke gradient along a thread, with many stops that carry `stop-opacity`. The 4 px segments of the sketch became one smooth cubic path for each thread (every fifth sample of the 4 px resample, through Catmull-Rom to Bezier), so no joint shows.
- The thread line end is `butt` with round joins, because the fade hides the butt end. A lit thread ends in a circle (head) of radius `head x weight x scale`.
- The colour palette: light ink `#5B55C9`, soft `#3F82C9`, lit azure `#2F6BE6`, teal `#0B8F7D`; dark ink `#8089F2`, soft `#58A2DE`, lit azure `#2F7BFF`, teal `#2EE6C5`. The outer threads (0 and 10) are violet, the inner threads are azure and the lit threads 8 to 10 go violet to azure to teal.
- The one-colour layer: lightness replaces hue. Outer threads at alpha 0.9, inner 0.62, lit threads and heads 1.0. The fades are 85 percent of the colour fades, and they end at opacity 0.06 and not 0, so the mark keeps its extent in Tinted.
- Tool fact (the `ictool` renders of the production document, 2026-12-06): Clear Light and Clear Dark show the monochrome layer, a white single-colour drawing, as Tinted does. The document needs no separate Clear artwork in this case. No Apple text documents this mechanism. The rule is to render the document and look (see [Apple rules, Icon Composer and the renderer](icon-composer.md)).
- The document has one group `01-threads` with three layers (`threads-mono`, `threads-D`, `threads-L`) and opacity specializations (mono: 0, dark 0, tinted 1; D: 0, dark 1, tinted 0; L: 1, dark 0, tinted 0). Each SVG has 11 paths with stroke-width 20.52, 11 gradients (150 stops in all) and 3 head circles (tool fact: counted in the committed SVG). The spec says "about ten threads". The real count is 11. Treat 11 as the count and "about ten" as the wording of the contract.
- Names: the document `App/VeyrandiSpindle.icon`, the enum case `spindle`, the preview image set `AppIconSpindle`, and the build setting `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` after `VeyrandiCoinPlain`. The Mac app keeps the primary icon.

### Evidence and review

- Render set: 6 appearances x 7 sizes (1024, 180, 120, 87, 60, 40, 29) = 42 PNG files, with no `ictool` error. The re-export from the committed document was byte-equal to the first export (md5 of the Default 1024 render).
- Sheets: `sheet.sh` builds five rows (the owner pick, six renders at 180, the same at 60, a strip at 150 beside system icons, a strip at 60). The real system icons came from `shared/ios27-system-icons.png` (Music, Notes, Numbers, Stocks, Wallet, TV). The sheet showed that the owner picture is a soft enlarged JPEG, so the renders at 180 and 60 are sharper than the source. The Dark render is brighter than the dark tile in the picked picture, as the 1024 sketch card is. `cmp.sh` has a hard-coded scratchpad folder of an old session, so change the variable `T` on reuse.
- Home Screen capture on a dedicated Simulator (`iPhone 17 iOS 27.0 spindle-icon`), made because other sessions own the existing Simulators and the task changes the system appearance. The six appearances all read as the spindle with a complete bundle and a visible lit end. Tinted light with a teal tint shows white-green threads on a saturated green tile. Tinted dark is fainter than Tinted light. Clear light and Clear dark show white threads on glass tiles. The captures `home-clear-sysdark.png`, `home-dark-sysdark.png` and `home-tinted-sysdark.png` are byte-identical. Inference: in system dark the chosen style did not change the screen, so the Clear and Tinted captures were taken in system light with the style set in Customize.
- The comparison with the owner picture was judged by one reader, the author. The sheet went to the owner with the status report and no question. The independent review of pull request 105 (below) checked the evidence and the tests, not the look. The blind evaluation of 2026-12-06 was not repeated on the production render.

Checks that ran: the `ictool` exports, `openspec validate --strict`, `check-specs`, `lint`, the repository rules test (`app-icon-set`), `verify-project`, `swift test --filter NativeAppIconSession` and `VeyrandiShellTests` (954 tests), `build.sh`, and the UI test `testAppIconChoiceChangesTheIconAndSurvivesRestart` (it selects each icon, restarts and expects it).

Findings and fixes during the merge:

| Event | Cause | Fix |
| --- | --- | --- |
| Hosted CI run 47651989467 failed | The rule `app-icon-set` read every string switch in `NativeAppIcon.swift`. The preview names moved into that file. | The rule now reads only the arms of the `alternateName` block (regex `var alternateName[^{]*{...}`). A new test, `test_another_string_switch_in_the_icon_file_names_no_alternate_icon`, covers a second string switch. Lesson: scope a source-reading rule to the exact declaration. |
| First `./tools/build.sh` failed with "No space left on device" in `lipo` | The disk was full. | Delete the own `.build` of the session. The rerun passed. Check that `main` compiles and that the disk has space before you blame the icon. |
| Local `./tools/check.sh` could not pass | `VeyrandiCardTests` failed with a Vision `e5rtError` (14 issues), unrelated to icons. | The hosted CI run is the accepted evidence. |

The Spindle change landed with pull request 105, merge commit `ba01ddaa8` (2026-12-06). The feature commit inside it is `1b104c4eb`. The archive of the OpenSpec change `add-spindle-app-icon` landed with pull request 106, merge commit `09f24e38d`. The hosted run 47660645229 on `ba01ddaa8` passed with "Production line coverage 95.82% (92662/96701 lines) meets the floor 95.75%." The change touched these documents (`git diff --stat` of the merge): `docs/design/spec/03-information-architecture.md`, `docs/design/spec/12-setup-spaces-and-privacy.md`, `docs/design/decision-log.md` and `docs/features/experience/f-080-appearance-options.md`. The archive commit edits the Purpose line of `openspec/specs/application-icon/spec.md` by hand, because a delta cannot change it. The project rule forbids migration or compatibility code for icons.

Independent review of pull request 105. A reviewer other than the author found these faults:

- The evidence held a false sentence about the Simulator on which the UI test ran.
- Task 1.8 was worded wider than what ran.
- `design.md` held a wrong sentence about the Clear appearance.
- Some logs were missing.
- The evidence did not quote the owner permission for colour.
- No unit test checked the preview image set of each icon.
- The UI test had dropped the restart check of the no-sign icon.
- Some text still said "two icons".

Commits `88e88b9cd` and `e2b6d978b` fixed these faults. The first commit adds the test `eachIconHasItsPreviewImageSet` and restores the restart check for each icon. The second commit quotes the owner answers and corrects the evidence. After the review, hosted CI failed in the repository rule `app-icon-set`, because the regular expression of the rule read the new `previewName` arms as alternate icon names. Commit `73b16334a` fixed the cause: the rule reads only the `alternateName` block. The lesson is in the table above.

### Recorded limits of Spindle

These are limits and not defects. The owner chose the drawing, so they stay.

| Limit | Measure or note | Answer in production |
| --- | --- | --- |
| The threads merge at 40 px and 29 px | The stroke 20.52 on the 1024 canvas is 1.2 px at 60, 0.8 px at 40 and 0.58 px at 29. The pitch 9.7 to 36.7 px is 0.57 to 2.2 px at 60, 0.38 to 1.4 px at 40 and 0.27 to 1.0 px at 29. At 40 px the Default render shows a leaf-like blue bundle with a teal cap and no countable threads. At 60 px the threads read as stripes. | The weight 19 px and the scale 1.08. |
| The mark is lighter than filled system icons | The panel said "thin look beside bold system icons". | A check on a sheet with real iOS 27 icons at 150 and 60 px. No change of the drawing. |
| It can read as a leaf or a feather | Both blind readers read it so, and the generic or AI look was "yes". | The reading stays, because the owner chose the drawing. |
| Hairlines weaken at 60 px | The rules judge: medium. | The weight 19 px. |
| Fading ends can vanish in one colour | Risk in Tinted and Clear. | The floor opacity 0.06. |
| Violet is outside the palette of the app | The rules judge said so. | The owner allowed colour variants ("Можно использовать разные варианты"). |
| Tinted dark is fainter than Tinted light | Seen on the sheet and on the Home Screen capture. | None. |

Never verified (as the evidence files state):

- No measurement of the extent of the mark at 40 and 29 px or in the Tinted appearances exists. "Same extent in tinted appearances" rests on a render sheet.
- No icon of this work was ever seen on a physical device. Spindle was not seen on a physical iPhone, a signed build, an iPad, a widget stack, other wallpapers or other tint colours (a teal tint pair and a neutral grey pair were captured on the Simulator).
- No Security workflow run on the merge commits was verified.
- The state after a Simulator restart and the VoiceOver reading of the row were not checked.
- The content of the built `Info.plist` (`CFBundleAlternateIcons`) was read once and no log holds it.
- The blind evaluation was not repeated on the production render.

## Conflicts between sources

- Thread count. The owner decision of 2026-12-05, "Средний: 10–12 нитей" (medium, 10 to 12 threads of 11 to 13 px on the 1024 px canvas, pitch 24 to 28 px), set the count for the coin icons. It conflicts with the judge advice of 3 to 5 thick threads (4 of 4, then 5 of 5, then 7 of 7 judges). The owner never adopted that advice. On 2026-12-06 the owner answered "Да, 6–7 нитей" for the through-glass direction only. The time session records the later words "Да, 3–4 нити" for the lens in its notes. The verdict "draft" did not change. The Spindle drawing has 11 threads. The owner accepted the drawing as shown, so its look is the contract. The contract text says "about ten".
- Threads allowed or off-limits. The object session round 2 listed threads, the spindle and the Norn figure as off-limits or sibling territory. The time rounds 1 and 2 banned threads as hatching. On 2026-12-05 the owner asked to build with threads (round 3), rejected threads as material only, and finally accepted marks that act through glass. The later owner decision is the stronger one. Check the current brief before you apply an older ban.
- Mint and green. Brief v2 removed mint, but round 4 of the abstract session used mint because it follows the real app screens. On 2026-12-06 the owner allowed teal on the end of a thread. Whether mint over a longer length is allowed is not answered.
- Sunstone. The time session kept it as the best material (Norse link 1 to 2 of 10), and the object session dropped it after the first blind read, because no reader saw a culture in it. Both are findings of different sessions on the same day. The object verdict (no reader saw a culture) is the stronger evidence.
- Dates of round 4. The abstract items say 2026-12-05, but the file times are 2026-12-06 at 09:20 to 09:21 (abstract) and 09:07 to 09:10 (time and object). This section follows the file times.
- Judge word "generic". The control test showed that judges call a real icon generic. The sessions still listed "generic" as a finding. The control test is the stronger evidence.
- Fill syntax. The sample of 2026-12-04 pairs `fill` with a dark-only `fill-specializations`. The engine ignores that pairing. The tested rule and the production form is a `fill-specializations` list with the default entry first and the dark entry second. Details are in [Apple rules, Icon Composer and the renderer](icon-composer.md).
- Thread ends. In an icon with an object (the coin), the threads run from edge to edge of the canvas and pass behind the object. This is a measured finding: 18 of 18 readers read a flying coin when a thread end was inside the canvas (see [History of the primary icon](history-primary.md)). The rule "nothing cut by the tile edge" is a rule of the coordinator in brief v2 for new alternate icons. Spindle has no object and its ends fade inside the canvas. No owner statement decides a general rule. This is an open point ([Open points](open-points.md)).
- Blind sheets. The audits said that the sheet sent to the owner was not the judged sheet in 9 of 12 rounds. For Spindle the owner sent back the image of sketch 6. Which file the owner saw first is not recorded.

## Open points of this section

[Open points](open-points.md) owns the open questions of this work: the flat lens in reserve, the hybrid of C09 and C10, the crest as a question mark, the `ictool --tint-color` test, a clean blind protocol, the Fehu and Dagaz thread versions that no judge saw, and the generator source that lives only in local files. One point belongs to this file only: the sources do not state whether the thread-built Norse object icons (`tbaugr`, `tspindle`, `tskid`) were handed on.
