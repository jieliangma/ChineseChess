public enum WinReason: String, Equatable, Sendable {
    case checkmate
    case stalemate
    case resignation
}

public enum DrawReason: String, Equatable, Sendable {
    case threefoldRepetition
    case sixtyMoveRule
}

public enum GameResult: Equatable, Sendable {
    case win(Side, WinReason)
    case draw(DrawReason)
}

public struct MoveRecord: Equatable, Sendable {
    public let move: Move
    public let piece: Piece
    public let captured: Piece?
    public let wasCheck: Bool
    public let notation: String
    public let halfMoveClockBefore: Int
    public let fullMoveNumberBefore: Int

    init(
        move: Move,
        piece: Piece,
        captured: Piece?,
        wasCheck: Bool,
        notation: String,
        halfMoveClockBefore: Int,
        fullMoveNumberBefore: Int
    ) {
        self.move = move
        self.piece = piece
        self.captured = captured
        self.wasCheck = wasCheck
        self.notation = notation
        self.halfMoveClockBefore = halfMoveClockBefore
        self.fullMoveNumberBefore = fullMoveNumberBefore
    }
}
