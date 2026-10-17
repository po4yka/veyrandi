# Tasks

## 1. Voice stage slice

- [x] 1.1 Observe a failing template test for the stage, the captions, the heard marks, the Analyze count, the cloud route, hidden mode, and Russian. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_voice_stage.py'` fails on the disc button and the missing marks.
- [x] 1.2 Make the disc a stage, add the captions, the marks, and the count (EN and RU); pass the same test and `test_root_mockup_records.py`.

## 2. Acceptance

- [x] 2.1 Render idle, listening, and the transcript in the browser (light L) and record them; update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.
