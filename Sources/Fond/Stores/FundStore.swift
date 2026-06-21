import Combine
import Foundation

@MainActor
final class FundStore: ObservableObject {
    @Published var fundCode = "001811"
    @Published var fundName = ""
    @Published var favoriteFunds: [FavoriteFund] = []
    @Published var investmentRecords: [String: InvestmentRecord] = [:]
    @Published var fundCodes: [String] = ["001811", "161725", "512690", "005827", "163406", "003095", "005911", "001838", "161022", "519670"]
    @Published var holdings: [Holding] = []
    @Published var realtimeHoldings: [RealtimeHolding] = []
    @Published var realNav = RealNav.empty
    @Published var trendPoints: [TrendPoint] = []
    @Published var remainingChange: Double = 0
    @Published var investmentAmount: Double = 10000
    @Published var autoRefresh = true
    @Published var refreshInterval: Double = 2
    @Published var marketClock = MarketClockService.current()
    @Published var isLoading = false
    @Published var statusMessage = "准备就绪"
    @Published var lastError: String?

    private let storage = JSONStorage()
    private let api = FundAPI()
    private var refreshTask: Task<Void, Never>?

    var summary: EstimateSummary {
        let topTotalWeight = realtimeHoldings.reduce(0) { $0 + $1.weight }
        let topContribution = realtimeHoldings.reduce(0) { $0 + $1.contribution }
        let remainingWeight = max(0, 100 - topTotalWeight)
        let finalEstimate = topContribution + remainingChange * (remainingWeight / 100)
        let todayProfit = investmentAmount * finalEstimate / 100
        let actualProfit = calculateActualProfit(currentAmount: investmentAmount, changePercent: realNav.calculatedChange)
        return EstimateSummary(
            topTotalWeight: topTotalWeight,
            topContribution: topContribution,
            remainingWeight: remainingWeight,
            finalEstimate: finalEstimate,
            todayProfit: todayProfit,
            latestActualProfit: actualProfit
        )
    }

    func bootstrap() async {
        favoriteFunds = storage.load([FavoriteFund].self, from: "favorite_funds.json", fallback: [])
        investmentRecords = storage.load([String: InvestmentRecord].self, from: "invest_cache.json", fallback: [:])
        fundCodes = storage.load([String].self, from: "fund_codes_cache.json", fallback: fundCodes)
        syncInvestmentAmount()
        await refreshHoldings()
        startAutoRefreshLoop()
    }

    func switchFund(to code: String) {
        fundCode = code.normalizedFundCode
        fundName = ""
        holdings = []
        realtimeHoldings = []
        realNav = .empty
        trendPoints = []
        syncInvestmentAmount()
        Task { await refreshHoldings() }
    }

    func randomFund() {
        guard let random = fundCodes.randomElement() else { return }
        switchFund(to: random)
    }

    func addCurrentFavorite() {
        let favorite = FavoriteFund(code: fundCode, name: fundName)
        if let index = favoriteFunds.firstIndex(where: { $0.code == fundCode }) {
            if !fundName.isEmpty {
                favoriteFunds[index].name = fundName
            }
        } else {
            favoriteFunds.append(favorite)
        }
        storage.save(favoriteFunds, to: "favorite_funds.json")
    }

    func removeCurrentFavorite() {
        favoriteFunds.removeAll { $0.code == fundCode }
        storage.save(favoriteFunds, to: "favorite_funds.json")
    }

    func pinCurrentFavorite() {
        guard let index = favoriteFunds.firstIndex(where: { $0.code == fundCode }) else { return }
        let item = favoriteFunds.remove(at: index)
        favoriteFunds.insert(item, at: 0)
        storage.save(favoriteFunds, to: "favorite_funds.json")
    }

    func updateInvestmentAmount(_ amount: Double) {
        investmentAmount = amount
        investmentRecords[fundCode] = InvestmentRecord(name: fundName, amount: amount, lastDate: investmentRecords[fundCode]?.lastDate ?? "")
        storage.save(investmentRecords, to: "invest_cache.json")
    }

    func refreshHoldings() async {
        guard !fundCode.isEmpty else { return }
        isLoading = true
        lastError = nil
        statusMessage = "正在获取基金持仓..."
        do {
            let result = try await api.fetchFundHoldings(fundCode: fundCode)
            fundName = result.0
            holdings = result.1
            updateFavoriteNameIfNeeded()
            await refreshRealtime()
        } catch {
            lastError = "持仓获取失败：\(error.localizedDescription)"
        }
        isLoading = false
    }

    func refreshRealtime() async {
        marketClock = MarketClockService.current()
        guard !holdings.isEmpty else { return }
        do {
            realtimeHoldings = try await api.fetchRealtimeData(holdings: holdings)
            realNav = await api.fetchRealNav(fundCode: fundCode)
            applyCompoundingIfNeeded()
            appendTrendPoint()
            statusMessage = "行情更新时间：\(marketClock.timeText)"
        } catch {
            lastError = "实时行情获取失败：\(error.localizedDescription)"
        }
    }

    func startAutoRefreshLoop() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let interval = max(1, self.refreshInterval)
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                if self.autoRefresh {
                    await self.refreshRealtime()
                } else {
                    self.marketClock = MarketClockService.current()
                }
            }
        }
    }

    private func syncInvestmentAmount() {
        investmentAmount = investmentRecords[fundCode]?.amount ?? 10000
    }

    private func updateFavoriteNameIfNeeded() {
        guard !fundName.isEmpty, let index = favoriteFunds.firstIndex(where: { $0.code == fundCode }) else { return }
        favoriteFunds[index].name = fundName
        storage.save(favoriteFunds, to: "favorite_funds.json")
    }

    private func applyCompoundingIfNeeded() {
        guard !realNav.date.isEmpty, realNav.date != "-" else { return }
        let record = investmentRecords[fundCode] ?? InvestmentRecord(name: fundName, amount: investmentAmount, lastDate: "")
        if record.lastDate.isEmpty {
            investmentRecords[fundCode] = InvestmentRecord(name: fundName, amount: investmentAmount, lastDate: realNav.date)
            storage.save(investmentRecords, to: "invest_cache.json")
        } else if record.lastDate != realNav.date {
            let newAmount = (record.amount * (1 + realNav.calculatedChange / 100) * 100).rounded() / 100
            investmentRecords[fundCode] = InvestmentRecord(name: fundName, amount: newAmount, lastDate: realNav.date)
            investmentAmount = newAmount
            storage.save(investmentRecords, to: "invest_cache.json")
        }
    }

    private func appendTrendPoint() {
        trendPoints.append(TrendPoint(time: Date(), estimate: summary.finalEstimate))
        if trendPoints.count > 1000 {
            trendPoints = Array(trendPoints.suffix(1000))
        }
    }

    private func calculateActualProfit(currentAmount: Double, changePercent: Double) -> Double {
        let changeRate = changePercent / 100
        let growthFactor = 1 + changeRate
        if growthFactor <= 0 {
            return currentAmount * changeRate
        }
        return currentAmount - (currentAmount / growthFactor)
    }
}
