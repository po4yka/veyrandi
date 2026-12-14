# Open points

This file lists the questions that are still open after the merged work of 2026-12-06. Equal questions from the source collections appear once. Each row says what settles it. A question that the merged work or an owner answer already settled is not listed here: the settled facts are in [Owner rules in force](owner-rules.md), [History of the primary icon](history-primary.md) and [Exploration of the alternate icons](history-alternates.md). The false readings and the rejected ideas are in [Catalogue of readings and rejected ideas](readings.md).

Never seen on a physical device is a statement of fact. The three icons were checked in the Simulator and with ictool renders only.

## Not verified on a device or in the application

| Open point | What would settle it |
| --- | --- |
| No icon was ever seen on a physical iPhone, in a signed build, on an iPad or in a widget stack. The Simulator Home Screen captures of 2026-12-06 are the only observation on a Home Screen. | Build a signed Debug build to the connected iPhone (the owner permits it for light and veil work only; other work needs an explicit request), capture the Home Screen, and publish isolated unresampled crops with the source hash. |
| Appearances of the coin icons. The Glass coin has Simulator captures for Default, Dark, Clear light and Tinted light (one grey tint). Clear dark, Tinted dark and other tint colours exist as ictool exports only. The Plain coin has Simulator captures for the light and the dark Default only; its Clear and Tinted appearances are ictool exports only. The Spindle has Simulator captures in all six appearances (a teal tint pair and a grey tint pair). | Capture all six appearances of each icon in the Simulator and on the device with real wallpapers and several tints. State runtime, device, wallpaper, tint, brightness and size. |
| System dark and the style choice: three Spindle captures taken in system dark (`home-clear-sysdark.png`, `home-dark-sysdark.png`, `home-tinted-sysdark.png`) are byte-identical, so the style choice did not change the captured screen. The Clear and Tinted shots in the set were taken in system light with the style set in Customize. The cause of the identical files is an inference, not a documented fact. | Repeat the captures in system dark, compare file hashes, and record how the style is set. |
| Real iOS 27 Tinted and Clear colours, and Clear transparency over a wallpaper, were never tested. ictool bakes an opaque plate. | Test on a device with varied wallpapers. Run ictool with `--tint-color` on the same tint for all candidates (this test was not run). |
| Whether the Icon Composer app itself (not only ictool) accepts masks, nested group opacity, clip paths, 5 groups and 40 KB SVG files. The audit family used these. The Spindle uses gradients only. | Open each document in the Icon Composer app and in an Xcode build, and record the result. |
| The Mac icon: `supported-platforms` lists squares for iOS only, yet the Mac target builds `VeyrandiCoin.icns`. Only the default look was checked. | Build the Mac scheme and inspect the Dock and Finder. Test `supported-platforms` with the shared value. |
| The Spindle extent in the tinted appearances equals the Default extent only on a render sheet, and on that sheet the Tinted dark render is fainter than the Tinted light render. The extent at 40 and 29 px was never measured. Sizes of 152 and 167 px and Mac sizes were not rendered. | Measure the bounding box of non-transparent pixels in the six renditions and at all sizes. Keep the numbers in the evidence file. |
| The content of the built `Info.plist` (`CFBundleAlternateIcons` with `VeyrandiCoinPlain` and `VeyrandiSpindle`, `VeyrandiCoin` as the primary icon) was read once and no log holds it. | Build, then save the plist dump and the `assetutil --info` listing as evidence. |
| A Security workflow run on the merge commits of pull requests 105 and 106 was never verified. The hosted run on the merge commit of pull request 105 passed the source checks, the repository contracts and the Apple tests. | Read the workflow runs for both merge commits. |
| The Spindle comparison was judged by one reader (the author) against a soft enlarged picture. The blind evaluation of 2026-12-06 (leaf or feather, thin beside system icons) was not repeated on the production render. | Run a new blind round with one variant per reader and neutral names on the production render. |
| Choice screen: the failure text, the VoiceOver announcement, Russian text and larger text sizes were never rendered or operated. The cases "system refuses" and "system does not allow" have unit tests of session state only. | Add a screen test for each case. Run the screen with Russian text, large text and VoiceOver. |
| The Fehu and Dagaz thread versions and the last edits (steeper branch, shorter tails, no beads) were never seen by judges. | Low value, because the owner rejected thread-built runes. Skip unless the owner reopens the Norse direction. |

## Undecided by the owner

