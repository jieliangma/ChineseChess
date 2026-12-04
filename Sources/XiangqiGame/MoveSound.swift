public enum MoveSound: Equatable, Sendable {
    case move
    case capture
}

@MainActor
public protocol MoveSoundPlaying: AnyObject {
    func play(_ sound: MoveSound)
}
