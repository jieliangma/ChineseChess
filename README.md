# 弈 · 中国象棋

[![License: GPL-3.0](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg)](#环境)
[![Swift](https://img.shields.io/badge/Swift-6.0%2B-orange.svg)](https://swift.org)

一款原生 macOS 中国象棋 App：你与 **Pikafish（皮卡鱼）** 对弈。Pikafish 是当前最强的开源中国象棋引擎之一，以独立 UCI 进程运行，界面、规则和交互由 SwiftUI 实现。本项目以 GPL-3.0 开源。

![弈 · 中国象棋](Resources/Screenshot.png)

## 功能

- 完整中国象棋走子规则：马腿、象眼、炮架、九宫、飞将、将军、将死、困毙。
- 中文棋谱、悔棋、提示、棋盘翻转、认输、新局。
- 玩家执红先手，红方在棋盘下方、黑方在上方；可手动翻转棋盘。
- 五档难度：入门 / 业余 / 高手 / 大师 / 特级大师。
- 最高难度使用多线程 Pikafish 全速搜索；默认特级大师每步 5 秒，可调到 20 秒。
- 原生木质棋盘、落子动画、深色模式适配。
- 走棋、吃棋木质音效，将军与禁走（走完会被将军）语音提醒，可在设置中分别关闭。
- 关闭最后一个窗口即退出 App。
- 引擎思考时显示深度、评分，支持思考中悔棋且不会应用过期结果。

## 环境

- macOS 14 或更高。
- Xcode 27 或对应 Swift 6.4 工具链。
- 仅构建 arm64；不包含 Intel 构建。
- 网络用于首次下载/编译 Pikafish。

## 构建与运行

```bash
# 1. 编译 Pikafish 并准备匹配的 NNUE（首次可能需要几分钟）
Scripts/fetch-engine.sh

# 2. 构建可双击运行的原生 App
Scripts/build-app.sh

# 3. 打开
open dist/弈.app
```

也可以直接运行 `./setup.sh` 一次完成引擎准备和 App 构建。

`dist/弈.app` 使用本地 ad-hoc 签名，仅用于本机运行；公开分发前请自行完成开发者签名与公证。

### GitHub Actions 打包

CI 的 `Package macOS App` 任务会在推送、Pull Request 和手动触发时构建 Release 版 `弈.app`，把带校验文件的 `Yi-macOS-arm64.zip` 上传为 Actions Artifact。推送 `v` 开头的标签（例如 `git tag v1.0.0 && git push origin v1.0.0`）时，同一个 zip 还会自动附加到对应的 GitHub Release。

由于产物只做了 ad-hoc 签名、未经开发者签名与公证，首次从网络下载后需在「系统设置 → 隐私与安全性」中点击「仍要打开」，或执行：

```bash
xattr -dr com.apple.quarantine 弈.app
```

开发时用 Xcode 打开 `Yi.xcodeproj`，选择 `Yi` scheme 后直接运行即可；命令行构建：

```bash
xcodebuild -project Yi.xcodeproj -scheme Yi build
```

`Scripts/build-app.sh` 内部调用 `xcodebuild` 生成 Release 版本，由工程的 `Bundle Pikafish` 构建阶段（`Scripts/bundle-engine.sh`）把 Pikafish、权重和许可证打包进 App，并输出到 `dist/弈.app`。

### 测试

```bash
xcodebuild -project Yi.xcodeproj -scheme Yi test
```

也可以在 Xcode 中按 ⌘U 运行全部测试。

需要真实引擎的集成测试会在 `Vendor/Pikafish/pikafish` 不存在时自动跳过；先运行 `Scripts/fetch-engine.sh` 可启用完整测试。

## 引擎与难度

Pikafish 以 UCI 子进程运行，不链接进 App。`Scripts/fetch-engine.sh` 固定使用：

- 引擎：`Pikafish-2026-09-06`（commit `4c17cee11f888ae1d48a9494f2e2239f019f0a1f`）
- 权重：同版本官方 release 中的 `pikafish.nnue`，SHA256 校验后使用

开发时可以用环境变量 `YI_ENGINE_DIR` 指向包含 `pikafish` 和 `pikafish.nnue` 的目录，覆盖默认查找顺序（App 内置资源 → 仓库 `Vendor/Pikafish`）。

难度映射：

| 难度 | 搜索 |
|---|---|
| 入门 | 深度 1，MultiPV 3 随机选 |
| 业余 | 深度 4 |
| 高手 | 深度 8 |
| 大师 | 每步 2 秒 |
| 特级大师 | 默认每步 5 秒，可调 3/5/10/20 秒 |

线程默认取性能核数量，哈希默认 512 MB。线程/哈希改动在下次启动 App 时生效。

## 工程结构

- `Yi.xcodeproj`：Xcode 工程（`XiangqiCore` / `XiangqiEngine` / `XiangqiGame` 静态库模块、`Yi` App target、三个测试 target 和共享的 `Yi` scheme）。
- `Sources/XiangqiCore`：棋盘、FEN、走法、攻击判定、中文记谱、局面与胜负规则。
- `Sources/XiangqiEngine`：UCI 协议解析和 Pikafish 子进程客户端。
- `Sources/XiangqiGame`：难度、设置、引擎定位、游戏流程 ViewModel。
- `Sources/XiangqiApp`：SwiftUI 界面。
- `Tests/`：核心规则 Perft、记谱、局面、UCI、游戏流程和真实引擎集成测试。

## 规则说明

v1 采用三次重复局面判和、120 个半回合无吃子判和；不做裁判级“长将/长捉”裁决。这是有意的规则简化，适用于人机对弈，不宣称符合正式竞赛裁判标准。

## 贡献

欢迎提交 Issue 和 Pull Request，详见 [CONTRIBUTING.md](CONTRIBUTING.md)。参与本项目即表示同意遵守 [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)。

## 致谢

- [Pikafish](https://github.com/official-pikafish/Pikafish)：中国象棋引擎。
- [Pikafish Networks](https://github.com/official-pikafish/Networks)：NNUE 权重与训练数据。

## 许可

本项目以 [GNU General Public License v3.0](LICENSE) 发布，Copyright (C) 2026 马杰亮。

- Pikafish：GPLv3，见 `Vendor/Pikafish/LICENSE`。
- NNUE 权重：使用受 `Vendor/Pikafish/NNUE-License.md` 约束（禁止未经许可的商业使用）；权重不随仓库提交，由 `Scripts/fetch-engine.sh` 从官方 release 下载并校验 SHA256。
- 完整第三方说明见 `THIRD_PARTY_NOTICES.md`。

如果你分发打包好的 `.app`（其中包含 Pikafish 可执行文件），需要同时满足 Pikafish 的 GPLv3 义务（随附许可证并提供对应源代码）。`Scripts/fetch-engine.sh` 固定了引擎版本和 commit，可作为源码获取指引。此外，NNUE 权重受其自身许可约束，未经许可不得用于商业用途。
