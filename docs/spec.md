# Scenario Lab v0.1.0 specification

The generator produces synthetic 2-D point trajectories and position-like measurements for repeatable tracking experiments. The unit of simulation is one scan. All examples use metres and seconds. The core is headless and uses base MATLAB R2023b.

## Entry points

| Call | Contract |
| --- | --- |
| `trackingScenarioConfig(preset)` | Return an editable configuration for `straight`, `crossing`, `maneuver` or `dense_birth`. |
| `ttscenario.validateScenarioConfig(cfg)` | Check the configuration before drawing any random numbers. |
| `ttscenario.makeMotionModelCV(dt,accelStd)` | Return the CV transition `F`, acceleration input matrix `G`, and discrete process covariance `Q`. |
| `ttscenario.generate(cfg,seed)` | Return one [TrackingSequence-v1](TrackingSequence-v1.md) value. |
| `ttscenario.loadSequence(file)`, `ttscenario.validateSequence(s)` | Read the MAT variable `sequence` or validate an existing evaluation sequence. Both check per-scan dimensions and oracle source consistency. |
| `ttscenario.plotScenario(sequence,ax)` | Draw truth projected by the sensor, detections and clutter on the supplied axes. Omit `ax` to open a figure. |
| `ttscenario.checkStatistics()` | Run the fixed-seed audit and return its methods, sample counts and comparison table. |
| `run_demo` | From the repository root, regenerate the crossing MAT file and PNG under `outputs/`. |

## Configuration

| Field | Type and meaning |
| --- | --- |
| `configVersion`, `name` | Version `"0.1.0"` and a nonempty scenario name. |
| `numSteps`, `dt` | Positive integer scan count and positive time interval in seconds. Scan 1 is at 0 s. |
| `accelStd` | Nonnegative scalar, or a 2-by-1 vector, of per-axis random acceleration standard deviations in m/s². |
| `H`, `R` | Finite 2-by-4 linear sensor map and symmetric positive semidefinite 2-by-2 noise covariance in m². The default `H=[eye(2) zeros(2)]` measures position. Custom rows must return Cartesian measurement coordinates in metres. |
| `Pd` | Default detection probability inside the field of view. |
| `fov` | Closed true-position rectangle `[xmin xmax ymin ymax]` in m. |
| `clutterBounds`, `clutterRate` | Rectangle in measurement space and expected number of clutter points per scan over the entire rectangle. The expected 2-by-N array must fit the platform's array size limit. |
| `targets` | Vector of candidate target records. An empty struct array requests a clutter-only sequence. |

Configuration numbers are real, finite doubles. A seed is an integer double from 0 through 2³²−1. Counts, scan numbers and IDs must be exactly representable integers. Each target has these fields.

| Field | Meaning |
| --- | --- |
| `id`, `x0` | Unique positive integer source ID and 4-by-1 state at birth. |
| `birthStep`, `deathStep` | First eligible scan and last allowed live scan, both inclusive. An empty `deathStep` extends through the simulation horizon. A window may lie beyond a shortened run. |
| `birthProbability` | One Bernoulli trial at `birthStep`. Failure removes this candidate for the whole realization. |
| `survivalProbability` | Conditional probability of surviving each transition after birth. A failed trial permanently removes the target. |
| `Pd` | Empty inherits the scene default. A scalar overrides it for this target. |
| `accelerationSchedule` | Rows `[k ax ay]` sorted by strictly increasing scan number. A row starts a commanded acceleration on the interval from scan k to k+1 and holds until changed. Before the first row the command is zero. Use `zeros(0,3)` for CV. |

With no scheduled death, the probability of a candidate being alive at scan k ≥ b is `birthProbability * survivalProbability^(k-b)`. A candidate list with unit probabilities gives an exact lifecycle table. The stochastic birth model is a finite list of independent Bernoulli opportunities. It allows several births in one scan.

## Generative model

