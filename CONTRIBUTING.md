# 贡献指南

感谢你愿意为「弈 · 中国象棋」做出贡献！本文档说明如何搭建开发环境、运行测试和提交改动。

## 环境要求

- macOS 14 或更高版本
- Xcode 27 或兼容 Swift 6.4 的工具链（可用 `swift --version` 检查）
- Apple Silicon（本项目仅构建 arm64）
- 首次准备引擎时需要网络，以及 `git`、`make`、`curl`、`bsdtar`

## 首次准备

```bash
# 下载并编译 Pikafish（固定版本，首次可能需要几分钟）
Scripts/fetch-engine.sh

# 构建可双击运行的 App
Scripts/build-app.sh
open dist/弈.app
```

Pikafish 的二进制和 NNUE 权重不会提交到仓库，也不会随 clone 下载；请勿把它们加入 Git。

## 开发与测试

```bash
xcodebuild -project Yi.xcodeproj -scheme Yi build
xcodebuild -project Yi.xcodeproj -scheme Yi test
```

也可以直接用 Xcode 打开 `Yi.xcodeproj`，选择 `Yi` scheme 后运行（⌘R）或测试（⌘U）。

- 单元测试覆盖棋盘规则（Perft）、中文记谱、局面判定、UCI 协议和游戏流程。
- `PikafishIntegrationTests` 需要真实引擎；未运行 `Scripts/fetch-engine.sh` 时会自动跳过。
- 提交 PR 前请确保 `xcodebuild -project Yi.xcodeproj -scheme Yi test` 全部通过。
- 开发时可设置 `YI_ENGINE_DIR=/path/to/dir`（目录内需有 `pikafish` 和 `pikafish.nnue`）覆盖引擎查找路径。

## 工程结构

- `Yi.xcodeproj`：Xcode 工程（静态库模块、App target、测试 target 和共享的 `Yi` scheme）。
- `Sources/XiangqiCore`：棋盘、走法生成、攻击判定、记谱和胜负规则（纯 Swift，无 UI）。
- `Sources/XiangqiEngine`：UCI 协议解析与引擎子进程客户端。
- `Sources/XiangqiGame`：难度、设置、引擎定位和游戏流程 ViewModel。
- `Sources/XiangqiApp`：SwiftUI 界面。
- `Tests/`：单元测试与真实引擎集成测试。

## 提交规范

- 使用 [Conventional Commits](https://www.conventionalcommits.org/)：`feat:`、`fix:`、`docs:`、`refactor:`、`test:`、`build:`、`chore:`。
- 一个 PR 聚焦一件事，避免混杂无关改动。
- 新增行为请附带测试；修复 bug 请尽量先补一个能复现问题的测试。
- 不要提交以下生成物：`.build/`、`dist/`、`*.xcodeproj/xcuserdata/`、`Vendor/Pikafish/pikafish`、`Vendor/Pikafish/pikafish.nnue`、`Vendor/Pikafish/SHA256SUMS`。

## Pull Request 流程

1. Fork 本仓库，并从 `main` 创建分支。
2. 完成改动并补充测试。
3. 运行 `xcodebuild -project Yi.xcodeproj -scheme Yi build` 和 `xcodebuild -project Yi.xcodeproj -scheme Yi test`。
4. 发起 PR，说明动机、方案和测试情况；如有关联 Issue 请注明。

## 许可证

提交的贡献将按 [GPL-3.0](LICENSE) 授权。提交 PR 即表示你同意以该许可证发布你的贡献。
