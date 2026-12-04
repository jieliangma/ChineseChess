extension Board {
    func isInPalace(_ square: Square, side: Side) -> Bool {
        let ranks = side == .red ? 7...9 : 0...2
        return (3...5).contains(square.file) && ranks.contains(square.rank)
    }

    func isOnOwnSideOfRiver(_ square: Square, side: Side) -> Bool {
        side == .red ? square.rank >= 5 : square.rank <= 4
    }

    func piecesBetween(_ from: Square, _ to: Square) -> Int {
        guard from.file == to.file || from.rank == to.rank else {
            return 0
        }

        let fileStep = (to.file - from.file).signum()
        let rankStep = (to.rank - from.rank).signum()
        var file = from.file + fileStep
        var rank = from.rank + rankStep
        var count = 0

        while file != to.file || rank != to.rank {
            if let square = Square(file: file, rank: rank), self[square] != nil {
                count += 1
            }
            file += fileStep
            rank += rankStep
        }

        return count
    }

    func isAttacked(_ target: Square, by side: Side) -> Bool {
        for (square, piece) in squares(for: side) {
            if attacks(piece, from: square, target: target) {
                return true
            }
        }
        return false
    }

    private func attacks(_ piece: Piece, from: Square, target: Square) -> Bool {
        switch piece.kind {
        case .rook:
            return (from.file == target.file || from.rank == target.rank)
                && piecesBetween(from, target) == 0

        case .cannon:
            return (from.file == target.file || from.rank == target.rank)
                && piecesBetween(from, target) == 1

        case .horse:
            let fileDelta = target.file - from.file
            let rankDelta = target.rank - from.rank
            guard (abs(fileDelta) == 1 && abs(rankDelta) == 2)
                    || (abs(fileDelta) == 2 && abs(rankDelta) == 1) else {
                return false
            }

            let leg: Square
            if abs(fileDelta) == 2 {
                leg = Square(file: from.file + fileDelta / 2, rank: from.rank)!
            } else {
                leg = Square(file: from.file, rank: from.rank + rankDelta / 2)!
            }
            return self[leg] == nil

        case .elephant:
            let fileDelta = target.file - from.file
            let rankDelta = target.rank - from.rank
            guard abs(fileDelta) == 2, abs(rankDelta) == 2,
                  isOnOwnSideOfRiver(target, side: piece.side) else {
                return false
            }
            let eye = Square(file: from.file + fileDelta / 2,
                             rank: from.rank + rankDelta / 2)!
            return self[eye] == nil

        case .advisor:
            let fileDelta = abs(target.file - from.file)
            let rankDelta = abs(target.rank - from.rank)
            return fileDelta == 1 && rankDelta == 1
                && isInPalace(from, side: piece.side)
                && isInPalace(target, side: piece.side)

        case .king:
            if from.file == target.file, piecesBetween(from, target) == 0 {
                return true
            }
            let distance = abs(target.file - from.file) + abs(target.rank - from.rank)
            return distance == 1
                && isInPalace(from, side: piece.side)
                && isInPalace(target, side: piece.side)

        case .pawn:
            let fileDelta = target.file - from.file
            let rankDelta = target.rank - from.rank

            if piece.side == .red {
                if fileDelta == 0 && rankDelta == -1 {
                    return true
                }
                return from.rank <= 4 && rankDelta == 0 && abs(fileDelta) == 1
            } else {
                if fileDelta == 0 && rankDelta == 1 {
                    return true
                }
                return from.rank >= 5 && rankDelta == 0 && abs(fileDelta) == 1
            }
        }
    }
}
