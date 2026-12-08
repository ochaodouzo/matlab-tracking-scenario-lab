# TrackingSequence-v1

Schema version **1.0** fixes the units, scan indexing and meaning of each field below. The schema version and generator version are independent. A breaking protocol change requires a schema version increment.

| Path | Contract |
| --- | --- |
| `meta.schemaVersion`, `meta.generatorVersion` | Strings `"1.0"` and `"0.1.0"` in this release. |
| `meta.frame`, `meta.stateLayout` | `"Cartesian2D"` and `"[px; py; vx; vy]"`. Both axes increase in the usual Cartesian directions. |
| `meta.units` | `position="m"`, `time="s"`, `velocity="m/s"`, `measurement="m"`. |
| `meta.measurementDimension` | 2. The public linear map `sensor.H` specifies the measurement coordinates. |
| `meta.seed`, `meta.randomStreams`, `meta.config` | Master seed, generator/normal transform/substream map, and the complete input configuration including the private candidate roster. Together with the generator version these reproduce the sequence on the same MATLAB release. |
| `time` | 1-by-K double row in seconds, starting at zero with fixed positive spacing. MATLAB cell indices start at 1. |
| `measurements` | 1-by-K cell row. Each entry is 2-by-N, one measurement per column. Use `zeros(2,0)` for an empty scan. Columns are shuffled independently of the sensor process. |
| `truth` | 1-by-K cell row of struct rows with fields `id` and `x`. Each state is a 4-by-1 double. An empty scan has a typed 1-by-0 struct array. IDs remain stable through the target's lifetime. |
| `oracle` | 1-by-K cell row. Each 1-by-N double row is aligned with the measurement columns. Zero denotes clutter. A positive value is the ID of a live target that generated that measurement. Empty is `zeros(1,0)`. |
| `sensor` | Public `H`, `R`, `Pd` (nominal default), `fov`, `clutterBounds`, `clutterRate` and scalar in-rectangle `clutterIntensity`. FOV uses true position. Clutter bounds use measurement coordinates. |

## Import and evaluation

```matlab
addpath('src')
sequence = ttscenario.loadSequence('assets/demo_sequence.mat');
Z = sequence.measurements;       % pass to a tracker
t = sequence.time;
sensor = sequence.sensor;
% A tracker can also use a separately specified motion or birth prior.
```

The simulator and evaluator can access `truth`, `oracle` and the replay configuration. Tracker inputs consist of `measurements`, `time`, independently public model/sensor parameters and legitimate priors. Passing the entire sequence exposes the true birth schedule, IDs and initial states through `meta.config`. The default detection probability published in `sensor` may differ from the private probability of an individual source.

The MAT adapter also accepts a minimal v1 evaluation sequence with the required schema/frame/layout, position/time units, truth, oracle, measurements and a strictly increasing time row. Replay metadata is optional on import. An omitted sensor map implies direct Cartesian position measurements for plotting. An alternative linear map must be supplied as `sensor.H`.

Tracker outputs travel in a separate struct. `result.estimates{k}` is a struct array with state `x` and optional `id`, covariance `P`, and `existence`. Optional diagnostics use `result.diagnostics{k}`. The producing method documents whether its IDs have persistent meaning. P1 produces the observation sequence and evaluation truth.
