import Foundation

enum CurrencyFormatter {
    static func format(_ amount: Double, compact: Bool = false) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "₹"
        formatter.currencyCode = "INR"
        formatter.locale = Locale(identifier: "en_IN")
        formatter.maximumFractionDigits = compact ? 1 : 0

        if compact {
            let absAmount = abs(amount)
            if absAmount >= 10_000_000 {
                return "₹\(String(format: "%.1f Cr", amount / 10_000_000))"
            } else if absAmount >= 100_000 {
                return "₹\(String(format: "%.1f L", amount / 100_000))"
            }
        }

        return formatter.string(from: NSNumber(value: amount)) ?? "₹\(Int(amount))"
    }

    static func formatPercent(_ value: Double) -> String {
        let sign = value >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.0f", value))%"
    }
}

enum DateHelpers {
    static let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    static let shortFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    static func startOfMonth(for date: Date = Date()) -> Date {
        Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: date)) ?? date
    }

    static func startOfPreviousMonth(from date: Date = Date()) -> Date {
        let start = startOfMonth(for: date)
        return Calendar.current.date(byAdding: .month, value: -1, to: start) ?? start
    }

    static func endOfPreviousMonth(from date: Date = Date()) -> Date {
        let start = startOfMonth(for: date)
        return Calendar.current.date(byAdding: .day, value: -1, to: start) ?? start
    }

    static func parseFlexible(_ string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let formats = [
            "yyyy-MM-dd", "dd-MM-yyyy", "dd/MM/yyyy", "MM/dd/yyyy",
            "d-M-yyyy", "d/M/yyyy", "yyyy/MM/dd", "dd MMM yyyy"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_IN")
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: trimmed) { return date }
        }
        return nil
    }
}

enum CSVParser {
    static func parse(content: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false
        var i = content.startIndex

        while i < content.endIndex {
            let char = content[i]

            if inQuotes {
                if char == "\"" {
                    let next = content.index(after: i)
                    if next < content.endIndex && content[next] == "\"" {
                        currentField.append("\"")
                        i = content.index(after: next)
                        continue
                    } else {
                        inQuotes = false
                    }
                } else {
                    currentField.append(char)
                }
            } else {
                switch char {
                case "\"":
                    inQuotes = true
                case ",":
                    currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
                    currentField = ""
                case "\n", "\r":
                    if char == "\r", content.index(after: i) < content.endIndex, content[content.index(after: i)] == "\n" {
                        i = content.index(after: i)
                    }
                    currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
                    if !currentRow.allSatisfy({ $0.isEmpty }) {
                        rows.append(currentRow)
                    }
                    currentRow = []
                    currentField = ""
                default:
                    currentField.append(char)
                }
            }
            i = content.index(after: i)
        }

        currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
        if !currentRow.allSatisfy({ $0.isEmpty }) {
            rows.append(currentRow)
        }

        return rows
    }

    static func headerMap(_ headers: [String]) -> [String: Int] {
        var map: [String: Int] = [:]
        for (index, header) in headers.enumerated() {
            let key = header.lowercased()
                .replacingOccurrences(of: " ", with: "_")
                .replacingOccurrences(of: "-", with: "_")
            map[key] = index
        }
        return map
    }

    static func value(_ row: [String], map: [String: Int], keys: [String]) -> String {
        for key in keys {
            if let index = map[key.lowercased()], index < row.count {
                return row[index]
            }
        }
        return ""
    }

    static func doubleValue(_ row: [String], map: [String: Int], keys: [String]) -> Double {
        let raw = value(row, map: map, keys: keys)
            .replacingOccurrences(of: "₹", with: "")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespaces)
        return Double(raw) ?? 0
    }
}
