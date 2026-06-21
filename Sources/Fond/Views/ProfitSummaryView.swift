import SwiftUI

struct ProfitSummaryView: View {
    let summary: EstimateSummary
    let realNav: RealNav

    var body: some View {
        ViewThatFits(in: .horizontal) {
            horizontalLayout
            verticalLayout
        }
        .fondPanel()
    }

    private var horizontalLayout: some View {
        HStack(spacing: 0) {
            profitBlock(
                title: "今日估算收益",
                amount: summary.todayProfit,
                detail: "当日估值 \(FondFormatters.pct(summary.finalEstimate))"
            )

            Rectangle()
                .fill(FondDesign.separator)
                .frame(width: 1)
                .padding(.vertical, 8)

            profitBlock(
                title: "最新实际收益 \(realNav.date.isEmpty ? "" : "(\(realNav.date))")",
                amount: summary.latestActualProfit,
                detail: "净值涨跌 \(FondFormatters.pct(realNav.displayChange))"
            )
        }
    }

    private var verticalLayout: some View {
        VStack(alignment: .leading, spacing: 16) {
            profitBlock(
                title: "今日估算收益",
                amount: summary.todayProfit,
                detail: "当日估值 \(FondFormatters.pct(summary.finalEstimate))"
            )

            Rectangle()
                .fill(FondDesign.separator)
                .frame(height: 1)

            profitBlock(
                title: "最新实际收益 \(realNav.date.isEmpty ? "" : "(\(realNav.date))")",
                amount: summary.latestActualProfit,
                detail: "净值涨跌 \(FondFormatters.pct(realNav.displayChange))"
            )
        }
    }

    private func profitBlock(title: String, amount: Double, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text(FondFormatters.yuan(abs(amount)))
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(FondDesign.valueColor(amount))
                .monospacedDigit()
            Text("\(amount >= 0 ? "+" : "")\(FondFormatters.yuan(amount))｜\(detail)")
                .font(.callout.weight(.medium))
                .foregroundStyle(FondDesign.valueColor(amount))
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
