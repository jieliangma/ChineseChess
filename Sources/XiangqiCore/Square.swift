public struct Square: Hashable, Sendable, Codable {
    public let file: Int
    public let rank: Int

    public init?(file: Int, rank: Int) {
        guard (0..<9).contains(file), (0..<10).contains(rank) else {
            return nil
        }
        self.file = file
        self.rank = rank
    }

    public init?(uci: String) {
        let scalars = Array(uci.unicodeScalars)
        guard scalars.count == 2,
              let fileValue = Int(exactly: scalars[0].value),
              let rankValue = Int(exactly: scalars[1].value),
              (97...105).contains(fileValue),
              (48...57).contains(rankValue) else {
            return nil
        }

        self.init(file: fileValue - 97, rank: 9 - (rankValue - 48))
    }

    public var index: Int {
        rank * 9 + file
    }

    public var uci: String {
        let fileCharacter = Character(UnicodeScalar(97 + file)!)
        return String(fileCharacter) + String(9 - rank)
    }
}
