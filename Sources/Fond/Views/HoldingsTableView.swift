import SwiftUI

struct HoldingsTableView: View {
    let rows: [RealtimeHolding]

    private var rankedRows: [RankedHolding] {
        rows.enumerated().map { RankedHolding(rank: $0.offset + 1, holding: $0.element) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "详细持仓变动", subtitle: rows.isEmpty ? "等待行情数据" : "\(rows.count) 只股票")

            Table(rankedRows) {
                TableColumn("排名") { row in
                    Text("\(row.rank)")
                        .monospacedDigit()
                }
                .width(48)

                TableColumn("名称") { row in
                    Text(row.holding.name)
                }

                TableColumn("代码") { row in
                    Text(row.holding.code)
                        .foregroundStyle(.secondary)
                }
                .width(100)

                TableColumn("持仓占比") { row in
                    Text(FondFormatters.pct(row.holding.weight))
                        .monospacedDigit()
                }
                .width(100)

                TableColumn("实时涨跌") { row in
                    Text(FondFormatters.pct(row.holding.changePercent))
                        .foregroundStyle(row.holding.changePercent >= 0 ? .red : .green)
                        .monospacedDigit()
                }
                .width(100)

                TableColumn("贡献度") { row in
                    Text(FondFormatters.pct(row.holding.contribution))
                        .foregroundStyle(row.holding.contribution >= 0 ? .red : .green)
                        .monospacedDigit()
                }
                .width(100)
            }
            .frame(minHeight: 260)
        }
        .fondPanel()
    }
}

private struct RankedHolding: Identifiable {
    let rank: Int
    let holding: RealtimeHolding

    var id: String { holding.id }
}
