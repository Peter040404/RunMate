# RunMate Personalisation and Validation

## Design principle

RunMate personalises only where an input has a defensible relationship with an
output. It does not assume that two runners need different coaching solely
because they selected different sexes.

| Input | Current use | Reason |
|---|---|---|
| Body weight | Running calorie estimate | Energy cost scales with body mass and distance |
| Height | Context for measured average step length | Height alone is not used to prescribe a universal cadence |
| Sex | Optional descriptive profile field | It does not change coaching without a validated rule |
| Run type | Voice cues, pace interpretation and recommendations | Different sessions have different purposes |
| Actual cadence and pace samples | Post-run analysis | Recommendations should use observed running data |

## Transparent energy estimate

RunMate uses:

`estimated kcal = body weight (kg) × distance (km) × 1.0 kcal/kg/km`

The coefficient is configurable in `RunningEnergyEstimator`. The result must be
described as an estimate, not a laboratory measurement. The saved run stores the
body weight used so that an examiner can reproduce the calculation later.

Reference background:

- Brueckner et al., energy cost per unit body mass and distance:
  https://pubmed.ncbi.nlm.nih.gov/1893899/
- Taboga et al., mass-specific energy cost of running:
  https://pubmed.ncbi.nlm.nih.gov/22457012/

## Session-specific interpretation

| Run type | Expected effort | Pace consistency interpretation | Voice emphasis |
|---|---|---|---|
| Easy | Conversational and relaxed | Stable effort is encouraged | Relaxed effort and controlled breathing |
| LSD | Conversational endurance | Sustainable pacing is encouraged | Patience, hydration and saving energy |
| Tempo | Controlled, comfortably hard | Stable work-section pace is important | Avoid sprinting; hold controlled effort |
| Interval | Hard repetitions plus recovery | Whole-run variation is expected and is not automatically a failure | Controlled repetitions and respecting recovery |

The talk test is a practical intensity guide. Evidence that it can regulate
exercise intensity is available at https://pubmed.ncbi.nlm.nih.gov/25536539/.
Auditory pacing should be treated as guidance rather than proof of improved
performance. Relevant studies include:

- Step-based auditory pacing: https://pubmed.ncbi.nlm.nih.gov/32370091/
- Cadence-matched auditory cues: https://pubmed.ncbi.nlm.nih.gov/23951000/

## How to demonstrate correctness

### Unit verification

1. Feed known weight and distance values into `RunningEnergyEstimator`.
2. Recalculate the equation manually.
3. Verify that invalid inputs cannot create negative or infinite values.
4. Feed the same inconsistent pace pattern as Easy and Interval runs.
5. Verify that Easy can receive a pace-control warning while Interval receives
   an interval-structure explanation instead.
6. Verify legacy records load as Easy runs without losing their original data.

### Field validation

Do not fabricate the results. Recruit participants or perform repeated trials
according to the approved FYP method.

| Trial | Weight | Height | Sex (optional) | Run type | Reference distance | RunMate distance | Manual steps | RunMate steps | Reference cadence | RunMate cadence |
|---|---:|---:|---|---|---:|---:|---:|---:|---:|---:|
| 1 | | | | | | | | | | |

Calculate:

- Absolute distance error = `abs(RunMate - reference)`
- Distance percentage error = `absolute error / reference × 100`
- Step percentage error = `abs(detected - manual) / manual × 100`
- Cadence absolute error = `abs(RunMate cadence - reference cadence)`
- Mean error and standard deviation across repeated trials

### Recommendation validation

Create a decision table in which each transparent IF-THEN rule has at least one
positive and one negative case. Record expected output, actual output and
pass/fail. Ask a running coach or qualified reviewer to assess whether the
wording is understandable and safe; this validates usability and content, while
unit tests validate implementation consistency.

## Claim boundaries

- RunMate estimates, rather than medically measures, calories and cadence.
- Height and sex do not prove fitness, performance or injury risk.
- A universal cadence target is not prescribed.
- Tempo effort cannot be confirmed as physiological lactate threshold without
  heart-rate, lactate or laboratory testing; the app uses a practical session
  label and controlled-effort guidance.
- Voice feedback is intentionally occasional to reduce distraction.
