public enum Side: String, Sendable, Codable, CaseIterable {
    case red
    case black

    public var opponent: Side {
        self == .red ? .black : .red
    }
}
