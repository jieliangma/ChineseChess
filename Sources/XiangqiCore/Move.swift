public struct Move: Hashable, Sendable, Codable {
    public let from: Square
    public let to: Square

    public init(from: Square, to: Square) {
        self.from = from
        self.to = to
    }

    public init?(uci: String) {
        guard uci.unicodeScalars.count == 4 else {
            return nil
        }
        let text = Array(uci)
        guard let from = Square(uci: String(text[0...1])),
              let to = Square(uci: String(text[2...3])) else {
            return nil
        }
        self.init(from: from, to: to)
    }

    public var uci: String {
        from.uci + to.uci
    }
}

public extension Board {
    @discardableResult
    mutating func make(_ move: Move) -> Piece? {
        let captured = self[move.to]
        self[move.to] = self[move.from]
        self[move.from] = nil
        return captured
    }

    mutating func unmake(_ move: Move, captured: Piece?) {
        self[move.from] = self[move.to]
        self[move.to] = captured
    }
}
