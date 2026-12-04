import SwiftUI
import XiangqiCore
import XiangqiGame

struct SidebarView: View {
    @Bindable var viewModel: GameViewModel

    private var history: [MoveRecord] {
        viewModel.state.history
    }

    private var rounds: [[MoveRecord]] {
        stride(from: 0, to: history.count, by: 2).map { start in
            Array(history[start..<min(start + 2, history.count)])
        }
    }

    private var canUndo: Bool {
        !history.isEmpty && viewModel.state.result == nil
    }

    private var canHint: Bool {
        viewModel.state.result == nil
            && viewModel.state.sideToMove == viewModel.playerSide
            && !viewModel.isThinking
            && !viewModel.isHinting
            && viewModel.engineReady
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            status
            engineRow

            Divider()

            HStack {
                Text("难度")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                difficultyMenu
            }

            Divider()

            moveList

            Divider()

            HStack(spacing: 8) {
                Button {
                    Task { await viewModel.undo() }
                } label: {
                    Label("悔棋", systemImage: "arrow.uturn.backward")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!canUndo)

                Button {
                    Task { await viewModel.hint() }
                } label: {
                    Label("提示", systemImage: "lightbulb")
                        .frame(maxWidth: .infinity)
                }
                .disabled(!canHint)
            }
            .buttonStyle(.bordered)

            HStack(spacing: 8) {
                Button(role: .destructive) {
                    viewModel.resign()
                } label: {
                    Label("认输", systemImage: "flag")
                        .frame(maxWidth: .infinity)
                }
                .disabled(viewModel.state.result != nil)

                Button {
                    viewModel.isNewGamePresented = true
                } label: {
                    Label("新局", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("弈")
                .font(.system(size: 46, weight: .semibold, design: .serif))
            Text("中国象棋")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(viewModel.statusText)
                    .font(.title3.weight(.semibold))
                    .lineLimit(2)
                if viewModel.isThinking || viewModel.isHinting {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let engineStatus = viewModel.displayedEngineStatus {
                Text(engineStatus)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var engineRow: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(engineStatusColor)
                .frame(width: 8, height: 8)
            Text(engineStatusText)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(viewModel.playerSide == .red ? "你执红" : "你执黑")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var difficultyMenu: some View {
        Menu {
            ForEach(Difficulty.allCases) { difficulty in
                Button {
                    viewModel.chooseDifficulty(difficulty)
                } label: {
                    if difficulty == viewModel.difficulty {
                        Label(difficulty.title, systemImage: "checkmark")
                    } else {
                        Text(difficulty.title)
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "cpu")
                Text(viewModel.difficulty.title)
                Image(systemName: "chevron.down")
                    .font(.caption2)
            }
            .font(.callout.weight(.medium))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private var moveList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("棋谱")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(history.count) 手")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if history.isEmpty {
                Text("落子后显示中文棋谱")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 3) {
                            ForEach(Array(rounds.enumerated()), id: \.offset) { index, round in
                                HStack(alignment: .firstTextBaseline, spacing: 6) {
                                    Text("\(index + 1).")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                        .frame(width: 24, alignment: .leading)

                                    notationCell(round.first)
                                    notationCell(round.count > 1 ? round[1] : nil)
                                }
                                .id(index)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .onChange(of: history.count) { _, newCount in
                        guard newCount > 0 else {
                            return
                        }
                        let lastRound = max(0, rounds.count - 1)
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo(lastRound, anchor: .bottom)
                        }
                    }
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private func notationCell(_ record: MoveRecord?) -> some View {
        if let record {
            Text(record.notation)
                .font(.callout)
                .fontWeight(history.last == record ? .semibold : .regular)
                .foregroundStyle(history.last == record ? Color.accentColor : Color.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("—")
                .font(.callout)
                .foregroundStyle(.quaternary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var engineStatusColor: Color {
        if viewModel.errorMessage != nil {
            return .red
        }
        if viewModel.isThinking || viewModel.isHinting {
            return .orange
        }
        return viewModel.engineReady ? .green : .gray
    }

    private var engineStatusText: String {
        if viewModel.errorMessage != nil {
            return "引擎错误"
        }
        if viewModel.isThinking || viewModel.isHinting {
            return "引擎思考中"
        }
        return viewModel.engineReady ? "引擎就绪" : "引擎准备中"
    }
}
