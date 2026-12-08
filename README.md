# MATLAB Tracking Scenario Lab

Generate repeatable ground truth and measurement sets for 2-D point-target tracking. Each scan includes the true states, a shuffled measurement matrix, and a separate source-ID row for evaluation. Runs on base MATLAB R2023b.

[简体中文](README.zh-CN.md) · [Data schema](docs/TrackingSequence-v1.md) · [Model specification](docs/spec.md) · [Local acceptance results](docs/acceptance.md)

![Two crossing trajectories with noisy detections and uniform clutter](assets/crossing.gif)

## Quick start

Open the repository root in MATLAB. The first line writes the MAT file and static figure. The next two lines display the sequence.

```matlab
sequence = run_demo();
addpath('src')
ttscenario.plotScenario(sequence);
```

The bundled [crossing MAT file](assets/demo_sequence.mat) and [PNG](assets/crossing.png) use seed 42. To load another copy of the data, call `ttscenario.loadSequence('outputs/demo_sequence.mat')`.

## Generate your own sequence

```matlab
addpath('src')
cfg = trackingScenarioConfig("crossing");
cfg.numSteps = 100;
cfg.dt = 1;
cfg.Pd = 0.90;
cfg.clutterRate = 10;
sequence = ttscenario.generate(cfg,42);
save('my_sequence.mat','sequence')
```

States have the order `[px; py; vx; vy]`. Measurements are 2-by-N in metres. A live source has one independent chance to be detected at each scan. Each detection follows the linear Gaussian model in `H` and `R`. The clutter rate is the expected count per scan over `clutterBounds`. Its in-rectangle spatial density is available as `sequence.sensor.clutterIntensity`. Simulator draws use six named substreams and leave the global RNG state intact. [Model equations and conventions](docs/spec.md)

For a tracker, pass `sequence.measurements`, `sequence.time`, public sensor parameters and your chosen priors. Use `truth` and `oracle` for evaluation. The replay configuration includes hidden initial states and source IDs. [Interface and information boundary](docs/TrackingSequence-v1.md)

## Four worked examples

Run `addpath('examples')`, then call a function from the table. A call without output opens a plot. Assign the result to a variable for a headless run.

| Function | Seed | Observation to check |
| --- | ---: | --- |
| `example_straight` | 7 | The true position agrees with the initial position plus velocity times elapsed time. |
| `example_crossing` | 42 | At scan 41 both sources reach (300, 200) m with distinct velocities. |
| `example_maneuver` | 17 | Acceleration commands start on the outgoing intervals of scans 17, 32, 44 and 61. |
| `example_dense_birth` | 73 | Eight scheduled candidates undergo probabilistic birth and survival. Use `cellfun(@numel,s.truth)` for the realized count curve. |

## Verification

```matlab
assertSuccess(runtests('tests'))
addpath('examples')
report = run_statistical_audit();
```

The audit compares a 5,000-scan realization to model expectations using tolerances fixed before the run. The repository includes the [observed values](docs/statistical-consistency.md), [test and file inventory](docs/acceptance.md) and [R2023b CI workflow](.github/workflows/test.yml).

## Scope and citation

v0.1.0 supports one synchronous, linear 2-D sensor, point targets and a finite roster of Bernoulli birth opportunities. Process noise is a random acceleration held for one scan interval. Exact replay is tested on the same release and platform. Plotting uses evaluation labels to distinguish detections and clutter.

Cite **MATLAB Tracking Scenario Lab contributors, MATLAB Tracking Scenario Lab, v0.1.0 (2026)**. The code is under the MIT License. [Citation metadata](CITATION.cff) · [License](LICENSE) · [Model and software references](THIRD_PARTY_NOTICES.md)
