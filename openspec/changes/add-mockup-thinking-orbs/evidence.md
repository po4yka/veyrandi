# Evidence

## Scope

HTML mockup only. Native behavior, Swift tests, Xcode builds, and Simulator gates
are not affected. TDD is applied to the rendered HTML workflow and Canvas adapter;
native integration TDD remains proposed in the handoff. No provider call or
financial change is performed.

## Observed red and green

- Before implementation: `./tools/openspec.sh validate add-mockup-thinking-orbs --strict --no-interactive` passed.
- `python3 -m unittest discover -s tools/tests -p test_root_mockup_orbs.py`:
  `test_processing_cancel_and_outcomes` first failed with “Ask AI must offer the
  explicit processing example”; then passed after the workflow implementation.
- `node tools/tests/orb_player_runtime.cjs` first failed with “The mockup must
  embed its lifecycle-aware library renderer”; then passed. Covers visible,
  offscreen, background, pause, system and review Reduce Motion, resume without
  catch-up, disposal, inactive owner, and DPR cap.
- Extended tests cover all 36 state/size/locale combinations, ignored invalid
  input, engine identity, finite bounded frames, distinct patterns, and motion.
  The first localized assertion expected a different Russian Cancel translation;
  it was corrected to the existing application copy “Отмена”.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_*.py'`:
  208 tests passed, 37.344 s.
- npm 0.3.2 archive SHA-512 matched the published integrity. The unmodified engine
  chunk SHA-256 and exact embedded source are checked by tests.

Logs and browser captures: `.local-output/mockup-orbs/`.

## Browser inspection

On 2026-10-08, served the repository on loopback with
`python3 -m http.server 8765 --bind 127.0.0.1` and inspected the root artifact
in the in-app browser through supported UI controls.

- All nine state selections and 20/64 presets were verified before 18 full-frame
  captures. Inspected `contact-sheet.png`, built from those captures using the
  measured row bounds in `captures.json`: no clipped particle marks or status text.
- Inspected 440 px English/light/L and 375 px Russian/dark/xxL app profiles.
  Status wraps with a visible separate Cancel button. Dark marks remain visible.
  `browser-inline.png` and `dark-ru-large.png` retain the surrounding app context.
- Live connecting captures differ only in the orb rectangle `(144, 464, 208, 520)`.
  Whole-image RGB comparison of paused A/B and review Reduce Motion A/B captures
  is identical. This demonstrates visible frame behavior, not device frame rate.
- Keyboard activation exercised state, size, appearance, language, text size,
  pause, reduced motion, Cancel, failure, and completion controls. The last three
  each removed Canvas immediately; their localized outcome remained visible.
- Browser error/warning log was empty. The accessible tree contains the status
  text once and Cancel separately; the decorative Canvas is absent.
- Initial mouse-driven capture selections were inconsistent after page scrolling;
  those attempts were excluded. Keyboard activation and explicit state checks
  produced the accepted captures. Initial clipped screenshots used document
  coordinates incorrectly; only the later full-frame captures supplied the sheet.

## Final checks and limits

- `./tools/check.sh`: exit 0; 329 tooling tests passed; all Swift package tests
  passed; production line coverage 96.46% meets the unchanged 96.45% floor.
- The native app source, package dependencies, Xcode graph, and snapshot baselines
  are unchanged. No analyzer, app build, or Simulator rerun is needed for this
  HTML-only boundary.
- The controlled adapter test establishes scheduler disposal and elapsed-time
  behavior. Live browser captures establish appearance and visible movement;
  they do not prove native VoiceOver, native input, iPad layout, or device energy
  and frame rate. OS-level Reduce Motion was not changed in this browser run;
  its media-query path is covered by the controlled lifecycle test.
- At the initial local delivery, no commit, push, PR update, or publication was performed.

## Commit closeout

The owner then requested a direct commit on `main` and push to `origin`.
`autoreview --mode local` passed with no actionable P0 findings; its exact-change
TruffleHog scan was clean. The prior passing repository checks remain applicable;
only this closeout note changed after review.
