# P1 v0.1.0 本地验收

验收环境为 Windows 64 位，MATLAB 23.2.0.2365128 (R2023b)。数值测试使用 `matlab.unittest`，以恢复默认路径的独立批处理进程启动。所有文件路径均相对于仓库根目录。

| 检查 | 本地结果 | 复核依据 |
| --- | --- | --- |
| 单元测试 | 37 项通过，失败 0，未完成 0 | `TestGeneration` 19 项，`TestConfigAndIO` 15 项，`TestCalibration` 3 项 |
| 四个入口 | 每个示例生成 80 帧，协议校验通过 | 默认种子依次为 7、42、17、73 |
| 固定种子重放 | 全字段一致，延长仿真也保持原有帧的前缀 | `sameSeedReplaysAllFields`、`horizonExtensionPreservesThePrefix` |
| 检测、杂波与噪声 | 5,000 帧、3,556 个检测、20,128 个杂波点，13 项全部通过 | [逐项实测值、模型值及绝对容差](statistical-consistency.md) |
| 交汇演示 | 种子 42，第 41 帧、40 s，两目标同处 (300, 200) m | 轨迹速度分别为 (6, 3) 和 (−6, 3) m/s |
| 输出 | MAT 数据可回读，静态 PNG 可打开，GIF 可读出 16 帧 | [MAT](../assets/demo_sequence.mat) · [PNG](../assets/crossing.png) · [GIF](../assets/crossing.gif) |
| 依赖 | `matlab.codetools.requiredFilesAndProducts` 分析 24 个 MATLAB 源文件、示例和测试，仅报告 MATLAB | 预置场景、统计检查与演示均通过实际运行 |
| 远端 CI | 工作流已配置。GitHub 托管运行待验证 | [R2023b 工作流](../.github/workflows/test.yml) |

## 复现命令

在仓库根目录的终端中，可分别执行以下命令。

```sh
matlab -batch "restoredefaultpath; run_demo"
matlab -batch "restoredefaultpath; r = runtests('tests'); assertSuccess(r)"
matlab -batch "restoredefaultpath; addpath('examples'); run_statistical_audit; make_readme_preview"
```

默认示例输出为 `outputs/demo_sequence.mat`、`outputs/crossing.png`。统计和预览脚本写入 `outputs/statistical-consistency.md`、`outputs/crossing.gif`。要在 MATLAB 中检查交汇帧与检测来源，可以直接运行以下语句。

```matlab
addpath('src')
s = ttscenario.loadSequence('assets/demo_sequence.mat');
disp([s.truth{41}.x])
disp(s.oracle{41})
```

## 文件与职责

| 文件或文件组 | 用途 |
| --- | --- |
| `run_demo.m` | 一键生成、保存和绘制 crossing |
| `src/trackingScenarioConfig.m` | 四个可编辑预置配置及候选出生表 |
| `src/+ttscenario/generate.m` | 六个随机子流、逐帧仿真和协议输出 |
| `src/+ttscenario/makeMotionModelCV.m`、`validateScenarioConfig.m` | 运动矩阵、输入校验及高斯协方差分解 |
| `src/+ttscenario/private/` | `sampleBirthDeath`、`propagateTruth`、`sampleDetection`、`sampleMeasurement`、`samplePoissonClutter` |
| `src/+ttscenario/loadSequence.m`、`validateSequence.m` | MAT 导入，帧结构及来源标签校验 |
| `src/+ttscenario/plotScenario.m`、`checkStatistics.m` | 基础绘图，以及可独立运行的数值实验 |
| `examples/example_*.m`、`examples/private/showPreset.m` | 四个独立示例及其路径初始化 |
| `examples/run_statistical_audit.m`、`make_readme_preview.m` | 重建统计报告和演示 GIF |
| `tests/TestGeneration.m`、`TestConfigAndIO.m`、`TestCalibration.m` | 解析场景、协议与异常、概率模型检查 |
| `assets/`、`docs/` | 固定 MAT 文件、PNG、GIF、模型规格、数据协议与验收证据 |
| `README.md`、`README.zh-CN.md`、`CHANGELOG.md` | 使用方法与版本记录 |
| `LICENSE`、`CITATION.cff`、`THIRD_PARTY_NOTICES.md` | 许可证、软件引用及原始参考资料 |
| `.github/workflows/test.yml`、`.gitignore`、`.gitattributes` | 持续集成与仓库文件规则 |

## 适用边界

固定种子的逐元素一致性在同一实现、MATLAB 版本及平台上验证。统计报告使用一次固定种子实验和逐项五倍标准误容差。可视化使用真实来源标签进行教学标注。二维同步线性传感器、离散区间加速度、有限 Bernoulli 候选出生表的模型假设与计算量见[规格说明](spec.md)。