| Open point | What would settle it |
| --- | --- |
| The tone of the Glass coin (frost, ink, dusk, prism). The owner accepted the body d9-a, and the notes say frost is the calm pick, but no explicit owner word on the tone appears. | One question to the owner with the four tones on one sheet, or a record that d9-a with frost is accepted. |
| The reasons for the choice of the Spindle over the panel leaders. The owner picked the drawing; the reasons are not recorded. | Record the owner reason when the owner next reviews the icon set. |
| Mint and green. The owner allowed teal at the lit end of a thread ("нет, для конца нити разрешено", 2026-12-06). Open: whether the ban on mint and green still holds for the primary icon apart from the lit thread end, and whether mint over a longer length of a thread is allowed. | An owner answer. |
| Whether a stronger mark at 29 and 40 px is wanted for the Spindle (the threads merge into a soft blot). | An owner decision after a 29 and 40 px sheet. A heavier-weight variant is the lever. |
| Whether the Spindle or any icon should appear in the Mac app. Currently no, because macOS has no alternate icon of an installed app. | An owner decision. A different feature (a Dock icon at run time) was rejected as different behaviour. |
| The dollar sign names one currency and the app is not US-only. No currency-neutral sign beat it. The Plain coin is the answer for people who want no sign. | An owner decision, or a new blind sign round with a currency-neutral candidate. |
| The status of the through-glass direction with 6 to 7 thicker threads ("Да, 6–7 нитей", 2026-12-06). No accepted drawing exists. The owner then picked the Spindle, a thread-only drawing, and the sessions of the through-glass work are finished with no icon in the app. The flat lens stays in reserve (see [Candidates in reserve](#candidates-in-reserve)). Open: whether the owner wants this direction continued. | The owner statement that the direction is closed or open. |
| The general rule for threads and the canvas edge. In an icon with an object (the coin), threads run from edge to edge and pass behind the object (measured finding, 18 of 18 readers). Brief v2 says "nothing cut by the tile edge" (a rule of the coordinator for new alternate icons). The Spindle has no object and its ends fade inside the canvas. No owner statement decides a general rule. | An owner ruling. See [Conflicts between sources](readings.md#conflicts-between-sources). |
| Whether the owner accepts the structure "Spindle as third icon, nothing replaced". It is a default of the coordinating session, not an owner statement. | An owner statement. |

## Method limits

| Open point | What would settle it |
| --- | --- |
| Judges were never calibrated against a real system icon in the same sheet layout. "Draft" may be the ceiling of the method (7 of 7 judges said it for the lens). | Add a real system icon as a control on every sheet and compare its scores with the candidate scores. |
| Blind readers know the app is financial and see folder names. No clean protocol was tested. | Give readers neutral file names, no project instructions and no captions, with one variant per reader. |
| Panel numbers come from images. Hex values are estimates. The 60 px calls used enlarged 4x tiles. No 29 px silhouette test was run in the coin rounds. | Render at real size with ictool and measure pixels. Run the silhouette test of the toolkit at 29 px. |
| The final passes of the coin (f1, k1-b, n2-m) were judged by eye or by 5 judges, not in a full blind round. Faults not shown as resolved: Tinted dark sign tone on tone at 60 px, faint threads across the Clear face, a dark lip like a bezel, a font-like glyph. | Run a full blind round on the shipped documents and list each fault as fixed or open. |
| The ragged stair at the thread head at 60 px and the stranger reading "lens or timer" have no closing result. | A new small-size layer (fixed 11 px weight, pitch on multiples of 24 or 28 px) was proposed and never built. Build it and test it, or accept the limit and record it. |
| The audit covered an earlier six-mark family (near-black ground, pale coin) and was never run again on the final Glass coin. | Run the six-lens audit again on the shipped documents. |
| The reader counts and boards of the evaluation, and the claim that the sent sheet equals the judged sheet, were not verified by the auditors. | Keep a copy of the exact judged file next to the sent file and compare hashes. |
| Round summaries i to s are dated by write time, not by design order. File times are local time (UTC+4) and chat times are UTC (an inference of the coordinator). | Use the dates in [History of the primary icon](history-primary.md). Do not build an argument on a clock time. |
| Owner words in the sub-session feedback rounds F1 to F4 are known only through agent summaries. Owner words for the Spindle weight, fades and head are not recorded: the design table gives values and reader reasoning only. | Ask the owner, or read the transcripts of those sessions. |
| The exact request that started the sign rounds (2026-12-05), and whether it reopened the hourglass question, is known only from file times. | Read the coordinator transcript of that day. |
| The Tinted dark sign lift (#7A5FD0 on #4B3A92) is unverified. | Render with the proposed values. Measure the ratio and the 60 px read. |
| Whether the y panel variant A (frosted glass coin with struck rim) was built, and how it relates to the final coin. | Compare the numbers of variant A with the shipped layers. |
| The reasons for the script names "rejected-magnifier" and "rejected-plumb" are inferred from docstrings and reads. | None needed. Treat it as a note. |
| No test shows whether the crest (C10) reads as a question mark for real users. | A reader round with the crest only. |
| The judges and the blind numbers of time round 1 (sunbars, fanlight, sweep, shell) are not recorded. | None needed. The owner reaction is the record. |
| Apple sources. The exact wording of the HIG app-icons page was read only through summaries. It is not known whether the limit of four in Icon Composer counts groups or layers per group, how far a pre-rendered light layer with glass off may go, or whether the tilt shimmer of iOS 27 is really removed (a beta 1 report, low confidence). It is not known whether a hand redraw of a generated reference counts as authorship. There is no independent test of image-model-to-vector quality and no third-party Liquid Glass icon teardown. The finance category look rests on weak or gated sources (the SplitMetrics study is gated, the figure of 45 percent blue has no source). Monarch and Copilot icons were not seen. | Read the HIG page in full. Test the limit in Icon Composer. Check the icon on the iOS 27 release. Take legal advice on authorship. Look at the competitor icons on a device. |
| Near-black ground against a deep blue-violet ground in the Dark appearance. The owner fixed the ground, but the device comparison was not done. | A device comparison in Dark. |

## Tool unknowns and repository gaps

| Open point | What would settle it |
| --- | --- |
| The lip width of the Glass coin: a thin lit lip (c7-a) or a 30 px lip (c7-d). The final value in the shipped file is not stated in the sources. | Read the shipped layers, then measure the lip at 60 px. |
| How the thread-to-coin tangent and the 12.5 px gap were set in `App/VeyrandiCoin.icon`. | Measure the shipped layers. |
| The generators (`build.py`, `sketch.py`, `render.sh`, `sheet.sh` and the toolkits) live only under `.local-output/icon-research` in the main checkout. They are not in Git, so no committed source can regenerate the SVG layers. Old render folders were deleted for disk space (557 folders of rejected variants, with owner consent; 30 stay). | Decide whether to commit a generator for the Spindle and the coins, or accept that old candidates need a rebuild. |
| The Mono > Options control that the Apple guide names was absent in Icon Composer 27.0 (build 129) in both copies when it was tested on 2026-10-09, so the Tinted on/off combinations stayed unverified. On 2026-12-06 the standalone copy is version 27.0 (build 129) and the copy in Xcode is version 27.2 (build 143). | Test in the Icon Composer of the selected Xcode. |
| The preview image sets (`AppIconDollarSign`, `AppIconNoSign`, `AppIconSpindle`) are manual copies of the Default rendition. The unit test `eachIconHasItsPreviewImageSet` checks only that each icon has an image set with its files. No check compares the pixels with the documents, because ictool is not in the CI image. | Add a local check, or keep the export step in the procedure. |
| Evidence files point to working output in worktrees that are removed after the merge. After the merge, the ictool exports, the build logs and the UI test logs of the coin and choice changes are gone. Only the Home Screen captures of the Glass coin remain. | Copy exports to a durable place, or restate the key numbers in the evidence file before the worktree is removed. |

## Candidates in reserve

| Candidate | State | What would settle it |
| --- | --- | --- |
| Flat lens (`new-time/lens.icon`, build 8, with `lens_icon.py` and the sheet `lens-build8.png`, all local) | The reserve candidate. The owner answered "Да, передать" and the lens was handed over to the coordinator. The owner never requested it and it is not installed. 8 builds; 7 of 7 judges said draft; Default and Dark pass, Clear and Tinted fail. | An owner decision after a sheet beside the Spindle, or drop it. Judges asked for 2 to 3 very thick threads or a filled lens with no threads, and neither was tested. |
| Hybrid of C09 (few thick threads, one clean lens) and C10 (one gesture, one blue accent thread) | Proposed by the critic of the evaluation. Never drawn. The coordinator advised a related hybrid, "Гребень сквозь стекло", and the owner picked the Spindle instead. | Draw one new round and test at real 60, 40 and 29 px in Default, Dark, Clear and Tinted beside system icons. |
| C10 crest in colour without glass | The fallback of the critic if glass still reads as optics. The crest has no tie to money. | A reader round and an owner decision. |
| Arm ring of gathered threads | Called minimal and calm. The best of round B and below the finish of a system icon. | A new round in the current rules (the owner closed the role of glass as a container). |
| Smoked slate coin (variant C) and clear lens coin with a dished field (variant B) | Fallbacks of the y panel. Not built as far as the sources say. | Use only if the pale coin vanishes on the pale page. |
| Receipt sign (expense, no country) and the split-bar dollar (lighter drawing) | Alternatives to the dollar sign. The receipt read as a pasted document. | A new sign round if the owner rejects the dollar. |
| Square hole sign (sg-hole) | The quietest sign, but a failure on meaning (Home button; the story of the Chinese cash coin is unknown to the viewers). | Keep it as an idea source only. |
| Candidate objects for a thread icon (threaded glass bead, spool with one strand leaving, folded ribbon and the others of [the list](readings.md#candidate-objects-and-likeness-traps-for-a-thread-icon)) | Not drawn. No source ranks them. The skeptic of the research would test the threaded bead, the spool and the folded ribbon first. | A sketch sheet that checks each likeness trap of the same list. |
| Thread-built coin (wound-t1, t2, t3) | Dropped before refinement. | Low value, because the owner rejected thread-built forms. |
| Thread layout A (crossed sweeps) of round t | Built first. Layouts B and C are not recommended. | Use only inside a new coin round. |
| Sunstone and Norse object drafts (`sunstone.icon`, `obj_sunstone.py`) | Rejected drafts that remain as files. | None. They are history. |
| Shared `supported-platforms` and a Mac look check | Proposed by the Apple-rule audit. | See the Mac row above. |
