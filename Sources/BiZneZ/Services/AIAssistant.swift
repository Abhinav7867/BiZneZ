import Foundation

struct AssistantMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
    let timestamp: Date = Date()
}

struct AIAssistant {
    static func respond(
        to query: String,
        sales: [SaleRecord],
        expenses: [ExpenseRecord],
        purchases: [PurchaseRecord],
        products: [Product]
    ) -> String {
        let q = query.lowercased()
        let metrics = AnalyticsService.computeMetrics(
            sales: sales, expenses: expenses, purchases: purchases, products: products
        )

        if q.contains("owe") || q.contains("outstanding") || q.contains("receivable") {
            return outstandingCustomersResponse(sales: sales)
        }

        if q.contains("profit") && (q.contains("decrease") || q.contains("down") || q.contains("why") || q.contains("drop")) {
            return profitAnalysisResponse(sales: sales, expenses: expenses, purchases: purchases, metrics: metrics)
        }

        if q.contains("top customer") || q.contains("best customer") || q.contains("biggest customer") {
            return topCustomersResponse(sales: sales)
        }

        if q.contains("top product") || q.contains("best product") || q.contains("best selling") {
            return topProductsResponse(sales: sales)
        }

        if q.contains("revenue") || q.contains("sales") && (q.contains("total") || q.contains("how much")) {
            return """
            **Revenue Summary**
            • Total Revenue: \(CurrencyFormatter.format(metrics.revenue))
            • Gross Profit: \(CurrencyFormatter.format(metrics.grossProfit))
            • Net Profit: \(CurrencyFormatter.format(metrics.netProfit))
            • Monthly Growth: \(CurrencyFormatter.formatPercent(metrics.revenueGrowthPercent))
            """
        }

        if q.contains("expense") || q.contains("spending") {
            return expenseResponse(expenses: expenses, metrics: metrics)
        }

        if q.contains("stock") || q.contains("inventory") || q.contains("low stock") {
            return inventoryResponse(products: products)
        }

        if q.contains("overdue") || q.contains("late payment") {
            return overdueResponse(sales: sales, metrics: metrics)
        }

        if q.contains("city") || q.contains("market") || q.contains("region") {
            return cityResponse(sales: sales)
        }

        if q.contains("insight") || q.contains("summary") || q.contains("overview") {
            return overviewResponse(sales: sales, expenses: expenses, purchases: purchases, products: products, metrics: metrics)
        }

        return """
        I can help you analyze your business data. Try asking:

        • "Which customers owe me the most money?"
        • "Why did profit decrease this month?"
        • "What are my top products?"
        • "Show me expense breakdown"
        • "Which products are low on stock?"
        • "Give me a business overview"
        """
    }

    private static func outstandingCustomersResponse(sales: [SaleRecord]) -> String {
        let customers = AnalyticsService.topOutstandingCustomers(from: sales, limit: 5)
        guard !customers.isEmpty else {
            return "Great news — no outstanding payments from customers!"
        }
        var lines = ["**Top Outstanding Customers:**", ""]
        for (index, c) in customers.enumerated() {
            lines.append("\(index + 1). **\(c.name)** — \(CurrencyFormatter.format(c.outstanding))")
        }
        let total = customers.reduce(0) { $0 + $1.outstanding }
        lines.append("")
        lines.append("Total from top 5: \(CurrencyFormatter.format(total))")
        return lines.joined(separator: "\n")
    }

    private static func profitAnalysisResponse(
        sales: [SaleRecord],
        expenses: [ExpenseRecord],
        purchases: [PurchaseRecord],
        metrics: BusinessMetrics
    ) -> String {
        let thisMonthStart = DateHelpers.startOfMonth()
        let lastMonthStart = DateHelpers.startOfPreviousMonth()

        let thisMonthSales = sales.filter { $0.date >= thisMonthStart }
        let lastMonthSales = sales.filter { $0.date >= lastMonthStart && $0.date < thisMonthStart }

        let thisProfit = thisMonthSales.reduce(0) { $0 + $1.grossProfit }
        let lastProfit = lastMonthSales.reduce(0) { $0 + $1.grossProfit }
        let profitChange = lastProfit > 0 ? ((thisProfit - lastProfit) / lastProfit) * 100 : 0

        let thisExpenses = expenses.filter { $0.date >= thisMonthStart }.reduce(0) { $0 + $1.amount }
        let lastExpenses = expenses.filter { $0.date >= lastMonthStart && $0.date < thisMonthStart }.reduce(0) { $0 + $1.amount }
        let expenseChange = lastExpenses > 0 ? ((thisExpenses - lastExpenses) / lastExpenses) * 100 : 0

        let thisPurchases = purchases.filter { $0.date >= thisMonthStart }.reduce(0) { $0 + $1.totalCost }
        let lastPurchases = purchases.filter { $0.date >= lastMonthStart && $0.date < thisMonthStart }.reduce(0) { $0 + $1.totalCost }
        let purchaseChange = lastPurchases > 0 ? ((thisPurchases - lastPurchases) / lastPurchases) * 100 : 0

        var reasons: [String] = []
        if expenseChange > 5 {
            reasons.append("a \(String(format: "%.0f", expenseChange))% increase in operating expenses")
        }
        if purchaseChange > 5 {
            reasons.append("a \(String(format: "%.0f", purchaseChange))% rise in purchase costs")
        }
        if profitChange < -5 {
            let avgThisPrice = thisMonthSales.isEmpty ? 0 : thisMonthSales.reduce(0) { $0 + $1.unitPrice } / Double(thisMonthSales.count)
            let avgLastPrice = lastMonthSales.isEmpty ? 0 : lastMonthSales.reduce(0) { $0 + $1.unitPrice } / Double(lastMonthSales.count)
            if abs(avgThisPrice - avgLastPrice) < avgLastPrice * 0.02 {
                reasons.append("average selling prices remained largely unchanged")
            }
        }

        if reasons.isEmpty {
            return "Profit this month is \(CurrencyFormatter.format(thisProfit - thisExpenses - thisPurchases)), compared to \(CurrencyFormatter.format(lastProfit - lastExpenses - lastPurchases)) last month. No major cost shifts detected."
        }

        return """
        **Profit Analysis**

        Net profit changed by \(CurrencyFormatter.formatPercent(profitChange)) compared to last month.

        This is primarily due to \(reasons.joined(separator: " while ")).

        • This month gross profit: \(CurrencyFormatter.format(thisProfit))
        • This month expenses: \(CurrencyFormatter.format(thisExpenses))
        • This month purchases: \(CurrencyFormatter.format(thisPurchases))
        """
    }

