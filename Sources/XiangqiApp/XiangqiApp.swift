import SwiftUI
import XiangqiEngine
import XiangqiGame

@main
struct YiApp: App {
    @State private var settings: AppSettings
    @State private var viewModel: GameViewModel

    @MainActor
    init() {
        let settings = AppSettings()
        _settings = State(initialValue: settings)
        _viewModel = State(initialValue: GameViewModel(
            settings: settings,
            makeEngine: {
                let paths = try EngineLocator.locate()
                return UCIEngine(
                    executableURL: paths.executable,
                    networkURL: paths.network
                )
            }
        ))
    }

    var body: some Scene {
        WindowGroup("弈 · 中国象棋") {
            GameView(viewModel: viewModel)
                .task {
                    await viewModel.startEngine()
                }
        }
        .defaultSize(width: 1180, height: 820)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("新局") {
                    viewModel.isNewGamePresented = true
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("悔棋") {
                    Task { await viewModel.undo() }
                }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(viewModel.state.history.isEmpty)

                Button("翻转棋盘") {
                    viewModel.flipBoard()
                }
                .keyboardShortcut("f", modifiers: .command)

                Button("提示") {
                    Task { await viewModel.hint() }
                }
                .keyboardShortcut("h", modifiers: [.command, .shift])
                .disabled(
                    viewModel.state.result != nil
                        || viewModel.state.sideToMove != viewModel.playerSide
                        || viewModel.isThinking
                        || viewModel.isHinting
                )
            }
        }

        Settings {
            VStack(spacing: 8) {
                Text("弈 · 设置")
                    .font(.headline)
                Text("设置面板将在下一步完成")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 360, height: 160)
        }
    }
}
