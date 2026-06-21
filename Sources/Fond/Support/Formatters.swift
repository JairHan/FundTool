import Foundation

enum FondFormatters {
    static let currency: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "CNY"
        formatter.currencySymbol = "¥"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter
    }()

    static let percent: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter
    }()

    static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    static let dateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        return formatter
    }()

    static func yuan(_ value: Double) -> String {
        currency.string(from: NSNumber(value: value)) ?? String(format: "¥%.2f", value)
    }

    static func pct(_ value: Double) -> String {
        "\(percent.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value))%"
    }
}

extension String {
    var normalizedFundCode: String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.allSatisfy(\.isNumber), trimmed.count <= 6 else {
            return trimmed
        }
        return String(repeating: "0", count: max(0, 6 - trimmed.count)) + trimmed
    }
}

extension Double {
    var signedColorIsPositive: Bool { self > 0 }
}