Write the state as two position components followed by two velocity components. For interval length Δt,

$$
 F=\begin{bmatrix}I&\Delta t I\\0&I\end{bmatrix},\qquad
 G=\begin{bmatrix}\tfrac12\Delta t^2 I\\\Delta t I\end{bmatrix},\qquad
 x_{k+1}=F x_k+G(u_k+a_k),\quad Q=G\,\mathrm{diag}(\sigma_a^2)G^T .
$$

Here a fresh zero-mean independent Gaussian acceleration is held constant during each interval. Thus changing Δt at fixed acceleration variance changes the physical process model. The maneuver example changes the deterministic command `u_k`. A newborn appears immediately at `x0`. Survival is decided before propagating an existing target to the next scan. The isotropic special case of Q also appears in the numerical example of [Vo and Ma (2006)](https://www.ee.cuhk.edu.hk/~wkma/publications/gmphd_2col.pdf).

An in-FOV target independently generates at most one detection with its configured probability. Outside the FOV the detection probability is zero. A detection is `z=H*x+v`, with independent Gaussian `v` of covariance `R`. The FOV uses true position before measurement noise. The sensor retains every successful detection, including points pushed outside by the noise. The sampler uses a Cholesky factor for positive definite covariance and an eigendecomposition for singular covariance. At the floating-point tolerance, numerically zero negative eigenvalues are clipped to zero.

For clutter rectangle area A, each independent scan has a Poisson count of mean λ and iid positions uniform over the rectangle. The spatial intensity is λ/A inside it in points/(scan·m²), and zero outside. The implementation counts unit-rate exponential interarrival times in a window of length λ. This construction also handles rates at which direct evaluation of exp(−λ) underflows. See [MIT 6.262, Chapter 2, Poisson Processes](https://ocw.mit.edu/courses/6-262-discrete-stochastic-processes-spring-2011/resources/mit6_262s11_chap02/) and [Vo and Ma, 2006, point-measurement and clutter model](https://doi.org/10.1109/TSP.2006.881190).

## Reproduction and acceptance

The master seed initializes six fixed substreams of MATLAB's `mrg32k3a` generator. In substream-number order they are 1 lifecycle, 2 acceleration, 3 detection, 4 measurement noise, 5 clutter, and 6 column permutation. Normal draws use inversion. A change in clutter rate therefore leaves target truth and target-generated observations reproducible when compared by source. See [MathWorks, RandStream](https://www.mathworks.com/help/matlab/ref/randstream.html).

Acceptance covers the four presets, both empty sets, inclusive lifecycle boundaries, endpoint probabilities, random-stream isolation, singular noise, and analytical propagation. A fixed-seed 5,000-scan experiment checks detection probability, Poisson count moments, spatial occupancy and measurement residual moments against predeclared sampling tolerances. The report states the statistic, sample size, reference value, tolerance and observed value for each check.

For the statistical audit, the seed is 271828, the detection probability is 0.72, λ is 4 and the covariance rows are [16, 3] and [3, 9]. Each two-sided tolerance is five model standard errors. Given K scans, the count-mean standard error is √(λ/K) and the unbiased count-variance standard error is √(λ/K + 2λ²/(K−1)). A proportion with reference p has standard error √(p(1−p)/n). Its denominator is all scans for detection and empty clutter, and all clutter points for quadrant occupancy. Given M detections, residual-mean standard errors are √(Rii/M) and sample-covariance standard errors are √((Rii Rjj + Rij²)/(M−1)). These are sampling checks on one fixed experiment. They do not establish a simultaneous confidence level.

With K scans, T scheduled candidates and N total clutter points, the implementation visits O(KT) candidate slots and samples O(N) clutter points in expectation. Each live propagation also scans that target's command list, whose length is at most four in the presets. Output storage scales with the number of scans, live states and observations. This release covers one synchronous linear sensor and 2-D point targets. The lifecycle table and oracle are simulator/evaluation data.
