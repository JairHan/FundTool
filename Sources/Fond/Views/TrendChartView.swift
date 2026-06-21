import SwiftUI

struct TrendChartView: View {
    let points: [TrendPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "实时估值走势", subtitle: subtitle)
            GeometryReader { proxy in
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(FondDesign.quietFill)
                    if points.count < 2 {
                        Text("刷新后开始记录走势")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        Canvas { context, size in
                            let values = points.map(\.estimate)
                            let minValue = (values.min() ?? 0) - 0.08
                            let maxValue = (values.max() ?? 0) + 0.08
                            let range = max(maxValue - minValue, 0.1)
                            let plotRect = CGRect(x: 18, y: 16, width: size.width - 36, height: size.height - 34)

                            for step in 0...4 {
                                let y = plotRect.minY + plotRect.height * CGFloat(step) / 4
                                var grid = Path()
                                grid.move(to: CGPoint(x: plotRect.minX, y: y))
                                grid.addLine(to: CGPoint(x: plotRect.maxX, y: y))
                                context.stroke(grid, with: .color(FondDesign.separator.opacity(0.75)), lineWidth: 0.5)
                            }

                            var path = Path()
                            for (index, point) in points.enumerated() {
                                let x = plotRect.minX + plotRect.width * CGFloat(index) / CGFloat(max(points.count - 1, 1))
                                let y = plotRect.maxY - (CGFloat((point.estimate - minValue) / range) * plotRect.height)
                                if index == 0 {
                                    path.move(to: CGPoint(x: x, y: y))
                                } else {
                                    path.addLine(to: CGPoint(x: x, y: y))
                                }
                            }
                            context.stroke(path, with: .color(FondDesign.valueColor(values.last ?? 0)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        }
                    }
                }
            }
            .frame(minHeight: 180)
        }
        .fondPanel()
    }

    private var subtitle: String {
        guard let first = points.first, let last = points.last else { return "" }
        return "\(FondFormatters.time.string(from: first.time)) - \(FondFormatters.time.string(from: last.time))"
    }
}
