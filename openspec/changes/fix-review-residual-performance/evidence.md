# Evidence

TDD applies to every item. The three items are performance work, so the first test of each item pins the current results on a realistic input and stays green through the optimization. A wall-clock bound is not asserted, and each scale test carries only the generous `.timeLimit(.minutes(1))` trait. Times come from a debug build with the tests of one run in parallel.

| item | test | command | red | green |
| --- | --- | --- | --- | --- |
