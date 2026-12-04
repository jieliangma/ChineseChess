public enum ChineseNotation {
    public static func string(for move: Move, in board: Board, side: Side) -> String {
        guard let piece = board[move.from] else {
            return ""
        }

        let pieceName = name(for: piece)
        let direction = direction(for: move, side: side)
        let destination = destinationNumber(for: move, kind: piece.kind, side: side)

        if let prefix = positionPrefix(for: piece, at: move.from, in: board) {
            return prefix + pieceName + direction + destination
        }

        return pieceName + fileNumber(for: move.from.file, side: side)
            + direction + destination
    }

    private static func name(for piece: Piece) -> String {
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

    private static func direction(for move: Move, side: Side) -> String {
        if move.from.rank == move.to.rank {
            return "平"
        }

        let advances = side == .red
            ? move.to.rank < move.from.rank
            : move.to.rank > move.from.rank
        return advances ? "进" : "退"
    }

    private static func destinationNumber(for move: Move, kind: PieceKind, side: Side) -> String {
        if move.from.rank == move.to.rank {
            return fileNumber(for: move.to.file, side: side)
        }

        switch kind {
        case .horse, .elephant, .advisor:
            return fileNumber(for: move.to.file, side: side)
        case .king, .rook, .cannon, .pawn:
            return numeral(abs(move.to.rank - move.from.rank), side: side)
        }
    }

    private static func fileNumber(for file: Int, side: Side) -> String {
        let number = side == .red ? 9 - file : file + 1
        return numeral(number, side: side)
    }

    private static func numeral(_ value: Int, side: Side) -> String {
        let chineseNumerals = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
        guard (1...9).contains(value) else {
            return String(value)
        }
        return side == .red ? chineseNumerals[value - 1] : String(value)
    }

    private static func positionPrefix(for piece: Piece, at square: Square, in board: Board) -> String? {
        guard piece.kind != .advisor, piece.kind != .elephant, piece.kind != .king else {
            return nil
        }

        let sameKindOnFile = board.squares(for: piece.side)
            .filter { $0.1.kind == piece.kind && $0.0.file == square.file }

        guard sameKindOnFile.count >= 2 else {
            return nil
        }

        let ordered = sameKindOnFile.sorted {
            piece.side == .red
                ? $0.0.rank < $1.0.rank
                : $0.0.rank > $1.0.rank
        }
        guard let index = ordered.firstIndex(where: { $0.0 == square }) else {
            return nil
        }

        if ordered.count == 2 {
            return index == 0 ? "前" : "后"
        }
        if ordered.count == 3 {
            return ["前", "中", "后"][index]
        }
        if index == 0 {
            return "前"
        }
        if index == ordered.count - 1 {
            return "后"
        }
        return numeral(index + 1, side: piece.side)
    }
}
