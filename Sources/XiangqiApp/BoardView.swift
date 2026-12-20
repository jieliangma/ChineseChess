import Foundation
import SwiftUI
import XiangqiCore

struct BoardView: View {
    let board: Board
    let sideToMove: Side
    let selectedSquare: Square?
    let legalTargets: Set<Square>
    let lastMove: Move?
    let hintMove: Move?
    let isInCheck: Bool
    let flipped: Bool
    let moveCount: Int
    let onTap: (Square) -> Void

    @State private var animatedMove: Move?
    @State private var animationProgress: CGFloat = 1
    @State private var animationGeneration = 0

    private struct PositionedPiece: Identifiable {
        let square: Square
        let piece: Piece

        var id: Square { square }
    }

    private var positionedPieces: [PositionedPiece] {
        (board.squares(for: .red) + board.squares(for: .black))
            .map { PositionedPiece(square: $0.0, piece: $0.1) }
            .sorted { $0.square.index < $1.square.index }
    }

    private var selectionColor: Color {
        guard let selectedSquare, let side = board[selectedSquare]?.side else {
            return Theme.pieceColor(for: sideToMove)
        }
        return Theme.pieceColor(for: side)
    }

    var body: some View {
        GeometryReader { proxy in
            let geometry = BoardGeometry(size: proxy.size, flipped: flipped)

            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Theme.boardGradient)

                Canvas { context, _ in
                    drawBoard(&context, geometry: geometry)
                }

                lastMoveMarkers(geometry)
                pieces(geometry)
                animatedPiece(geometry)
                legalMoveMarkers(geometry)
                hintArrow(geometry)
                hitGrid(geometry)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.boardEdge.opacity(0.55), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
        }
        .onChange(of: moveCount) { oldCount, newCount in
            guard newCount > oldCount, let lastMove else {
                animationGeneration += 1
                animatedMove = nil
                return
            }
            startAnimation(lastMove)
        }
    }

    private func drawBoard(_ context: inout GraphicsContext, geometry: BoardGeometry) {
        let cell = geometry.cell

        var grid = Path()
        for rank in 0...9 {
            grid.move(to: geometry.point(file: 0, rank: rank))
            grid.addLine(to: geometry.point(file: 8, rank: rank))
        }
        for file in 0...8 {
            if file == 0 || file == 8 {
                grid.move(to: geometry.point(file: file, rank: 0))
                grid.addLine(to: geometry.point(file: file, rank: 9))
            } else {
                grid.move(to: geometry.point(file: file, rank: 0))
                grid.addLine(to: geometry.point(file: file, rank: 4))
                grid.move(to: geometry.point(file: file, rank: 5))
                grid.addLine(to: geometry.point(file: file, rank: 9))
            }
        }
        context.stroke(
            grid,
            with: .color(Theme.boardLine),
            lineWidth: max(1, cell * 0.018)
        )

        let border = geometry.gridRect.insetBy(dx: -cell * 0.18, dy: -cell * 0.18)
        context.stroke(
            Path(roundedRect: border, cornerRadius: cell * 0.05),
            with: .color(Theme.boardLine.opacity(0.82)),
            lineWidth: max(1.5, cell * 0.03)
        )

        var palace = Path()
        for (top, bottom) in [(0, 2), (7, 9)] {
            palace.move(to: geometry.point(file: 3, rank: top))
            palace.addLine(to: geometry.point(file: 5, rank: bottom))
            palace.move(to: geometry.point(file: 5, rank: top))
            palace.addLine(to: geometry.point(file: 3, rank: bottom))
        }
        context.stroke(
            palace,
            with: .color(Theme.boardLine),
            lineWidth: max(1, cell * 0.018)
        )

        let markedPoints = [
            (1, 2), (7, 2), (1, 7), (7, 7),
            (0, 3), (2, 3), (4, 3), (6, 3), (8, 3),
            (0, 6), (2, 6), (4, 6), (6, 6), (8, 6)
        ]
        for (file, rank) in markedPoints {
            drawPositionMark(&context, geometry: geometry, file: file, rank: rank)
        }

        let riverY = (
            geometry.point(file: 4, rank: 4).y
                + geometry.point(file: 4, rank: 5).y
        ) / 2
        let riverFont = Font.custom("Kaiti SC", size: cell * 0.34)
        let riverColor = Theme.boardLine.opacity(0.8)

        context.draw(
            Text("楚 河")
                .font(riverFont)
                .foregroundStyle(riverColor),
            at: CGPoint(x: geometry.origin.x + cell * 2.5, y: riverY)
        )
        context.draw(
            Text("汉 界")
                .font(riverFont)
                .foregroundStyle(riverColor),
            at: CGPoint(x: geometry.origin.x + cell * 5.5, y: riverY)
        )
    }

    private func drawPositionMark(
        _ context: inout GraphicsContext,
        geometry: BoardGeometry,
        file: Int,
        rank: Int
    ) {
        let point = geometry.point(file: file, rank: rank)
        let gap = geometry.cell * 0.06
        let arm = geometry.cell * 0.13
        var path = Path()

        for (dx, dy) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] {
            let corner = CGPoint(
                x: point.x + CGFloat(dx) * gap,
                y: point.y + CGFloat(dy) * gap
            )
            path.move(to: CGPoint(x: corner.x - CGFloat(dx) * arm, y: corner.y))
            path.addLine(to: corner)
            path.addLine(to: CGPoint(x: corner.x, y: corner.y - CGFloat(dy) * arm))
        }

        context.stroke(
            path,
            with: .color(Theme.boardLine.opacity(0.5)),
            lineWidth: max(1, geometry.cell * 0.011)
        )
    }

    @ViewBuilder
    private func lastMoveMarkers(_ geometry: BoardGeometry) -> some View {
        if let lastMove {
            let color = board[lastMove.to]
                .map { Theme.pieceColor(for: $0.side) }
                ?? Theme.pieceColor(for: sideToMove.opponent)
            Circle()
                .fill(color.opacity(0.82))
                .frame(width: geometry.cell * 0.18, height: geometry.cell * 0.18)
                .position(geometry.point(for: lastMove.from))
                .allowsHitTesting(false)
            Circle()
                .stroke(color, lineWidth: max(2, geometry.cell * 0.035))
                .frame(width: geometry.cell * 0.92, height: geometry.cell * 0.92)
                .position(geometry.point(for: lastMove.to))
                .allowsHitTesting(false)
        }
    }

    private func pieces(_ geometry: BoardGeometry) -> some View {
        ForEach(positionedPieces) { item in
            if item.square != animatedMove?.to {
                PieceView(
                    piece: item.piece,
                    diameter: geometry.pieceDiameter,
                    isSelected: item.square == selectedSquare,
                    isCheck: isInCheck
                        && item.piece.kind == .king
                        && item.piece.side == sideToMove
                )
                .position(geometry.point(for: item.square))
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func animatedPiece(_ geometry: BoardGeometry) -> some View {
        if let animatedMove, let piece = board[animatedMove.to] {
            let from = geometry.point(for: animatedMove.from)
            let to = geometry.point(for: animatedMove.to)
            PieceView(piece: piece, diameter: geometry.pieceDiameter)
                .position(
                    x: from.x + (to.x - from.x) * animationProgress,
                    y: from.y + (to.y - from.y) * animationProgress
                )
                .allowsHitTesting(false)
        }
    }

    private func startAnimation(_ move: Move) {
        animationGeneration += 1
        let generation = animationGeneration
        animatedMove = move
        animationProgress = 0

        withAnimation(.easeInOut(duration: 0.18)) {
            animationProgress = 1
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            if generation == animationGeneration {
                animatedMove = nil
            }
        }
    }

    private func legalMoveMarkers(_ geometry: BoardGeometry) -> some View {
        ForEach(
            Array(legalTargets).sorted { $0.index < $1.index },
            id: \.self
        ) { square in
            if board[square] == nil {
                Circle()
                    .fill(selectionColor.opacity(0.85))
                    .frame(width: geometry.cell * 0.18, height: geometry.cell * 0.18)
                    .position(geometry.point(for: square))
            } else {
                Circle()
                    .stroke(selectionColor, lineWidth: max(2, geometry.cell * 0.035))
                    .frame(width: geometry.cell * 0.86, height: geometry.cell * 0.86)
                    .shadow(color: selectionColor.opacity(0.35), radius: 3)
                    .position(geometry.point(for: square))
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func hintArrow(_ geometry: BoardGeometry) -> some View {
        if let hintMove {
            Canvas { context, _ in
                let from = geometry.point(for: hintMove.from)
                let to = geometry.point(for: hintMove.to)
                let lineWidth = max(3, geometry.cell * 0.06)
                let color = Theme.pieceColor(for: sideToMove)

                var line = Path()
                line.move(to: from)
                line.addLine(to: to)
                context.stroke(
                    line,
                    with: .color(color.opacity(0.7)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )

                let angle = atan2(
                    Double(to.y - from.y),
                    Double(to.x - from.x)
                )
                let headLength = geometry.cell * 0.32
                let spread = Double.pi / 7

                var head = Path()
                head.move(to: to)
                head.addLine(to: CGPoint(
                    x: to.x - headLength * CGFloat(cos(angle - spread)),
                    y: to.y - headLength * CGFloat(sin(angle - spread))
                ))
                head.addLine(to: CGPoint(
                    x: to.x - headLength * CGFloat(cos(angle + spread)),
                    y: to.y - headLength * CGFloat(sin(angle + spread))
                ))
                head.closeSubpath()
                context.fill(head, with: .color(color.opacity(0.8)))
            }
            .allowsHitTesting(false)
        }
    }

    private func hitGrid(_ geometry: BoardGeometry) -> some View {
        ForEach(0..<90, id: \.self) { index in
            let square = Square(file: index % 9, rank: index / 9)!
            Color.clear
                .frame(width: geometry.cell, height: geometry.cell)
                .contentShape(Rectangle())
                .position(geometry.point(for: square))
                .onTapGesture {
                    onTap(square)
                }
                .accessibilityElement()
                .accessibilityLabel(accessibilityLabel(for: square))
                .accessibilityAddTraits(.isButton)
        }
    }

    private func accessibilityLabel(for square: Square) -> String {
        guard let piece = board[square] else {
            return "空位"
        }

        let side = piece.side == .red ? "红" : "黑"
        let file = piece.side == .red ? 9 - square.file : square.file + 1
        return "\(side)\(pieceKindName(piece.kind)) \(file) 路"
    }

    private func pieceKindName(_ kind: PieceKind) -> String {
        switch kind {
        case .king: return "将"
        case .advisor: return "士"
        case .elephant: return "象"
        case .horse: return "马"
        case .rook: return "车"
        case .cannon: return "炮"
        case .pawn: return "兵"
        }
    }
}
