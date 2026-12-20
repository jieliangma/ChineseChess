import SwiftUI
import XiangqiCore

enum Theme {
    static let boardLight = Color(red: 0.94, green: 0.82, blue: 0.60)
    static let boardDark = Color(red: 0.82, green: 0.65, blue: 0.40)
    static let boardLine = Color(red: 0.33, green: 0.20, blue: 0.11)
    static let boardEdge = Color(red: 0.27, green: 0.16, blue: 0.09)
    static let ivory = Color(red: 0.98, green: 0.93, blue: 0.80)
    static let ivoryShadow = Color(red: 0.84, green: 0.73, blue: 0.53)
    static let red = Color(red: 0.66, green: 0.10, blue: 0.08)
    static let black = Color(red: 0.12, green: 0.10, blue: 0.08)
    static let gold = Color(red: 0.78, green: 0.62, blue: 0.22)

    static func pieceColor(for side: Side) -> Color {
        side == .red ? red : black
    }

    static var boardGradient: LinearGradient {
        LinearGradient(
            colors: [boardLight, boardDark],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
