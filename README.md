# 弈 · 中国象棋

一款原生 macOS 中国象棋 App：你与 **Pikafish（皮卡鱼）** 对弈。Pikafish 是当前最强的开源中国象棋引擎之一，以独立 UCI 进程运行，界面、规则和交互由 SwiftUI 实现。

## 功能

- 完整中国象棋走子规则：马腿、象眼、炮架、九宫、飞将、将军、将死、困毙。
- 中文棋谱、悔棋、提示、棋盘翻转、认输、新局。
- 棋盘方向：我方始终在上（执红执黑都一样），电脑方在下；可手动翻转。
- 五档难度：入门 / 业余 / 高手 / 大师 / 特级大师。
- 最高难度使用多线程 Pikafish 全速搜索；默认特级大师每步 5 秒，可调到 20 秒。
- 原生木质棋盘、落子动画、深色模式适配。
- 走棋、吃棋木质音效，可在设置中关闭。
- 关闭最后一个窗口即退出 App。
- 引擎思考时显示深度、评分，支持思考中悔棋且不会应用过期结果。

## 环境

- macOS 14 或更高（开发机为 macOS 27 / Apple Silicon）。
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

`dist/弈.app` 使用本地 ad-hoc 签名，仅用于本机运行。

开发时可直接编译和运行测试：

```bash
swift build
swift test
```

也可以直接用 Xcode 打开 `Package.swift`。注意：裸 SwiftPM 可执行文件不是完整的 `.app` bundle，macOS 可能将其识别为后台进程；要查看完整界面请使用 `Scripts/build-app.sh` 产出的 `dist/弈.app`。

## 引擎与难度

Pikafish 以 UCI 子进程运行，不链接进 App。`Scripts/fetch-engine.sh` 固定使用：

- 引擎：`Pikafish-2026-09-06`（commit `4c17cee11f888ae1d48a9494f2e2239f019f0a1f`）
- 权重：同版本官方 release 中的 `pikafish.nnue`，SHA256 校验后使用

难度映射：

| 难度 | 搜索 |
|---|---|
| 入门 | 深度 1，MultiPV 3 随机选 |
| 业余 | 深度 4 |
| 高手 | 深度 8 |
| 大师 | 每步 2 秒 |
| 特级大师 | 默认每步 5 秒，可调 3/5/10/20 秒 |

线程默认取性能核数量（当前机器 4），哈希默认 512 MB。线程/哈希改动在下次启动 App 时生效。

## 工程结构

- `Sources/XiangqiCore`：棋盘、FEN、走法、攻击判定、中文记谱、局面与胜负规则。
- `Sources/XiangqiEngine`：UCI 协议解析和 Pikafish 子进程客户端。
- `Sources/XiangqiGame`：难度、设置、引擎定位、游戏流程 ViewModel。
- `Sources/XiangqiApp`：SwiftUI 界面。
- `Tests/`：核心规则 Perft、记谱、局面、UCI、游戏流程和真实引擎集成测试。

## 规则说明

v1 采用三次重复局面判和、120 个半回合无吃子判和；不做裁判级“长将/长捉”裁决。这是有意的规则简化，适用于人机对弈，不宣称符合正式竞赛裁判标准。

## 许可

本项目仅用于本人本地使用，不公开分发，不面向 Mac App Store。

- Pikafish：GPLv3，见 `Vendor/Pikafish/LICENSE`。
- NNUE 权重：ODbL，见 `Vendor/Pikafish/NNUE-License.md`。
- 完整第三方说明见 `THIRD_PARTY_NOTICES.md`。

如果日后公开分发，必须重新评估 GPLv3 合规、源码提供、第三方声明和签名/公证流程。
