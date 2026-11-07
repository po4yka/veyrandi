import CoreGraphics

/// The block and tile columns of a dashboard (DESIGN.md section 11). The count follows the width, not the device.
enum NativeBlockFlow {
    static func columns(width: CGFloat, minimum: CGFloat, spacing: CGFloat, limit: Int = .max) -> Int {
        guard width.isFinite, minimum > 0 else { return 1 }
        let fitting = ((width + spacing) / (minimum + spacing)).rounded(.down)
        return max(1, min(limit, Int(min(fitting, 1000))))
    }

    /// A block's flow inputs. A spanning block takes the whole row. A block with no height takes no place.
    struct Block {
        let spans: Bool
        let height: (CGFloat) -> CGFloat
    }

    /// Places the blocks row by row in their order. A nil frame is a block with no content.
    static func frames(
        width: CGFloat, minimumColumn: CGFloat, spacing: CGFloat, blocks: [Block]
    ) -> (frames: [CGRect?], height: CGFloat) {
        let count = columns(width: width, minimum: minimumColumn, spacing: spacing)
        let cell = (width - CGFloat(count - 1) * spacing) / CGFloat(count)
        var frames = [CGRect?](repeating: nil, count: blocks.count)
        var top: CGFloat = 0
        var rowHeight: CGFloat = 0
        var column = 0

        func closeRow() {
            guard column > 0 else { return }
            top += rowHeight + spacing
            rowHeight = 0
            column = 0
        }

        for (index, block) in blocks.enumerated() {
            if block.spans {
                let height = block.height(width)
                guard height > 0 else { continue }
                closeRow()
                frames[index] = CGRect(x: 0, y: top, width: width, height: height)
                top += height + spacing
            } else {
                let height = block.height(cell)
                guard height > 0 else { continue }
                frames[index] = CGRect(x: CGFloat(column) * (cell + spacing), y: top, width: cell, height: height)
                rowHeight = max(rowHeight, height)
                column += 1
                if column == count { closeRow() }
            }
        }
        closeRow()
        return (frames, max(0, top - spacing))
    }
}
