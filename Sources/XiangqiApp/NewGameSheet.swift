import SwiftUI
import XiangqiCore
import XiangqiGame

struct NewGameSheet: View {
    let viewModel: GameViewModel

    @State private var side: Side
    @State private var difficulty: Difficulty
    @Environment(\.dismiss) private var dismiss

    init(
        viewModel: GameViewModel,
        initialSide: Side,
        initialDifficulty: Difficulty
    ) {
        self.viewModel = viewModel
        _side = State(initialValue: initialSide)
        _difficulty = State(initialValue: initialDifficulty)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("新局")
                .font(.title2.weight(.semibold))

            HStack(alignment: .firstTextBaseline) {
                Text("选择执子")
                    .font(.headline)
                Spacer()
                Text("你的棋子显示在棋盘上方")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                sideCard(.red)
                sideCard(.black)
            }

            Text("难度")
                .font(.headline)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(Difficulty.allCases) { item in
                    difficultyCard(item)
                }
            }

            Spacer(minLength: 8)

            HStack {
                Spacer()

                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button("开始对局") {
                    let chosenSide = side
                    let chosenDifficulty = difficulty
                    dismiss()
                    Task {
                        await viewModel.startNewGame(
                            playerSide: chosenSide,
                            difficulty: chosenDifficulty
                        )
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 560, height: 600)
    }

    private func sideCard(_ option: Side) -> some View {
        let selected = side == option
        let color = option == .red ? Theme.red : Theme.black
        return Button {
            side = option
        } label: {
            VStack(spacing: 8) {
                Circle()
                    .fill(color)
                    .frame(width: 22, height: 22)
                Text(option == .red ? "执红先手" : "执黑后手")
                    .font(.headline)
                Text(option == .red ? "你先走" : "电脑先走")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? color.opacity(0.12) : Color.secondary.opacity(0.08))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? color : Color.clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
    }

    private func difficultyCard(_ item: Difficulty) -> some View {
        let selected = difficulty == item
        return Button {
            difficulty = item
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(item.title)
                        .font(.headline)
                    Spacer()
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Color.accentColor)
                    }
                }
                Text(item.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? Color.accentColor.opacity(0.12) : Color.secondary.opacity(0.06))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(selected ? Color.accentColor : Color.clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
    }
}
