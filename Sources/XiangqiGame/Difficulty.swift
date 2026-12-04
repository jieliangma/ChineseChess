import XiangqiEngine

public enum Difficulty: String, CaseIterable, Identifiable, Codable, Sendable {
    case beginner
    case amateur
    case skilled
    case master
    case grandmaster

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .beginner: return "入门"
        case .amateur: return "业余"
        case .skilled: return "高手"
        case .master: return "大师"
        case .grandmaster: return "特级大师"
        }
    }

    public var subtitle: String {
        switch self {
        case .beginner: return "会走子，偶尔犯错"
        case .amateur: return "能发现简单战术"
        case .skilled: return "有稳定棋力"
        case .master: return "强俱乐部水平"
        case .grandmaster: return "引擎全力搜索"
        }
    }

    public var multiPV: Int {
        self == .beginner ? 3 : 1
    }

    public var randomizesTopMoves: Bool {
        self == .beginner
    }

    public func searchLimit(maxThinkTimeSeconds: Int) -> SearchLimit {
        switch self {
        case .beginner: return .depth(1)
        case .amateur: return .depth(4)
        case .skilled: return .depth(8)
        case .master: return .movetime(2_000)
        case .grandmaster: return .movetime(maxThinkTimeSeconds * 1_000)
        }
    }
}
