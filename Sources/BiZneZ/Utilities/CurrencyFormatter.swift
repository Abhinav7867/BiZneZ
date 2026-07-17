import Foundation

enum CurrencyFormatter {
    private static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencySymbol = "₹"
        f.currencyCode = "INR"
        f.maximumFractionDigits = 0
        f.locale = Locale(identifier: "en_IN")
        return f
    }()

    private static let compactFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 1
        f.locale = Locale(identifier: "en_IN")
        return f
    }()

    static func format(_ amount: Double) -> String {
        formatter.string(from: NSNumber(value: amount)) ?? "₹0"
    }

    static func formatCompact(_ amount: Double) -> String {
        let absAmount = abs(amount)
        let sign = amount < 0 ? "-" : ""
        if absAmount >= 10_000_000 {
            return "\(sign)₹\(compactFormatter.string(from: NSNumber(value: absAmount / 10_000_000)) ?? "0") Cr"
        } else if absAmount >= 100_000 {
            return "\(sign)₹\(compactFormatter.string(from: NSNumber(value: absAmount / 100_000)) ?? "0") L"
        } else if absAmount >= 1_000 {
            return "\(sign)₹\(compactFormatter.string(from: NSNumber(value: absAmount / 1_000)) ?? "0") K"
        }
        return format(amount)
    }

    static func formatPercent(_ value: Double) -> String {
        String(format: "%+.0f%%", value)
    }
}

enum DateHelpers {
    static let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    static let csvFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let altCSVFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "dd/MM/yyyy"
        return f
    }()

    static func parseDate(_ string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespaces)
        if let d = csvFormatter.date(from: trimmed) { return d }
        if let d = altCSVFormatter.date(from: trimmed) { return d }
        return ISO8601DateFormatter().date(from: trimmed)
    }

    static func startOfMonth(for date: Date = Date()) -> Date {
        Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: date)) ?? date
    }

    static func startOfPreviousMonth(from date: Date = Date()) -> Date {
        let monthStart = startOfMonth(for: date)
        return Calendar.current.date(byAdding: .month, value: -1, to: monthStart) ?? date
    }
}
