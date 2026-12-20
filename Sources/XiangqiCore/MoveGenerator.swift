public enum MoveGenerator {
    public static func legalMoves(side: Side, in board: Board) -> [Move] {
        var working = board
        var result: [Move] = []
        let candidates = pseudoLegalMoves(side: side, in: board)
        result.reserveCapacity(candidates.count)

        for move in candidates {
            let captured = working.make(move)
            if !isInCheck(side, in: working) {
                result.append(move)
            }
            working.unmake(move, captured: captured)
        }

        return result
    }

    public static func isInCheck(_ side: Side, in board: Board) -> Bool {
        guard let king = board.kingSquare(for: side) else {
            return true
        }
        return board.isAttacked(king, by: side.opponent)
    }

    public static func wouldLeaveKingInCheck(_ move: Move, side: Side, in board: Board) -> Bool {
        guard pseudoLegalMoves(side: side, in: board).contains(move) else {
            return false
        }
        var working = board
        let captured = working.make(move)
        defer { working.unmake(move, captured: captured) }
        return isInCheck(side, in: working)
    }

    private static func pseudoLegalMoves(side: Side, in board: Board) -> [Move] {
        var result: [Move] = []
        let enemyKing = board.kingSquare(for: side.opponent)

        for (from, piece) in board.squares(for: side) {
            switch piece.kind {
            case .king:
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let file = from.file + dx
                    let rank = from.rank + dy
                    guard let to = Square(file: file, rank: rank),
                          board.isInPalace(to, side: side),
                          board[to]?.side != side else {
                        continue
                    }
                    result.append(Move(from: from, to: to))
                }

                if let enemyKing,
                   enemyKing.file == from.file,
                   board.piecesBetween(from, enemyKing) == 0 {
                    result.append(Move(from: from, to: enemyKing))
                }

            case .advisor:
                for (dx, dy) in [(1, 1), (1, -1), (-1, 1), (-1, -1)] {
                    let file = from.file + dx
                    let rank = from.rank + dy
                    guard let to = Square(file: file, rank: rank),
                          board.isInPalace(to, side: side),
                          board[to]?.side != side else {
                        continue
                    }
                    result.append(Move(from: from, to: to))
                }

            case .elephant:
                for (dx, dy) in [(2, 2), (2, -2), (-2, 2), (-2, -2)] {
                    let file = from.file + dx
                    let rank = from.rank + dy
                    guard let to = Square(file: file, rank: rank),
                          board.isOnOwnSideOfRiver(to, side: side),
                          board[to]?.side != side else {
                        continue
                    }
                    let eye = Square(file: from.file + dx / 2,
                                     rank: from.rank + dy / 2)!
                    guard board[eye] == nil else {
                        continue
                    }
                    result.append(Move(from: from, to: to))
                }

            case .horse:
                for (dx, dy) in [(1, 2), (2, 1), (2, -1), (1, -2),
                                 (-1, -2), (-2, -1), (-2, 1), (-1, 2)] {
                    let file = from.file + dx
                    let rank = from.rank + dy
                    guard let to = Square(file: file, rank: rank),
                          board[to]?.side != side else {
                        continue
                    }

                    let leg: Square
                    if abs(dx) == 2 {
                        leg = Square(file: from.file + dx / 2, rank: from.rank)!
                    } else {
                        leg = Square(file: from.file, rank: from.rank + dy / 2)!
                    }
                    guard board[leg] == nil else {
                        continue
                    }
                    result.append(Move(from: from, to: to))
                }

            case .rook:
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    var file = from.file + dx
                    var rank = from.rank + dy

                    while let to = Square(file: file, rank: rank) {
                        if let occupant = board[to] {
                            if occupant.side != side {
                                result.append(Move(from: from, to: to))
                            }
                            break
                        }
                        result.append(Move(from: from, to: to))
                        file += dx
                        rank += dy
                    }
                }

            case .cannon:
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    var file = from.file + dx
                    var rank = from.rank + dy
                    var hasScreen = false

                    while let to = Square(file: file, rank: rank) {
                        if let occupant = board[to] {
                            if !hasScreen {
                                hasScreen = true
                            } else {
                                if occupant.side != side {
                                    result.append(Move(from: from, to: to))
                                }
                                break
                            }
                        } else if !hasScreen {
                            result.append(Move(from: from, to: to))
                        }
                        file += dx
                        rank += dy
                    }
                }

            case .pawn:
                let forward = side == .red ? -1 : 1
                if let to = Square(file: from.file, rank: from.rank + forward),
                   board[to]?.side != side {
                    result.append(Move(from: from, to: to))
                }

                let crossedRiver = side == .red ? from.rank <= 4 : from.rank >= 5
                if crossedRiver {
                    for dx in [-1, 1] {
                        if let to = Square(file: from.file + dx, rank: from.rank),
                           board[to]?.side != side {
                            result.append(Move(from: from, to: to))
                        }
                    }
                }
            }
        }

        return result
    }
}
