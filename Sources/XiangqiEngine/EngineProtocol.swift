import XiangqiCore

public protocol EngineProtocol: Sendable {
    func start(threads: Int, hashMB: Int) async throws
    func newGame() async throws
    func search(
        moves: [Move],
        limit: SearchLimit,
        multiPV: Int,
        onInfo: @escaping @Sendable (EngineInfo) -> Void
    ) async throws -> EngineSearchResult
    func stop() async
    func quit() async
}
