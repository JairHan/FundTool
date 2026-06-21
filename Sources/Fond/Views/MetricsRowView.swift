import SwiftUI

struct MetricsRowView: View {
    let summary: EstimateSummary
    let realNav: RealNav
    let count: Int
    private let spacing: CGFloat = 14
    private let contentHeight: CGFloat = 92

    var body: some View {
        HStack(spacing: spacing) {
            metric("估算总涨跌", FondFormatters.pct(summary.finalEstimate))
            metric("覆盖仓位", FondFormatters.pct(summary.topTotalWeight), footnote: "\(count) 只股票")
            metric("最新净值", realNav.nav, footnote: realNav.date)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func metric(_ title: String, _ value: String, footnote: String = "") -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.none)
            Text(value)
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(footnote.isEmpty ? " " : footnote)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: contentHeight, alignment: .leading)
        .fondPanel()
    }
}
