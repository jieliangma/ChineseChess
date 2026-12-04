public struct Board: Equatable, Sendable {
    public static let startingFEN = "rnbakabnr/9/1c5c1/p1p1p1p1p/9/9/P1P1P1P1P/1C5C1/9/RNBAKABNR"

    private var cells: [Piece?]

    public init() {
        self.cells = Self.parsePlacement(Self.startingFEN)!
    }

    public init?(placementFEN: String) {
        guard let cells = Self.parsePlacement(placementFEN) else {
            return nil
        }
        self.cells = cells
    }

    public subscript(square: Square) -> Piece? {
        get { cells[square.index] }
        set { cells[square.index] = newValue }
    }

    public var placementFEN: String {
        var ranks: [String] = []
        ranks.reserveCapacity(10)

        for rank in 0..<10 {
            var rankText = ""
            var emptyCount = 0

            for file in 0..<9 {
                let square = Square(file: file, rank: rank)!
                if let piece = self[square] {
                    if emptyCount > 0 {
                        rankText += String(emptyCount)
                        emptyCount = 0
                    }
                    rankText.append(piece.fenCharacter)
                } else {
                    emptyCount += 1
                }
            }

            if emptyCount > 0 {
                rankText += String(emptyCount)
            }
            ranks.append(rankText)
        }

        return ranks.joined(separator: "/")
    }

    public func squares(for side: Side) -> [(Square, Piece)] {
        (0..<90).compactMap { index in
            guard let piece = cells[index], piece.side == side else {
                return nil
            }
            let square = Square(file: index % 9, rank: index / 9)!
            return (square, piece)
        }
    }

    public func kingSquare(for side: Side) -> Square? {
        squares(for: side).first { $0.1.kind == .king }?.0
    }

    private static func parsePlacement(_ fen: String) -> [Piece?]? {
        let ranks = fen.split(separator: "/", omittingEmptySubsequences: false)
        guard ranks.count == 10 else {
            return nil
        }

        var cells: [Piece?] = []
        cells.reserveCapacity(90)

        for rank in ranks {
            var rankCells: [Piece?] = []
            rankCells.reserveCapacity(9)

            for character in rank {
                if let digit = character.wholeNumberValue, (1...9).contains(digit) {
                    rankCells.append(contentsOf: Array(repeating: nil, count: digit))
                } else if let piece = Piece(fenCharacter: character) {
                    rankCells.append(piece)
                } else {
                    return nil
                }
            }

            guard rankCells.count == 9 else {
                return nil
            }
            cells.append(contentsOf: rankCells)
        }

        return cells
    }
}
