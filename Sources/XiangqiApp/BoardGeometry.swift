import CoreGraphics
import XiangqiCore

struct BoardGeometry {
    let size: CGSize
    let flipped: Bool
    let margin: CGFloat
    let cell: CGFloat
    let origin: CGPoint
    let pieceDiameter: CGFloat

    init(size: CGSize, flipped: Bool) {
        self.size = size
        self.flipped = flipped

        let margin = max(12, min(size.width, size.height) * 0.045)
        let usableWidth = max(size.width - 2 * margin, 1)
        let usableHeight = max(size.height - 2 * margin, 1)
        let cell = min(usableWidth / 8, usableHeight / 9)

        self.margin = margin
        self.cell = cell
        self.origin = CGPoint(
            x: (size.width - cell * 8) / 2,
            y: (size.height - cell * 9) / 2
        )
        self.pieceDiameter = cell * 0.86
    }

    var gridRect: CGRect {
        CGRect(
            x: origin.x,
            y: origin.y,
            width: cell * 8,
            height: cell * 9
        )
    }

    func point(file: Int, rank: Int) -> CGPoint {
        let displayFile = flipped ? 8 - file : file
        let displayRank = flipped ? rank : 9 - rank
        return CGPoint(
            x: origin.x + CGFloat(displayFile) * cell,
            y: origin.y + CGFloat(displayRank) * cell
        )
    }

    func point(for square: Square) -> CGPoint {
        point(file: square.file, rank: square.rank)
    }

    func square(at point: CGPoint) -> Square? {
        guard cell > 0 else {
            return nil
        }

        let displayFile = Int(((point.x - origin.x) / cell).rounded())
        let displayRank = Int(((point.y - origin.y) / cell).rounded())
        guard (0...8).contains(displayFile), (0...9).contains(displayRank) else {
            return nil
        }

        let file = flipped ? 8 - displayFile : displayFile
        let rank = flipped ? displayRank : 9 - displayRank
        return Square(file: file, rank: rank)
    }
}
