import Foundation

struct BusinessMetrics {
    var revenue: Double = 0
    var expenses: Double = 0
    var purchaseCosts: Double = 0
    var grossProfit: Double = 0
    var netProfit: Double = 0
    var receivables: Double = 0
    var overdueAmount: Double = 0
    var revenueGrowthPercent: Double = 0
    var lowStockCount: Int = 0
}

struct CustomerSummary: Identifiable {
    let id = UUID()
    let name: String
    let totalPurchases: Double
    let outstanding: Double
    let transactionCount: Int
}

struct ProductSummary: Identifiable {
    let id = UUID()
    let name: String
    let revenue: Double
    let profit: Double
    let quantitySold: Double
    let marginPercent: Double
}

struct CitySummary: Identifiable {
    let id = UUID()
    let city: String
    let revenue: Double
    let growthPercent: Double
}

struct MonthlyRevenue: Identifiable {
    let id = UUID()
    let month: String
    let revenue: Double
    let profit: Double
}

struct BusinessInsight: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let detail: String
    let severity: InsightSeverity
}

enum InsightSeverity {
    case positive, neutral, warning, critical

    var color: String {
        switch self {
        case .positive: return "green"
        case .neutral: return "blue"
        case .warning: return "orange"
        case .critical: return "red"
        }
    }
}

struct AnalyticsService {
    static func computeMetrics(
        sales: [SaleRecord],
        expenses: [ExpenseRecord],
        purchases: [PurchaseRecord],
        products: [Product]
    ) -> BusinessMetrics {
        let revenue = sales.reduce(0) { $0 + $1.revenue }
        let grossProfit = sales.reduce(0) { $0 + $1.grossProfit }
        let expenseTotal = expenses.reduce(0) { $0 + $1.amount }
        let purchaseTotal = purchases.reduce(0) { $0 + $1.totalCost }
        let receivables = sales.reduce(0) { $0 + $1.outstanding }
        let overdue = sales.filter(\.isOverdue).reduce(0) { $0 + $1.outstanding }
        let lowStock = products.filter(\.isLowStock).count

        let thisMonthStart = DateHelpers.startOfMonth()
        let lastMonthStart = DateHelpers.startOfPreviousMonth()
        let thisMonthRevenue = sales.filter { $0.date >= thisMonthStart }.reduce(0) { $0 + $1.revenue }
        let lastMonthRevenue = sales.filter { $0.date >= lastMonthStart && $0.date < thisMonthStart }
            .reduce(0) { $0 + $1.revenue }

        let growth: Double
        if lastMonthRevenue > 0 {
            growth = ((thisMonthRevenue - lastMonthRevenue) / lastMonthRevenue) * 100
        } else {
            growth = thisMonthRevenue > 0 ? 100 : 0
        }

        return BusinessMetrics(
            revenue: revenue,
            expenses: expenseTotal,
            purchaseCosts: purchaseTotal,
            grossProfit: grossProfit,
            netProfit: grossProfit - expenseTotal - purchaseTotal,
            receivables: receivables,
            overdueAmount: overdue,
            revenueGrowthPercent: growth,
            lowStockCount: lowStock
        )
    }

    static func topCustomers(from sales: [SaleRecord], limit: Int = 5) -> [CustomerSummary] {
        let grouped = Dictionary(grouping: sales, by: { $0.customerName.trimmingCharacters(in: .whitespaces) })
        return grouped.map { name, records in
            CustomerSummary(
                name: name,
                totalPurchases: records.reduce(0) { $0 + $1.revenue },
                outstanding: records.reduce(0) { $0 + $1.outstanding },
                transactionCount: records.count
            )
        }
        .sorted { $0.totalPurchases > $1.totalPurchases }
        .prefix(limit)
        .map { $0 }
    }

    static func topOutstandingCustomers(from sales: [SaleRecord], limit: Int = 5) -> [CustomerSummary] {
        topCustomers(from: sales, limit: Int.max)
            .filter { $0.outstanding > 0 }
            .sorted { $0.outstanding > $1.outstanding }
            .prefix(limit)
            .map { $0 }
    }

    static func topProducts(from sales: [SaleRecord], limit: Int = 5) -> [ProductSummary] {
        let grouped = Dictionary(grouping: sales, by: { $0.productName.trimmingCharacters(in: .whitespaces) })
        return grouped.map { name, records in
            let revenue = records.reduce(0) { $0 + $1.revenue }
            let profit = records.reduce(0) { $0 + $1.grossProfit }
            let qty = records.reduce(0) { $0 + $1.quantity }
            let margin = revenue > 0 ? (profit / revenue) * 100 : 0
            return ProductSummary(name: name, revenue: revenue, profit: profit, quantitySold: qty, marginPercent: margin)
        }
        .sorted { $0.revenue > $1.revenue }
        .prefix(limit)
        .map { $0 }
    }

    static func cityPerformance(from sales: [SaleRecord]) -> [CitySummary] {
        let thisMonthStart = DateHelpers.startOfMonth()
        let lastMonthStart = DateHelpers.startOfPreviousMonth()
        let cities = Set(sales.map { $0.city }.filter { !$0.isEmpty })

        return cities.map { city in
            let citySales = sales.filter { $0.city == city }
            let totalRevenue = citySales.reduce(0) { $0 + $1.revenue }
            let thisMonth = citySales.filter { $0.date >= thisMonthStart }.reduce(0) { $0 + $1.revenue }
            let lastMonth = citySales.filter { $0.date >= lastMonthStart && $0.date < thisMonthStart }
                .reduce(0) { $0 + $1.revenue }
            let growth = lastMonth > 0 ? ((thisMonth - lastMonth) / lastMonth) * 100 : (thisMonth > 0 ? 100 : 0)
            return CitySummary(city: city, revenue: totalRevenue, growthPercent: growth)
        }
        .sorted { $0.revenue > $1.revenue }
    }

    static func monthlyTrend(from sales: [SaleRecord], months: Int = 6) -> [MonthlyRevenue] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"

        var result: [MonthlyRevenue] = []
        for offset in (0..<months).reversed() {
            guard let monthDate = calendar.date(byAdding: .month, value: -offset, to: DateHelpers.startOfMonth()) else { continue }
            let nextMonth = calendar.date(byAdding: .month, value: 1, to: monthDate) ?? monthDate
            let monthSales = sales.filter { $0.date >= monthDate && $0.date < nextMonth }
            result.append(MonthlyRevenue(
                month: formatter.string(from: monthDate),
                revenue: monthSales.reduce(0) { $0 + $1.revenue },
                profit: monthSales.reduce(0) { $0 + $1.grossProfit }
            ))
        }
        return result
    }

    static func expenseByCategory(from expenses: [ExpenseRecord]) -> [(category: String, amount: Double)] {
        let grouped = Dictionary(grouping: expenses, by: \.category)
        return grouped.map { ($0.key, $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.amount > $1.amount }
    }
}
