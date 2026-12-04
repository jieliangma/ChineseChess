import SwiftUI
import XiangqiCore

struct GameOverOverlay: View {
    let result: GameResult
    let playerSide: Side
    let onNewGame: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.24)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Text(outcome)
                    .font(.system(size: 34, weight: .bold, design: .serif))
                Text(reason)
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Button("再来一局") {
                    onNewGame()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .padding(.top, 4)
            }
            .padding(30)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.regularMaterial)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.25), radius: 24, y: 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var outcome: String {
        switch result {
        case .win(let winner, _):
            return winner == playerSide ? "你赢了" : "你输了"
        case .draw:
            return "和棋"
        }
    }

    private var reason: String {
        switch result {
        case .win(_, .checkmate):
            return "绝杀"
        case .win(_, .stalemate):
            return "困毙"
        case .win(_, .resignation):
            return "认输"
        case .draw(.threefoldRepetition):
            return "三次重复"
        case .draw(.sixtyMoveRule):
            return "120 回合无吃子"
        }
    }
}
