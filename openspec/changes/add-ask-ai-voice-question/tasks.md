# Tasks

## 1. Question mode slice

- [x] 1.1 Observe a failing template test for the microphone, the sheet title and dock, the absent Saves to line, Ask on the device route, Ask on a cloud route, the denied state, the Off route, hidden mode, and Russian. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_voice_question.py'` fails on the missing button.
- [x] 1.2 Add the microphone, the question mode of the Voice sheet, and the Ask action (EN and RU); pass the same test and the neighbor modules.

## 2. Contract and handoff

- [x] 2.1 Add the owner decision paragraph to DESIGN.md section 7 and the dated section to the root handoff with the native candidate.

## 3. Acceptance

- [x] 3.1 Run the neighbor modules, strict validation, and `git diff --check`; record evidence.
