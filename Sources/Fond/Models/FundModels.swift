import Foundation

struct FavoriteFund: Codable, Identifiable, Equatable {
    var code: String
    var name: String

    var id: String { code }
    var displayName: String { name.isEmpty ? "未命名基金" : name }
}

struct InvestmentRecord: Codable, Equatable {
    var name: String
    var amount: Double
    var lastDate: String
}

struct Holding: Codable, Identifiable, Equatable {
    var name: String
    var code: String
    var weight: Double

    var id: String { code }
}

struct RealtimeHolding: Identifiable, Equatable {
    var name: String
    var code: String
    var weight: Double
    var changePercent: Double
    var contribution: Double

    var id: String { code }
}

struct RealNav: Equatable {
    var date: String
    var nav: String
    var displayChange: Double
    var calculatedChange: Double

    static let empty = RealNav(date: "", nav: "-", displayChange: 0, calculatedChange: 0)
}

struct TrendPoint: Identifiable, Equatable {
    var id = UUID()
    var time: Date
    var estimate: Double
}

struct MarketClock: Equatable {
    var now: Date
    var isTrading: Bool
    var status: String
    var detail: String
    var timeText: String
}

struct EstimateSummary: Equatable {
    var topTotalWeight: Double
    var topContribution: Double
    var remainingWeight: Double
    var finalEstimate: Double
    var todayProfit: Double
    var latestActualProfit: Double
}
