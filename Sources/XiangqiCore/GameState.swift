public enum GameStateError: Error, Equatable, Sendable {
    case illegalMove
    case gameOver
    case invalidFEN
}

public struct GameState: Sendable {
    public private(set) var board: Board
    public private(set) var sideToMove: Side
    public private(set) var history: [MoveRecord]
    public private(set) var result: GameResult?
    public private(set) var halfMoveClock: Int
    public private(set) var fullMoveNumber: Int

    private var positionCounts: [String: Int]

    public init() {
        board = Board()
        sideToMove = .red
        history = []
        result = nil
        halfMoveClock = 0
        fullMoveNumber = 1
        positionCounts = [Self.positionKey(board: board, side: sideToMove): 1]
        evaluateResult()
    }

    public init(fen: String) throws {
        let fields = fen.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        guard fields.count >= 6,
              let board = Board(placementFEN: fields[0]),
              let side = Self.side(fromFEN: fields[1]),
              let halfMoveClock = Int(fields[4]), halfMoveClock >= 0,
              let fullMoveNumber = Int(fields[5]), fullMoveNumber >= 1 else {
            throw GameStateError.invalidFEN
        }

        self.board = board
        self.sideToMove = side
        self.history = []
        self.result = nil
        self.halfMoveClock = halfMoveClock
        self.fullMoveNumber = fullMoveNumber
        self.positionCounts = [Self.positionKey(board: board, side: side): 1]
        evaluateResult()
    }

    public var fen: String {
        let active = sideToMove == .red ? "w" : "b"
        return "\(board.placementFEN) \(active) - - \(halfMoveClock) \(fullMoveNumber)"
    }

    public var isInCheck: Bool {
        MoveGenerator.isInCheck(sideToMove, in: board)
    }

    public func isSelfCheckMove(_ move: Move) -> Bool {
        MoveGenerator.wouldLeaveKingInCheck(move, side: sideToMove, in: board)
    }

    public var legalMoves: [Move] {
        MoveGenerator.legalMoves(side: sideToMove, in: board)
    }

    public func legalMoves(from square: Square) -> [Move] {
        legalMoves.filter { $0.from == square }
    }

    @discardableResult
    public mutating func makeMove(_ move: Move) throws -> MoveRecord {
        guard result == nil else {
            throw GameStateError.gameOver
        }
        guard let piece = board[move.from], piece.side == sideToMove else {
            throw GameStateError.illegalMove
        }
        guard legalMoves.contains(move) else {
            throw GameStateError.illegalMove
        }

        let notation = ChineseNotation.string(for: move, in: board, side: sideToMove)
        let halfMoveClockBefore = halfMoveClock
        let fullMoveNumberBefore = fullMoveNumber
        let captured = board.make(move)

        halfMoveClock = captured == nil ? halfMoveClock + 1 : 0
        if sideToMove == .black {
            fullMoveNumber += 1
        }
        sideToMove = sideToMove.opponent

        let record = MoveRecord(
            move: move,
            piece: piece,
            captured: captured,
            wasCheck: MoveGenerator.isInCheck(sideToMove, in: board),
            notation: notation,
            halfMoveClockBefore: halfMoveClockBefore,
            fullMoveNumberBefore: fullMoveNumberBefore
        )
        history.append(record)

        let key = Self.positionKey(board: board, side: sideToMove)
        positionCounts[key, default: 0] += 1
        evaluateResult()

        return record
    }

    public mutating func undoLastMove() -> MoveRecord? {
        guard let record = history.popLast() else {
            return nil
        }

        let key = Self.positionKey(board: board, side: sideToMove)
        if let count = positionCounts[key] {
            if count <= 1 {
                positionCounts[key] = nil
            } else {
                positionCounts[key] = count - 1
            }
        }

        board.unmake(record.move, captured: record.captured)
        sideToMove = record.piece.side
        halfMoveClock = record.halfMoveClockBefore
        fullMoveNumber = record.fullMoveNumberBefore
        result = nil
        return record
    }

    public mutating func resign(_ side: Side) {
        guard result == nil else {
            return
        }
        result = .win(side.opponent, .resignation)
    }

    private mutating func evaluateResult() {
        guard result == nil else {
            return
        }

        if legalMoves.isEmpty {
            if isInCheck {
                result = .win(sideToMove.opponent, .checkmate)
            } else {
                result = .win(sideToMove.opponent, .stalemate)
            }
            return
        }

        let key = Self.positionKey(board: board, side: sideToMove)
        if (positionCounts[key] ?? 0) >= 3 {
            result = .draw(.threefoldRepetition)
            return
        }

        if halfMoveClock >= 120 {
            result = .draw(.sixtyMoveRule)
        }
    }

    private static func positionKey(board: Board, side: Side) -> String {
        "\(board.placementFEN) \(side == .red ? "w" : "b")"
    }

    private static func side(fromFEN field: String) -> Side? {
        switch field {
        case "w", "r": return .red
        case "b": return .black
        default: return nil
        }
    }
}
