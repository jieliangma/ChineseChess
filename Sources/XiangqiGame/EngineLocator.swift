import Foundation

public enum EngineLocatorError: LocalizedError, Equatable, Sendable {
    case engineNotFound(String)

    public var errorDescription: String? {
        switch self {
        case .engineNotFound(let path):
            return "找不到引擎文件：\(path)"
        }
    }
}

public enum EngineLocator {
    public static func locate() throws -> (executable: URL, network: URL) {
        if let override = ProcessInfo.processInfo.environment["YI_ENGINE_DIR"] {
            return try locate(in: URL(fileURLWithPath: override, isDirectory: true))
        }

        if let resources = Bundle.main.resourceURL {
            let bundled = resources.appendingPathComponent("Pikafish", isDirectory: true)
            if let found = try? locate(in: bundled) {
                return found
            }
        }

        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let vendored = repoRoot
            .appendingPathComponent("Vendor", isDirectory: true)
            .appendingPathComponent("Pikafish", isDirectory: true)
        return try locate(in: vendored)
    }

    private static func locate(in directory: URL) throws -> (executable: URL, network: URL) {
        let executable = directory.appendingPathComponent("pikafish")
        let network = directory.appendingPathComponent("pikafish.nnue")

        guard FileManager.default.isExecutableFile(atPath: executable.path) else {
            throw EngineLocatorError.engineNotFound(executable.path)
        }
        guard FileManager.default.fileExists(atPath: network.path) else {
            throw EngineLocatorError.engineNotFound(network.path)
        }

        return (executable, network)
    }
}
