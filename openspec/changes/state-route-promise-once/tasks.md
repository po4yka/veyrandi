# Tasks

## 1. Route promise slice

- [x] 1.1 Observe failing template tests for the sentence counts (Settings, review sheet, failure banners, second attempt, unavailable and canceled, Russian). Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_route_promise.py'` fails on the review sheet, the key banner, and Russian.
- [x] 1.2 Remove the review sheet foot and the key banner sentence; pass the new module and the neighbor modules, changing two expectations in `test_root_mockup_p1.py` on purpose.

## 2. Acceptance

- [x] 2.1 Update the root handoff with the surfaces that keep and lose the sentence and the native candidate; run strict validation and `git diff --check`; record evidence. Browser rendering is not run.
