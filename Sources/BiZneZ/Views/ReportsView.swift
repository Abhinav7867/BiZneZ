import SwiftUI
import SwiftData
import Charts

enum ReportPeriod: String, CaseIterable {
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"
    case annual = "Annual"
}

struct ReportsView: View {
    @Query private var sales: [SaleRecord]
    @Query private var expenses: [ExpenseRecord]
    @Query private var purchases: [PurchaseRecord]
    @Query private var products: [Product]
    @State private var period: ReportPeriod = .monthly

    private var metrics: BusinessMetrics {
        AnalyticsService.computeMetrics(
            sales: sales, expenses: expenses, purchases: purchases, products: products
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    SectionHeader("Business Reports", subtitle: "Financial reports across time periods")
                    Spacer()
                    Picker("Period", selection: $period) {
                        ForEach(ReportPeriod.allCases, id: \.self) { p in
                            Text(p.rawValue).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 320)
                }

                if sales.isEmpty {
                    EmptyStateView(
                        icon: "doc.text",
                        title: "No Report Data",
                        message: "Import sales data to generate business reports.",
                        actionTitle: nil,
                        action: nil
                    )
                    .frame(height: 300)
                } else {
                    reportSummary
                    revenueChart
                    expenseBreakdown
                    profitAnalysis
                }
            }
            .padding(24)
        }
    }

    private var reportSummary: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
            MetricCard(title: "Revenue", value: CurrencyFormatter.formatCompact(filteredRevenue), icon: "chart.bar.fill")
            MetricCard(title: "Gross Profit", value: CurrencyFormatter.formatCompact(filteredGrossProfit), icon: "arrow.up.circle.fill")
            MetricCard(title: "Expenses", value: CurrencyFormatter.formatCompact(filteredExpenses), icon: "arrow.down.circle.fill")
            MetricCard(title: "Net Profit", value: CurrencyFormatter.formatCompact(filteredGrossProfit - filteredExpenses), icon: "equal.circle.fill")
        }
    }

    private var revenueChart: some View {
        let data = chartData
        return VStack(alignment: .leading, spacing: 12) {
            Text("\(period.rawValue) Revenue")
                .font(.headline)

            Chart(data, id: \.label) { item in
                BarMark(
                    x: .value("Period", item.label),
                    y: .value("Revenue", item.revenue)
                )
                .foregroundStyle(.blue.gradient)
                .cornerRadius(4)
            }
            .frame(height: 200)
            .padding(16)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.06), lineWidth: 1))
        }
    }

    private var expenseBreakdown: some View {
        let categories = AnalyticsService.expenseByCategory(from: filteredExpenseRecords)
        return VStack(alignment: .leading, spacing: 12) {
            Text("Expense Categories")
                .font(.headline)

            if categories.isEmpty {
                Text("No expenses in this period")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(categories, id: \.category) { item in
                    HStack {
                        Text(item.category)
                        Spacer()
                        Text(CurrencyFormatter.format(item.amount))
                            .fontWeight(.medium)
                    }
                    .font(.subheadline)
                }
                .padding(16)
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.06), lineWidth: 1))
            }
        }
    }

    private var profitAnalysis: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Profit Analysis")
                .font(.headline)

            let netProfit = filteredGrossProfit - filteredExpenses - filteredPurchases
            VStack(alignment: .leading, spacing: 8) {
                analysisRow("Revenue", filteredRevenue)
                analysisRow("Cost of Goods", filteredRevenue - filteredGrossProfit)
                analysisRow("Gross Profit", filteredGrossProfit, positive: true)
                Divider()
                analysisRow("Operating Expenses", filteredExpenses)
                analysisRow("Purchase Costs", filteredPurchases)
                Divider()
                analysisRow("Net Profit", netProfit, bold: true, positive: netProfit >= 0)
            }
            .padding(16)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.06), lineWidth: 1))
        }
    }

    private func analysisRow(_ label: String, _ value: Double, bold: Bool = false, positive: Bool? = nil) -> some View {
        HStack {
            Text(label)
                .fontWeight(bold ? .bold : .regular)
            Spacer()
            Text(CurrencyFormatter.format(value))
                .fontWeight(bold ? .bold : .medium)
                .foregroundStyle(positive == true ? .green : (positive == false ? .red : .primary))
        }
        .font(.subheadline)
    }

    // MARK: - Period filtering

    private var filteredSales: [SaleRecord] {
        sales.filter { isInPeriod($0.date) }
    }

    private var filteredExpenseRecords: [ExpenseRecord] {
        expenses.filter { isInPeriod($0.date) }
    }

    private var filteredPurchaseRecords: [PurchaseRecord] {
        purchases.filter { isInPeriod($0.date) }
    }

    private var filteredRevenue: Double {
        filteredSales.reduce(0) { $0 + $1.revenue }
    }

    private var filteredGrossProfit: Double {
        filteredSales.reduce(0) { $0 + $1.grossProfit }
    }

    private var filteredExpenses: Double {
        filteredExpenseRecords.reduce(0) { $0 + $1.amount }
    }

    private var filteredPurchases: Double {
        filteredPurchaseRecords.reduce(0) { $0 + $1.totalCost }
    }

    private func isInPeriod(_ date: Date) -> Bool {
        let calendar = Calendar.current
        let now = Date()
        switch period {
        case .daily:
            return calendar.isDate(date, inSameDayAs: now)
        case .weekly:
            guard let weekAgo = calendar.date(byAdding: .day, value: -7, to: now) else { return false }
            return date >= weekAgo
        case .monthly:
            return date >= DateHelpers.startOfMonth()
        case .annual:
            guard let yearStart = calendar.date(from: calendar.dateComponents([.year], from: now)) else { return false }
            return date >= yearStart
        }
    }

    private struct ChartItem {
        let label: String
        let revenue: Double
    }

    private var chartData: [ChartItem] {
        let calendar = Calendar.current
        switch period {
        case .daily:
            return (0..<7).reversed().compactMap { offset -> ChartItem? in
                guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
                let next = calendar.date(byAdding: .day, value: 1, to: day) ?? day
                let rev = sales.filter { $0.date >= day && $0.date < next }.reduce(0) { $0 + $1.revenue }
                let formatter = DateFormatter()
                formatter.dateFormat = "EEE"
                return ChartItem(label: formatter.string(from: day), revenue: rev)
            }
        case .weekly:
            return (0..<8).reversed().compactMap { offset -> ChartItem? in
                guard let weekEnd = calendar.date(byAdding: .weekOfYear, value: -offset, to: Date()),
                      let weekStart = calendar.date(byAdding: .day, value: -7, to: weekEnd) else { return nil }
                let rev = sales.filter { $0.date >= weekStart && $0.date < weekEnd }.reduce(0) { $0 + $1.revenue }
                return ChartItem(label: "W\(8 - offset)", revenue: rev)
            }
        case .monthly:
            return AnalyticsService.monthlyTrend(from: sales, months: 6).map {
                ChartItem(label: $0.month, revenue: $0.revenue)
            }
        case .annual:
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy"
            let years = Set(sales.map { formatter.string(from: $0.date) }).sorted()
            return years.map { year in
                let rev = sales.filter { formatter.string(from: $0.date) == year }.reduce(0) { $0 + $1.revenue }
                return ChartItem(label: year, revenue: rev)
            }
        }
    }
}