    private static func topCustomersResponse(sales: [SaleRecord]) -> String {
        let customers = AnalyticsService.topCustomers(from: sales, limit: 5)
        guard !customers.isEmpty else { return "No customer data available. Import a sales file to get started." }
        var lines = ["**Top Customers by Revenue:**", ""]
        for (index, c) in customers.enumerated() {
            lines.append("\(index + 1). **\(c.name)** — \(CurrencyFormatter.format(c.totalPurchases)) (\(c.transactionCount) orders)")
        }
        return lines.joined(separator: "\n")
    }

    private static func topProductsResponse(sales: [SaleRecord]) -> String {
        let products = AnalyticsService.topProducts(from: sales, limit: 5)
        guard !products.isEmpty else { return "No product data available." }
        var lines = ["**Top Products by Revenue:**", ""]
        for (index, p) in products.enumerated() {
            lines.append("\(index + 1). **\(p.name)** — \(CurrencyFormatter.format(p.revenue)) (margin: \(String(format: "%.0f", p.marginPercent))%)")
        }
        return lines.joined(separator: "\n")
    }

    private static func expenseResponse(expenses: [ExpenseRecord], metrics: BusinessMetrics) -> String {
        let byCategory = AnalyticsService.expenseByCategory(from: expenses)
        guard !byCategory.isEmpty else { return "No expense records found. Import an expenses file or add expenses manually." }
        var lines = ["**Expense Breakdown** (Total: \(CurrencyFormatter.format(metrics.expenses)))", ""]
        for item in byCategory.prefix(8) {
            let pct = metrics.expenses > 0 ? (item.amount / metrics.expenses) * 100 : 0
            lines.append("• **\(item.category)**: \(CurrencyFormatter.format(item.amount)) (\(String(format: "%.0f", pct))%)")
        }
        return lines.joined(separator: "\n")
    }

    private static func inventoryResponse(products: [Product]) -> String {
        let lowStock = products.filter(\.isLowStock)
        guard !lowStock.isEmpty else {
            return "All \(products.count) products are above minimum stock levels."
        }
        var lines = ["**Low Stock Alert** (\(lowStock.count) products):", ""]
        for p in lowStock.prefix(10) {
            lines.append("• **\(p.name)**: \(Int(p.currentStock)) units (min: \(Int(p.minimumStock)))")
        }
        return lines.joined(separator: "\n")
    }

    private static func overdueResponse(sales: [SaleRecord], metrics: BusinessMetrics) -> String {
        let overdue = sales.filter(\.isOverdue).sorted { $0.daysOverdue > $1.daysOverdue }
        guard !overdue.isEmpty else { return "No overdue payments — all receivables are current." }
        var lines = ["**Overdue Payments** (Total: \(CurrencyFormatter.format(metrics.overdueAmount)))", ""]
        for sale in overdue.prefix(8) {
            lines.append("• **\(sale.customerName)** — \(CurrencyFormatter.format(sale.outstanding)) (\(sale.daysOverdue) days overdue)")
        }
        return lines.joined(separator: "\n")
    }

    private static func cityResponse(sales: [SaleRecord]) -> String {
        let cities = AnalyticsService.cityPerformance(from: sales)
        guard !cities.isEmpty else { return "No city/region data in sales records." }
        var lines = ["**Market Performance by City:**", ""]
        for city in cities.prefix(6) {
            lines.append("• **\(city.city)**: \(CurrencyFormatter.formatCompact(city.revenue)) — \(CurrencyFormatter.formatPercent(city.growthPercent)) this month")
        }
        return lines.joined(separator: "\n")
    }

    private static func overviewResponse(
        sales: [SaleRecord],
        expenses: [ExpenseRecord],
        purchases: [PurchaseRecord],
        products: [Product],
        metrics: BusinessMetrics
    ) -> String {
        let insights = InsightsEngine.generateInsights(
            sales: sales, expenses: expenses, purchases: purchases, products: products
        )
        var lines = [
            "**Business Overview**",
            "",
            "• Revenue: \(CurrencyFormatter.formatCompact(metrics.revenue))",
            "• Net Profit: \(CurrencyFormatter.formatCompact(metrics.netProfit))",
            "• Receivables: \(CurrencyFormatter.formatCompact(metrics.receivables))",
            "• Overdue: \(CurrencyFormatter.formatCompact(metrics.overdueAmount))",
            "",
            "**Key Insights:**",
            ""
        ]
        for insight in insights.prefix(5) {
            lines.append("\(insight.icon) \(insight.title)")
        }
        return lines.joined(separator: "\n")
    }
}
