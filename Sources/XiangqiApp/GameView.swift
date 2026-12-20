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
                moveCount: viewModel.state.history.count,
                onTap: { viewModel.tap($0) }
            )
            .aspectRatio(0.92, contentMode: .fit)
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            Divider()
            
            SidebarView(viewModel: viewModel)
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
                .disabled(
                    viewModel.state.history.isEmpty
                        || viewModel.state.result != nil
                )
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
        .sheet(isPresented: $viewModel.isNewGamePresented) {
            NewGameSheet(
                viewModel: viewModel,
                initialSide: viewModel.playerSide,
                initialDifficulty: viewModel.difficulty
            )
        }
        .overlay {
            if let result = viewModel.state.result {
                GameOverOverlay(
                    result: result,
                    playerSide: viewModel.playerSide
                ) {
                    Task {
                        await viewModel.startNewGame(
                            playerSide: viewModel.playerSide,
                            difficulty: viewModel.difficulty
                        )
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.state.result)
        .alert("引擎错误", isPresented: errorPresented) {
            Button("好", role: .cancel) {
                viewModel.dismissError()
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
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
