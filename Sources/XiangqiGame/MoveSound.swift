public enum MoveSound: Equatable, Sendable, CaseIterable {
    case move
    case capture

    public var resourceName: String {
        switch self {
        case .move:
            return "move"
        case .capture:
            return "capture"
        }
    }
}

@MainActor
public protocol MoveSoundPlaying: AnyObject {
    func play(_ sound: MoveSound)
}
