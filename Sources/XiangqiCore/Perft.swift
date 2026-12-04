public extension Board {
    func perft(depth: Int, side: Side) -> UInt64 {
        guard depth > 0 else {
            return 1
        }

        var working = self
        var nodes: UInt64 = 0

        for move in MoveGenerator.legalMoves(side: side, in: working) {
            let captured = working.make(move)
            nodes += working.perft(depth: depth - 1, side: side.opponent)
            working.unmake(move, captured: captured)
        }

        return nodes
    }
}
