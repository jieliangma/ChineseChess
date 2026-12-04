public enum PieceKind: String, Sendable, Codable, CaseIterable {
    case king
    case advisor
    case elephant
    case horse
    case rook
    case cannon
    case pawn
}

public struct Piece: Equatable, Sendable, Codable {
    public let side: Side
    public let kind: PieceKind

    public init(side: Side, kind: PieceKind) {
        self.side = side
        self.kind = kind
    }

    init?(fenCharacter: Character) {
        let isUppercase = fenCharacter.isUppercase
        let kind: PieceKind

        switch Character(fenCharacter.lowercased()) {
        case "k": kind = .king
        case "a": kind = .advisor
        case "b": kind = .elephant
        case "n": kind = .horse
        case "r": kind = .rook
        case "c": kind = .cannon
        case "p": kind = .pawn
        default: return nil
        }

        self.init(side: isUppercase ? .red : .black, kind: kind)
    }

    var fenCharacter: Character {
        let letter: Character
        switch kind {
        case .king: letter = "k"
        case .advisor: letter = "a"
        case .elephant: letter = "b"
        case .horse: letter = "n"
        case .rook: letter = "r"
        case .cannon: letter = "c"
        case .pawn: letter = "p"
        }

        return side == .red ? Character(letter.uppercased()) : letter
    }
}
