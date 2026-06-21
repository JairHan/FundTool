import Foundation

final class FundAPI {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchFundHoldings(fundCode: String) async throws -> (String, [Holding]) {
        let url = URL(string: "http://fundf10.eastmoney.com/FundArchivesDatas.aspx?type=jjcc&code=\(fundCode)&topline=100&year=&month=")!
        var request = URLRequest(url: url, timeoutInterval: 8)
        request.setValue("http://fundf10.eastmoney.com/ccmx_\(fundCode).html", forHTTPHeaderField: "Referer")
        let (data, _) = try await session.data(for: request)
        let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .gb18030) ?? ""

        let fundName = HTMLRegex.firstMatch("<label class=['\\\"]left['\\\"]><a title=['\\\"]([^'\\\"]+)['\\\"]", in: text) ?? ""
        let tbody = HTMLRegex.firstMatch("<tbody>(.*?)</tbody>", in: text, options: [.dotMatchesLineSeparators]) ?? text
        let rows = HTMLRegex.allMatches("<tr>(.*?)</tr>", in: tbody, options: [.dotMatchesLineSeparators])

        let holdings = rows.compactMap { rowMatch -> Holding? in
            guard let row = rowMatch.first else { return nil }
            let names = HTMLRegex.allMatches("<a href=['\\\"][^'\\\"]*['\\\"]>([^<]+)</a>", in: row).compactMap(\.first)
            guard names.count >= 2 else { return nil }
            guard let weightText = HTMLRegex.firstMatch("<td class=['\\\"]tor['\\\"]>(\\d+\\.\\d+)%</td>", in: row),
                  let weight = Double(weightText)
            else { return nil }
            return Holding(name: names[1].trimmingCharacters(in: .whitespacesAndNewlines), code: marketCode(from: names[0]), weight: weight)
        }

        return (fundName, holdings)
    }

    func fetchRealtimeData(holdings: [Holding]) async throws -> [RealtimeHolding] {
        guard !holdings.isEmpty else { return [] }
        let list = holdings.map(\.code).joined(separator: ",")
        let url = URL(string: "http://hq.sinajs.cn/list=\(list)")!
        var request = URLRequest(url: url, timeoutInterval: 8)
        request.setValue("http://finance.sina.com.cn/", forHTTPHeaderField: "Referer")
        let (data, _) = try await session.data(for: request)
        let text = String(data: data, encoding: .gb18030) ?? String(data: data, encoding: .utf8) ?? ""

        return holdings.map { holding in
            let pattern = "var hq_str_\(NSRegularExpression.escapedPattern(for: holding.code))=\"(.*?)\";"
            let raw = HTMLRegex.firstMatch(pattern, in: text) ?? ""
            let fields = raw.components(separatedBy: ",")
            let change: Double
            if holding.code.hasPrefix("hk"), fields.count > 8 {
                change = Double(fields[8]) ?? 0
            } else if fields.count > 3 {
                let price = Double(fields[3]) ?? 0
                let previousClose = Double(fields[2]) ?? 0
                change = previousClose > 0 ? (price - previousClose) / previousClose * 100 : 0
            } else {
                change = 0
            }
            return RealtimeHolding(
                name: holding.name,
                code: holding.code,
                weight: holding.weight,
                changePercent: (change * 100).rounded() / 100,
                contribution: (change * holding.weight / 100 * 10000).rounded() / 10000
            )
        }
    }

    func fetchRealNav(fundCode: String) async -> RealNav {
        if let nav = try? await fetchRealNavFromAPI(fundCode: fundCode) {
            return nav
        }
        if let nav = try? await fetchRealNavFromPage(fundCode: fundCode) {
            return nav
        }
        return .empty
    }

    private func fetchRealNavFromAPI(fundCode: String) async throws -> RealNav? {
        var components = URLComponents(string: "https://api.fund.eastmoney.com/f10/lsjz")!
        components.queryItems = [
            URLQueryItem(name: "fundCode", value: fundCode),
            URLQueryItem(name: "pageIndex", value: "1"),
            URLQueryItem(name: "pageSize", value: "2")
        ]
        var request = URLRequest(url: components.url!, timeoutInterval: 6)
        request.setValue("https://fundf10.eastmoney.com/jjjz_\(fundCode).html", forHTTPHeaderField: "Referer")
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await session.data(for: request)
        let payload = try JSONDecoder().decode(EastmoneyNavResponse.self, from: data)
        guard let latest = payload.data.rows.first else { return nil }
        var calculated = latest.changeText
        if payload.data.rows.count >= 2,
           let latestValue = Double(latest.nav),
           let previousValue = Double(payload.data.rows[1].nav),
           previousValue > 0 {
            calculated = String((latestValue - previousValue) / previousValue * 100)
        }
        return RealNav(
            date: latest.date,
            nav: latest.nav,
            displayChange: Double(latest.changeText.replacingOccurrences(of: "%", with: "")) ?? 0,
            calculatedChange: Double(calculated.replacingOccurrences(of: "%", with: "")) ?? 0
        )
    }

    private func fetchRealNavFromPage(fundCode: String) async throws -> RealNav? {
        let url = URL(string: "http://fund.eastmoney.com/\(fundCode).html")!
        let (data, _) = try await session.data(from: url)
        let text = String(data: data, encoding: .utf8) ?? ""
        guard let date = HTMLRegex.firstMatch("单位净值.*?\\(\\s*(?:</span>)?\\s*([^)<]+)\\)", in: text, options: [.dotMatchesLineSeparators]),
              let values = HTMLRegex.allMatches("单位净值.*?<dd class=\"dataNums\">\\s*<span[^>]*>([^<]+)</span>\\s*<span[^>]*>([^<]+)</span>", in: text, options: [.dotMatchesLineSeparators]).first,
              values.count >= 2
        else { return nil }
        let change = Double(values[1].replacingOccurrences(of: "%", with: "")) ?? 0
        return RealNav(date: date.trimmingCharacters(in: .whitespacesAndNewlines), nav: values[0], displayChange: change, calculatedChange: change)
    }

    private func marketCode(from rawCode: String) -> String {
        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard code.allSatisfy(\.isNumber) else { return code }
        if code.count == 5 {
            return "hk\(code)"
        }
        if code.hasPrefix("6") {
            return "sh\(code)"
        }
        if code.hasPrefix("0") || code.hasPrefix("3") {
            return "sz\(code)"
        }
        return code
    }
}

private struct EastmoneyNavResponse: Decodable {
    let data: NavData

    enum CodingKeys: String, CodingKey {
        case data = "Data"
    }
}

private struct NavData: Decodable {
    let rows: [NavRow]

    enum CodingKeys: String, CodingKey {
        case rows = "LSJZList"
    }
}

private struct NavRow: Decodable {
    let date: String
    let nav: String
    let changeText: String

    enum CodingKeys: String, CodingKey {
        case date = "FSRQ"
        case nav = "DWJZ"
        case changeText = "JZZZL"
    }
}

private extension String.Encoding {
    static let gb18030 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
}
