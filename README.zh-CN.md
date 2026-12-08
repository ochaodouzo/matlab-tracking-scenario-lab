# MATLAB Tracking Scenario Lab

本程序是面向**多目标跟踪研究**的场景生成器，可在基础 MATLAB R2023b 中生成可复现的二维点目标轨迹真值和传感器量测。研究者可以设置目标运动、出生与消亡时刻，并调整检测概率、量测噪声协方差和泊松杂波率。

例如，生成一次双目标交汇场景，就可以让两个跟踪器处理相同的量测序列，其中每帧的量测列顺序都已打乱。对照真值轨迹，可以比较两者在交汇过程中的位置误差。每条量测另有对应的来源标签，用于核对跟踪器的数据关联结果。

[English](README.md) · [本地验收记录](docs/acceptance.md) · [统计一致性报告](docs/statistical-consistency.md)

在**双目标交汇**场景（种子 42）中，两个目标在第 41 帧到达同一位置。

![双目标交汇场景中的真值、检测与杂波](assets/crossing.gif)

在**单目标机动**场景（种子 17）中，第一段加速度指令在第 17 帧与第 18 帧之间生效，轨迹随之逐渐弯曲。

![单目标机动时逐渐弯曲的真值轨迹，以及周围的检测与杂波](assets/maneuver.gif)

## 一键运行

在 MATLAB 中把当前文件夹切换到本仓库，执行以下命令。第一行会生成 `outputs/demo_sequence.mat` 和 `outputs/crossing.png`。

```matlab
sequence = run_demo();
addpath('src')
ttscenario.plotScenario(sequence);
```

也可直接读取仓库附带的[固定数据](assets/demo_sequence.mat)。

```matlab
sequence = ttscenario.loadSequence('assets/demo_sequence.mat');
k = 41;
Zk = sequence.measurements{k};   % 2×N，单位 m
source = sequence.oracle{k};     % 1×N，0 为杂波，正整数为对应真值 ID
```

## 配置自己的实验

```matlab
addpath('src')
cfg = trackingScenarioConfig("crossing");
cfg.numSteps = 100;
cfg.dt = 1.0;
cfg.Pd = 0.90;
cfg.targets(2).Pd = 0.75;
cfg.clutterRate = 10;
sequence = ttscenario.generate(cfg,42);
```

- 状态顺序为 `[px; py; vx; vy]`，位置单位为 m，时间单位为 s。CV 模型在每个采样区间内保持一次独立抽取的加速度。配置 `accelStd` 的物理单位为 m/s²。
- 出生帧和最后存活帧均包含在生命周期内。每个候选目标在指定出生帧进行一次 Bernoulli 试验，随后在各相邻帧之间进行生存试验。
- FOV 用目标的真实位置判定。目标在视场内按各自的检测概率产生至多一个量测。量测为 `H*x + v`，加噪后可落到 FOV 外。
- `clutterRate` 是整个杂波矩形内每帧的期望点数。矩形内的 PPP 强度等于该值除以矩形面积，矩形外为零。
- 实际跟踪器只接收 `measurements`、`time`、公开传感器参数及合法先验。`truth`、`oracle` 和含真实出生状态的 `meta.config` 供仿真复现或评测使用。

配置的类型与尺寸、命令加速度生效时刻、随机子流编号均有约定。模型当前覆盖单个同步线性传感器和有限候选出生表。[模型规格](docs/spec.md) · [TrackingSequence-v1](docs/TrackingSequence-v1.md)

## 四个示例

先运行 `addpath('examples')`。直接调用示例会出图，用变量接收返回值可无图运行。

| 入口 | 种子 | 核对内容 |
| --- | ---: | --- |
| `example_straight` | 7 | 匀速轨迹与解析位置一致 |
| `example_crossing` | 42 | 两目标在第 41 帧同处 (300, 200) m，速度与身份可区分 |
| `example_maneuver` | 17 | 分段加速度命令叠加区间过程噪声 |
| `example_dense_birth` | 73 | 八个候选目标分批尝试出生，目标数由实际生存过程决定 |

## 复核与引用

```matlab
assertSuccess(runtests('tests'))
addpath('examples')
report = run_statistical_audit();
```

统计脚本将检测率、杂波计数和空间分布、量测残差均值与协方差逐项对照预设容差，结果写入 `outputs/statistical-consistency.md`。固定配置与种子的逐元素复现，以相同 MATLAB 版本、平台和生成器版本为边界。[统计结果](docs/statistical-consistency.md)

软件署名为 MATLAB Tracking Scenario Lab contributors，版本为 v0.1.0，采用 MIT 许可证。引用实验请同时记录配置和种子。[软件引用信息](CITATION.cff) · [算法模型出处](THIRD_PARTY_NOTICES.md) · [许可证](LICENSE)
