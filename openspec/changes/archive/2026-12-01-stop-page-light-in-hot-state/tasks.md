# Tasks

## 1. Rule

- [x] 1.1 `LumenLoop.Conditions` holds the six stop conditions, and `LumenLoop.runs` and `LumenLoop.Hero` are removed
- [x] 1.2 `LumenPageBackdrop` reads the thermal state and its changes
- [x] 1.3 A hold on the hem sends no ring while the light is still

## 2. Checks

- [x] 2.1 `LumenLoopTests` covers each combination of the six stop conditions with the one rule, and the copy of that test in `LumenHeroKitTests` is removed
- [x] 2.2 Lint, the targeted tests, and the specification check pass
- [x] 2.3 On the Simulator with the thermal pressure level of the system set to heavy: the light of the Overview root is still, and it moves again after the level returns to nominal

## 3. Documents

- [x] 3.1 The Lumen foundation, the design system record, the test guide, and the research record state the rule
