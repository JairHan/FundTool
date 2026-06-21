import Foundation

enum MarketClockService {
    private static let shanghaiTimeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current

    static func current(now: Date = Date()) -> MarketClock {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = shanghaiTimeZone

        let weekday = calendar.component(.weekday, from: now)
        let seconds = secondsFromMidnight(now, calendar: calendar)
        let morningStart = 9 * 3600 + 30 * 60
        let morningEnd = 11 * 3600 + 30 * 60
        let afternoonStart = 13 * 3600
        let afternoonEnd = 15 * 3600
        let isWeekday = (2...6).contains(weekday)
        let isTrading = isWeekday && ((morningStart...morningEnd).contains(seconds) || (afternoonStart...afternoonEnd).contains(seconds))

        let status: String
        let detail: String
        if !isWeekday {
            status = "非交易日"
            detail = "自动刷新已暂停"
        } else if seconds < morningStart {
            status = "未开盘"
            detail = "自动刷新将在 09:30 后开启"
        } else if seconds > morningEnd && seconds < afternoonStart {
            status = "午间休市"
            detail = "自动刷新将在 13:00 后恢复"
        } else if seconds > afternoonEnd {
            status = "已收盘"
            detail = "自动刷新已暂停"
        } else {
            status = "交易中"
            detail = "自动刷新运行中"
        }

        return MarketClock(
            now: now,
            isTrading: isTrading,
            status: status,
            detail: detail,
            timeText: FondFormatters.dateTime.string(from: now)
        )
    }

    private static func secondsFromMidnight(_ date: Date, calendar: Calendar) -> Int {
        let components = calendar.dateComponents([.hour, .minute, .second], from: date)
        return (components.hour ?? 0) * 3600 + (components.minute ?? 0) * 60 + (components.second ?? 0)
    }
}
