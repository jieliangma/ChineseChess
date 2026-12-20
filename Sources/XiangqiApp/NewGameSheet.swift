import SwiftUI
import XiangqiGame

struct NewGameSheet: View {
    let viewModel: GameViewModel

    @State private var difficulty: Difficulty
    @Environment(\.dismiss) private var dismiss

    init(
        viewModel: GameViewModel,
        initialDifficulty: Difficulty
    ) {
        self.viewModel = viewModel
        _difficulty = State(initialValue: initialDifficulty)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("新局")
                    .font(.title2.weight(.semibold))
                Text("你执红先手，红方在棋盘下方")
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
                    let chosenDifficulty = difficulty
                    dismiss()
                    Task {
                        await viewModel.startNewGame(difficulty: chosenDifficulty)
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 560, height: 480)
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
