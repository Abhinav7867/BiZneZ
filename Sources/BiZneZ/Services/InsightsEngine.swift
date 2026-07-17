import Foundation

struct InsightsEngine {
    static func generateInsights(
        sales: [SaleRecord],
        expenses: [ExpenseRecord],
        purchases: [PurchaseRecord],
        products: [Product]
    ) -> [BusinessInsight] {
        var insights: [BusinessInsight] = []
        let metrics = AnalyticsService.computeMetrics(
            sales: sales, expenses: expenses, purchases: purchases, products: products
        )

        // Revenue growth
        if metrics.revenueGrowthPercent != 0 {
            let direction = metrics.revenueGrowthPercent > 0 ? "increased" : "decreased"
            insights.append(BusinessInsight(
                icon: "📈",
                title: "Sales \(direction) \(abs(Int(metrics.revenueGrowthPercent)))% this month",
                detail: "Compared to last month, revenue is \(CurrencyFormatter.formatPercent(metrics.revenueGrowthPercent)).",
                severity: metrics.revenueGrowthPercent > 0 ? .positive : .warning
            ))
        }

        // Receivables concentration
        let outstandingCustomers = AnalyticsService.topOutstandingCustomers(from: sales, limit: 5)
        let totalReceivables = metrics.receivables
        if totalReceivables > 0 && !outstandingCustomers.isEmpty {
            let top5Outstanding = outstandingCustomers.prefix(5).reduce(0) { $0 + $1.outstanding }
            let concentration = (top5Outstanding / totalReceivables) * 100
            if concentration >= 30 {
                insights.append(BusinessInsight(
                    icon: "⚠️",
                    title: "\(Int(concentration))% of receivables from top 5 customers",
                    detail: "Payment risk is concentrated. Consider diversifying your customer base or tightening credit terms.",
                    severity: concentration >= 50 ? .critical : .warning
                ))
            }
        }

        // Overdue payments
        let overdueSales = sales.filter(\.isOverdue).sorted { $0.daysOverdue > $1.daysOverdue }
        if let worst = overdueSales.first {
            insights.append(BusinessInsight(
                icon: "🔴",
                title: "\(worst.customerName) has not paid for \(worst.daysOverdue) days",
                detail: "Outstanding amount: \(CurrencyFormatter.format(worst.outstanding)). Follow up immediately.",
                severity: worst.daysOverdue > 60 ? .critical : .warning
            ))
        }

        // Low margin products
        let products_summary = AnalyticsService.topProducts(from: sales, limit: 10)
        if let highSalesLowMargin = products_summary.first(where: { $0.revenue > 50_000 && $0.marginPercent < 15 }) {
            insights.append(BusinessInsight(
                icon: "💡",
                title: "\(highSalesLowMargin.name) has high sales but low profit margin",
                detail: "Revenue \(CurrencyFormatter.formatCompact(highSalesLowMargin.revenue)) at only \(String(format: "%.0f", highSalesLowMargin.marginPercent))% margin. Review pricing or supplier costs.",
                severity: .neutral
            ))
        }

        // City growth
        let cities = AnalyticsService.cityPerformance(from: sales)
        if let fastest = cities.max(by: { $0.growthPercent < $1.growthPercent }), fastest.growthPercent > 10 {
            insights.append(BusinessInsight(
                icon: "📍",
                title: "\(fastest.city) is your fastest-growing market",
                detail: "Sales grew \(CurrencyFormatter.formatPercent(fastest.growthPercent)) this month. Consider increasing inventory and sales focus there.",
                severity: .positive
            ))
        }

        // Low stock
        let lowStockProducts = products.filter(\.isLowStock)
        if !lowStockProducts.isEmpty {
            insights.append(BusinessInsight(
                icon: "📦",
                title: "\(lowStockProducts.count) products below minimum stock",
                detail: "Products like \(lowStockProducts.prefix(3).map(\.name).joined(separator: ", ")) need restocking.",
                severity: .warning
            ))
        }

        // Profit analysis
        if metrics.netProfit < 0 {
            insights.append(BusinessInsight(
                icon: "🔴",
                title: "Business is operating at a net loss",
                detail: "Net profit is \(CurrencyFormatter.format(metrics.netProfit)). Review expenses and pricing strategy.",
                severity: .critical
            ))
        }

        // Expense spike
        let thisMonthStart = DateHelpers.startOfMonth()
        let lastMonthStart = DateHelpers.startOfPreviousMonth()
        let thisMonthExpenses = expenses.filter { $0.date >= thisMonthStart }.reduce(0) { $0 + $1.amount }
        let lastMonthExpenses = expenses.filter { $0.date >= lastMonthStart && $0.date < thisMonthStart }
            .reduce(0) { $0 + $1.amount }
        if lastMonthExpenses > 0 {
            let expenseGrowth = ((thisMonthExpenses - lastMonthExpenses) / lastMonthExpenses) * 100
            if expenseGrowth > 15 {
                insights.append(BusinessInsight(
                    icon: "💸",
                    title: "Expenses increased \(Int(expenseGrowth))% this month",
                    detail: "Monitor spending categories to protect margins.",
                    severity: .warning
                ))
            }
        }

        return Array(insights.prefix(8))
    }

    static func generateAlerts(
        sales: [SaleRecord],
        products: [Product]
    ) -> [(title: String, message: String, severity: AlertSeverity)] {
        var alerts: [(String, String, AlertSeverity)] = []

        for sale in sales.filter(\.isOverdue).sorted(by: { $0.daysOverdue > $1.daysOverdue }).prefix(5) {
            alerts.append((
                "Payment Overdue",
                "\(sale.customerName) payment overdue \(sale.daysOverdue) days — \(CurrencyFormatter.format(sale.outstanding))",
                sale.daysOverdue > 45 ? .critical : .warning
            ))
        }

        for product in products.filter(\.isLowStock).prefix(5) {
            alerts.append((
                "Low Stock",
                "\(product.name) stock below minimum (\(Int(product.currentStock)) remaining)",
                .warning
            ))
        }

        let cities = AnalyticsService.cityPerformance(from: sales)
        for city in cities.filter({ $0.growthPercent > 20 }).prefix(2) {
            alerts.append((
                "Sales Growth",
                "\(city.city) sales increased \(Int(city.growthPercent))%",
                .info
            ))
        }

        return alerts
    }
}
