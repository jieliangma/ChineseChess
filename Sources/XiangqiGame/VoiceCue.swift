public enum VoiceCue: Equatable, Sendable, CaseIterable {
    case check
    case inCheck

    public var resourceName: String {
        switch self {
        case .check:
            return "check"
        case .inCheck:
            return "in-check"
        }
    }
}

@MainActor
public protocol VoiceAnnouncing: AnyObject {
    func announce(_ cue: VoiceCue)
}
