import SwiftUI
import XiangqiGame

struct GameView: View {
    @Bindable var viewModel: GameViewModel

    var body: some View {
        HStack(spacing: 0) {
            BoardView(
                board: viewModel.state.board,
                sideToMove: viewModel.state.sideToMove,
                selectedSquare: viewModel.selectedSquare,
                legalTargets: viewModel.legalTargets,
                lastMove: viewModel.state.history.last?.move,
                hintMove: viewModel.hintMove,
                isInCheck: viewModel.state.isInCheck,
                flipped: viewModel.boardFlipped,
                onTap: { viewModel.tap($0) }
            )
            .aspectRatio(0.92, contentMode: .fit)
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            infoPanel
                .frame(width: 320)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(.ultraThinMaterial)
        }
        .frame(minWidth: 1000, minHeight: 760)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    viewModel.isNewGamePresented = true
                } label: {
                    Label("新局", systemImage: "plus")
                }
                .help("新局")

                Button {
                    Task { await viewModel.undo() }
                } label: {
                    Label("悔棋", systemImage: "arrow.uturn.backward")
                }
                .disabled(viewModel.state.history.isEmpty)
                .help("悔棋")

                Button {
                    viewModel.flipBoard()
                } label: {
                    Label("翻转棋盘", systemImage: "arrow.triangle.2.circlepath")
                }
                .help("翻转棋盘")

                Button {
                    Task { await viewModel.hint() }
                } label: {
                    Label("提示", systemImage: "lightbulb")
                }
                .disabled(
                    viewModel.state.result != nil
                        || viewModel.state.sideToMove != viewModel.playerSide
                        || viewModel.isThinking
                        || viewModel.isHinting
                )
                .help("提示")
            }
        }
        .alert("引擎错误", isPresented: errorPresented) {
            Button("好", role: .cancel) {
                viewModel.dismissError()
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var infoPanel: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text("弈")
                    .font(.system(size: 44, weight: .semibold, design: .serif))
                Text("中国象棋")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Text(viewModel.statusText)
                .font(.title3.weight(.semibold))
                .lineLimit(2)

            if let engineStatus = viewModel.displayedEngineStatus {
                Text(engineStatus)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 24)

            HStack(spacing: 8) {
                Label(viewModel.difficulty.title, systemImage: "cpu")
                Spacer()
                Text(viewModel.playerSide == .red ? "你执红" : "你执黑")
                    .foregroundStyle(.secondary)
            }
            .font(.callout)

            HStack(spacing: 8) {
                Circle()
                    .fill(viewModel.engineReady ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                Text(viewModel.engineReady ? "引擎就绪" : "引擎准备中")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { newValue in
                if !newValue {
                    viewModel.dismissError()
                }
            }
        )
    }
}
