import SwiftUI

struct SidebarView: View {
    @EnvironmentObject private var store: FundStore
    @State private var codeDraft = ""
    @State private var investmentDraft = ""
    @FocusState private var focusedField: Field?
    private let actionColumns = [
        GridItem(.adaptive(minimum: 56, maximum: 72), spacing: 8)
    ]

    private enum Field {
        case investmentAmount
    }

    var body: some View {
        List {
            Section("关注列表") {
                if store.favoriteFunds.isEmpty {
                    Label("暂无关注基金", systemImage: "star")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.favoriteFunds) { favorite in
                        favoriteRow(favorite)
                    }
                }
            }

            Section("参数设置") {
                HStack(spacing: 8) {
                    TextField("基金代码", text: $codeDraft)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit {
                            store.switchFund(to: codeDraft)
                        }
                        .onAppear {
                            codeDraft = store.fundCode
                        }

                    Button {
                        store.switchFund(to: codeDraft)
                    } label: {
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    .buttonStyle(.borderless)
                    .help("切换基金")
                }

                LazyVGrid(columns: actionColumns, alignment: .leading, spacing: 8) {
                    sidebarAction("shuffle", "换一只基金") {
                        store.randomFund()
                        codeDraft = store.fundCode
                    }
                    sidebarAction("star", "加入关注") {
                        store.addCurrentFavorite()
                    }
                    sidebarAction("pin", "置顶当前") {
                        store.pinCurrentFavorite()
                    }
                    .disabled(!store.favoriteFunds.contains(where: { $0.code == store.fundCode }))
                    sidebarAction("star.slash", "从关注移除") {
                        store.removeCurrentFavorite()
                    }
                    .disabled(!store.favoriteFunds.contains(where: { $0.code == store.fundCode }))
                }

                Divider()

                investmentAmountEditor

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("剩余仓位预估")
                        Spacer()
                        Text(FondFormatters.pct(store.remainingChange))
                            .foregroundStyle(FondDesign.valueColor(store.remainingChange))
                            .monospacedDigit()
                    }
                    Slider(value: $store.remainingChange, in: -20...20, step: 0.1)
                }
            }

            Section("刷新设置") {
                Toggle("自动刷新", isOn: $store.autoRefresh)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("刷新频率")
                        Spacer()
                        Text("\(Int(store.refreshInterval)) 秒")
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $store.refreshInterval, in: 1...60, step: 1)
                }
                Text("\(store.marketClock.status)｜\(store.marketClock.detail)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Fond")
        .onAppear {
            syncInvestmentDraft()
        }
        .onChange(of: store.fundCode) { _, _ in
            syncInvestmentDraft()
        }
        .onChange(of: store.investmentAmount) { _, _ in
            if focusedField != .investmentAmount {
                syncInvestmentDraft()
            }
        }
        .onChange(of: focusedField) { _, newValue in
            if newValue != .investmentAmount {
                commitInvestmentDraft()
            }
        }
    }

    private func favoriteRow(_ favorite: FavoriteFund) -> some View {
        FavoriteFundRow(
            favorite: favorite,
            isSelected: favorite.code == store.fundCode
        ) {
            store.switchFund(to: favorite.code)
            codeDraft = favorite.code
        }
        .listRowInsets(EdgeInsets(top: 2, leading: 4, bottom: 2, trailing: 4))
    }

    private var investmentAmountEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label("持仓总金额", systemImage: "banknote.fill")
                    .font(.headline)
                Spacer()
                Text("收益试算")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.12), in: Capsule())
            }

            HStack(spacing: 8) {
                Text("¥")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.secondary)

                TextField("0.00", text: $investmentDraft)
                    .focused($focusedField, equals: .investmentAmount)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .onSubmit {
                        commitInvestmentDraft()
                    }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(focusedField == .investmentAmount ? Color.accentColor.opacity(0.45) : FondDesign.separator, lineWidth: focusedField == .investmentAmount ? 1.1 : 0.8)
            }

            Text("用于计算今日估算收益和实际收益")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(FondDesign.separator, lineWidth: 0.8)
        }
    }

    private func sidebarAction(_ systemImage: String, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .frame(maxWidth: .infinity, minHeight: 24)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .help(help)
    }

    private func syncInvestmentDraft() {
        investmentDraft = String(format: "%.2f", store.investmentAmount)
    }

    private func commitInvestmentDraft() {
        let normalized = investmentDraft
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let amount = Double(normalized), amount >= 0 else {
            syncInvestmentDraft()
            return
        }
        store.updateInvestmentAmount(amount)
        investmentDraft = String(format: "%.2f", amount)
    }
}

private struct FavoriteFundRow: View {
    let favorite: FavoriteFund
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: isSelected ? "chart.line.uptrend.xyaxis.circle.fill" : "chart.line.uptrend.xyaxis.circle")
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                    .frame(width: 18)

                VStack(alignment: .leading, spacing: 2) {
                    Text(favorite.displayName)
                        .font(.headline)
                        .lineLimit(1)
                    Text("# \(favorite.code)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(rowBackground, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(rowBorderColor, lineWidth: rowBorderWidth)
            }
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .animation(.easeOut(duration: 0.12), value: isSelected)
    }

    private var rowBackground: Color {
        if isSelected {
            return Color.accentColor.opacity(0.10)
        }
        if isHovered {
            return Color.secondary.opacity(0.07)
        }
        return .clear
    }

    private var rowBorderColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.72)
        }
        if isHovered {
            return Color.secondary.opacity(0.30)
        }
        return .clear
    }

    private var rowBorderWidth: CGFloat {
        isSelected ? 1.15 : (isHovered ? 0.85 : 0)
    }
}
