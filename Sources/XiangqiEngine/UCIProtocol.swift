import Foundation
import XiangqiCore

public enum UCIOutput: Equatable, Sendable {
    case uciok
    case readyok
    case info(EngineInfo)
    case bestMove(Move?, ponder: Move?)
    case id(String)
    case option(String)
    case other(String)
}

public enum UCIProtocol {
    public static func parse(_ line: String) -> UCIOutput? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return nil
        }

        if trimmed == "uciok" {
            return .uciok
        }
        if trimmed == "readyok" {
            return .readyok
        }
        if trimmed.hasPrefix("id name ") {
            return .id(String(trimmed.dropFirst("id name ".count)))
        }
        if trimmed.hasPrefix("option ") {
            return .option(trimmed)
        }
        if trimmed.hasPrefix("info ") {
            return parseInfo(trimmed)
        }
        if trimmed.hasPrefix("bestmove ") {
            return parseBestMove(trimmed)
        }

        return .other(trimmed)
    }

    public static func setOption(_ name: String, value: String) -> String {
        "setoption name \(name) value \(value)"
    }

    public static func position(moves: [Move], startFEN: String? = nil) -> String {
        var command = startFEN.map { "position fen \($0)" } ?? "position startpos"
        if !moves.isEmpty {
            command += " moves " + moves.map(\.uci).joined(separator: " ")
        }
        return command
    }

    public static func go(_ limit: SearchLimit) -> String {
        switch limit {
        case .depth(let depth):
            return "go depth \(depth)"
        case .movetime(let milliseconds):
            return "go movetime \(milliseconds)"
        }
    }

    private static func parseInfo(_ line: String) -> UCIOutput? {
        let tokens = line.split(separator: " ").map(String.init)
        guard tokens.count >= 2 else {
            return nil
        }
        if tokens[1] == "string" {
            return .other(line)
        }

        var depth: Int?
        var seldepth: Int?
        var multipv = 1
        var score: EngineScore?
        var nodes: UInt64?
        var pv: [Move] = []
        var index = 1

        while index < tokens.count {
            switch tokens[index] {
            case "depth":
                guard index + 1 < tokens.count,
                      let value = Int(tokens[index + 1]) else {
                    return nil
                }
                depth = value
                index += 2

            case "seldepth":
                guard index + 1 < tokens.count,
                      let value = Int(tokens[index + 1]) else {
                    return nil
                }
                seldepth = value
                index += 2

            case "multipv":
                guard index + 1 < tokens.count,
                      let value = Int(tokens[index + 1]), value >= 1 else {
                    return nil
                }
                multipv = value
                index += 2

            case "nodes":
                guard index + 1 < tokens.count,
                      let value = UInt64(tokens[index + 1]) else {
                    return nil
                }
                nodes = value
                index += 2

            case "score":
                guard index + 2 < tokens.count,
                      let value = Int(tokens[index + 2]) else {
                    return nil
                }
                switch tokens[index + 1] {
                case "cp":
                    score = .centipawns(value)
                case "mate":
                    score = .mate(value)
                default:
                    return nil
                }
                index += 3

            case "pv":
                for token in tokens[(index + 1)...] {
                    if let move = Move(uci: token) {
                        pv.append(move)
                    }
                }
                index = tokens.count

            default:
                index += 1
            }
        }

        return .info(EngineInfo(
            depth: depth,
            seldepth: seldepth,
            multipv: multipv,
            score: score,
            nodes: nodes,
            pv: pv
        ))
    }

    private static func parseBestMove(_ line: String) -> UCIOutput? {
        let tokens = line.split(separator: " ").map(String.init)
        guard tokens.count >= 2 else {
            return nil
        }

        let bestMove: Move?
        if tokens[1] == "(none)" {
            bestMove = nil
        } else {
            guard let move = Move(uci: tokens[1]) else {
                return nil
            }
            bestMove = move
        }

        var ponder: Move?
        if tokens.count >= 4, tokens[2] == "ponder" {
            ponder = Move(uci: tokens[3])
        }

        return .bestMove(bestMove, ponder: ponder)
    }
}
