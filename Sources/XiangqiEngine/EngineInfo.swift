import XiangqiCore

public enum EngineScore: Equatable, Sendable {
    case centipawns(Int)
    case mate(Int)
}

public struct EngineInfo: Equatable, Sendable {
    public let depth: Int?
    public let seldepth: Int?
    public let multipv: Int
    public let score: EngineScore?
    public let nodes: UInt64?
    public let pv: [Move]

    public init(
        depth: Int? = nil,
        seldepth: Int? = nil,
        multipv: Int = 1,
        score: EngineScore? = nil,
        nodes: UInt64? = nil,
        pv: [Move] = []
    ) {
        self.depth = depth
        self.seldepth = seldepth
        self.multipv = multipv
        self.score = score
        self.nodes = nodes
        self.pv = pv
    }
}

public enum SearchLimit: Equatable, Sendable {
    case depth(Int)
    case movetime(Int)
}

public struct EngineSearchResult: Equatable, Sendable {
    public let bestMove: Move
    public let candidates: [Move]

    public init(bestMove: Move, candidates: [Move]) {
        self.bestMove = bestMove
        self.candidates = candidates
    }
}
