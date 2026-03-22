import SwiftUI

struct WaterfallLayout: Layout {
    var columns: Int = 2
    var spacing: CGFloat = 2

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            guard index < subviews.count else { break }
            let width = result.columnWidth
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: ProposedViewSize(width: width, height: nil)
            )
        }
    }

    // MARK: - Core Algorithm

    private struct LayoutResult {
        let size: CGSize
        let positions: [CGPoint]
        let columnWidth: CGFloat
    }

    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> LayoutResult {
        let totalWidth = proposal.width ?? 300
        let columnWidth = (totalWidth - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        var columnHeights = Array(repeating: CGFloat.zero, count: columns)
        var positions: [CGPoint] = []

        for subview in subviews {
            // Find the shortest column
            let shortestColumn = columnHeights.enumerated().min(by: { $0.element < $1.element })?.offset ?? 0

            let x = CGFloat(shortestColumn) * (columnWidth + spacing)
            let y = columnHeights[shortestColumn]

            positions.append(CGPoint(x: x, y: y))

            // Get the subview's ideal height for this column width
            let itemSize = subview.sizeThatFits(ProposedViewSize(width: columnWidth, height: nil))
            columnHeights[shortestColumn] += itemSize.height + spacing
        }

        let maxHeight = columnHeights.max() ?? 0
        return LayoutResult(
            size: CGSize(width: totalWidth, height: max(0, maxHeight - spacing)),
            positions: positions,
            columnWidth: columnWidth
        )
    }
}
