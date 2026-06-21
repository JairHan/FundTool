import SwiftUI

struct DetailView: View {
    @EnvironmentObject private var store: FundStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if let error = store.lastError {
                    Text(error)
                        .foregroundStyle(.red)
                        .padding(10)
                        .background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                }
                ProfitSummaryView(summary: store.summary, realNav: store.realNav)
                MetricsRowView(summary: store.summary, realNav: store.realNav, count: store.realtimeHoldings.count)
                TrendChartView(points: store.trendPoints)
                    .frame(height: 260)
                HoldingsTableView(rows: store.realtimeHoldings)
                footer
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(store.fundName.isEmpty ? "基金净值实时估算" : store.fundName)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(store.fundName.isEmpty ? "实时穿透估算中..." : store.fundName)
                    .font(.largeTitle.weight(.semibold))
                    .lineLimit(1)
                HStack(spacing: 10) {
                    Label(store.fundCode, systemImage: "number")
                    Label(store.marketClock.status, systemImage: store.marketClock.isTrading ? "dot.radiowaves.left.and.right" : "pause.circle")
                    Text(store.marketClock.detail)
                }
                .font(.callout)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if store.isLoading {
                ProgressView()
                    .controlSize(.small)
                    .padding(.top, 6)
            }
        }
    }

    private var footer: some View {
        HStack {
            Label(store.statusMessage, systemImage: "clock")
            Spacer()
            Text("截止时间：\(store.marketClock.timeText)")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.top, 2)
    }
}
