import SwiftUI
import XiangqiCore

struct PieceView: View {
    let piece: Piece
    let diameter: CGFloat
    var isSelected = false
    var isCheck = false

    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Theme.ivory, Theme.ivoryShadow],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    Circle()
                        .strokeBorder(Theme.boardEdge.opacity(0.18), lineWidth: 1)
                }

            Circle()
                .strokeBorder(
                    accentColor,
                    lineWidth: max(1.5, diameter * 0.032)
                )
                .padding(diameter * 0.065)

            Text(character)
                .font(.custom("Kaiti SC", size: diameter * 0.46))
                .fontWeight(.semibold)
                .foregroundStyle(accentColor)
                .shadow(color: .white.opacity(0.35), radius: 0.5, y: 0.5)
        }
        .frame(width: diameter, height: diameter)
        .shadow(
            color: .black.opacity(0.28),
            radius: max(1, diameter * 0.05),
            y: max(1, diameter * 0.035)
        )
        .overlay {
            if isSelected {
                Circle()
                    .stroke(accentColor, lineWidth: max(2, diameter * 0.055))
                    .scaleEffect(1.08)
                    .shadow(color: accentColor.opacity(0.55), radius: 5)
            }
        }
        .overlay {
            if isCheck {
                Circle()
                    .stroke(Theme.red.opacity(0.9), lineWidth: max(2, diameter * 0.05))
                    .scaleEffect(pulse ? 1.12 : 0.98)
                    .opacity(pulse ? 0.2 : 0.9)
                    .animation(
                        .easeInOut(duration: 0.75).repeatForever(autoreverses: true),
                        value: pulse
                    )
            }
        }
        .onAppear {
            pulse = isCheck
        }
        .onChange(of: isCheck) { _, newValue in
            pulse = newValue
        }
        .accessibilityHidden(true)
    }

    private var accentColor: Color {
        Theme.pieceColor(for: piece.side)
    }

    private var character: String {
        switch (piece.side, piece.kind) {
        case (.red, .king): return "帅"
        case (.red, .advisor): return "仕"
        case (.red, .elephant): return "相"
        case (.red, .horse): return "马"
        case (.red, .rook): return "车"
        case (.red, .cannon): return "炮"
        case (.red, .pawn): return "兵"
        case (.black, .king): return "将"
        case (.black, .advisor): return "士"
        case (.black, .elephant): return "象"
        case (.black, .horse): return "马"
        case (.black, .rook): return "车"
        case (.black, .cannon): return "炮"
        case (.black, .pawn): return "卒"
        }
    }
}
