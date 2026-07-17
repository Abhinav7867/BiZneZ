import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @Query private var sales: [SaleRecord]
    @Query private var expenses: [ExpenseRecord]
    @Query private var purchases: [PurchaseRecord]
    @Query private var products: [Product]
    @Query(sort: \BusinessAlert.createdAt, order: .reverse) private var alerts: [BusinessAlert]

    private var metrics: BusinessMetrics {
        AnalyticsService.computeMetrics(
            sales: sales, expenses: expenses, purchases: purchases, products: products
        )
    }

    private var insights: [BusinessInsight] {
        InsightsEngine.generateInsights(
            sales: sales, expenses: expenses, purchases: purchases, products: products
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                SectionHeader("Dashboard", subtitle: "Your business at a glance")

                if sales.isEmpty {
                    EmptyStateView(
                        icon: "chart.bar.doc.horizontal",
                        title: "No Data Yet",
                        message: "Import your sales Excel or CSV file to see your business dashboard.",
                        actionTitle: nil,
                        action: nil
                    )
                    .frame(height: 300)
                } else {
                    metricsGrid
                    secondaryMetrics
                    chartsSection
                    insightsSection
                    alertsSection
                    rankingsSection
                }
            }
            .padding(24)
        }
    }

    private var metricsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            MetricCard(
                title: "Revenue",
                value: CurrencyFormatter.formatCompact(metrics.revenue),
                icon: "indianrupeesign.circle.fill",
                trend: metrics.revenueGrowthPercent
            )
            MetricCard(
                title: "Expenses",
                value: CurrencyFormatter.formatCompact(metrics.expenses + metrics.purchaseCosts),
                icon: "arrow.down.circle.fill"
            )
            MetricCard(
                title: "Net Profit",
                value: CurrencyFormatter.formatCompact(metrics.netProfit),
                subtitle: "Gross: \(CurrencyFormatter.formatCompact(metrics.grossProfit))",
                icon: "chart.line.uptrend.xyaxis"
            )
        }
    }

    private var secondaryMetrics: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
            miniMetric(icon: "📈", label: "Revenue Growth", value: CurrencyFormatter.formatPercent(metrics.revenueGrowthPercent))
            miniMetric(icon: "💰", label: "Receivables", value: CurrencyFormatter.formatCompact(metrics.receivables))
            miniMetric(icon: "⚠️", label: "Overdue", value: CurrencyFormatter.formatCompact(metrics.overdueAmount))
            miniMetric(icon: "📦", label: "Low Stock", value: "\(metrics.lowStockCount) Products")
        }
    }

    private func miniMetric(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 10) {
            Text(icon)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline.weight(.semibold))
            }
            Spacer()
        }
        .padding(12)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.06), lineWidth: 1))
    }

    private var chartsSection: some View {
        let trend = AnalyticsService.monthlyTrend(from: sales)
        return Group {
            if !trend.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Revenue Trend")
                        .font(.headline)

                    Chart(trend) { item in
                        BarMark(
                            x: .value("Month", item.month),
                            y: .value("Revenue", item.revenue)
                        )
                        .foregroundStyle(.blue.gradient)
                        .cornerRadius(4)

                        LineMark(
                            x: .value("Month", item.month),
                            y: .value("Profit", item.profit)
                        )
                        .foregroundStyle(.green)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    .chartYAxis {
                        AxisMarks { value in
                            AxisGridLine()
                            AxisValueLabel {
                                if let v = value.as(Double.self) {
                                    Text(CurrencyFormatter.formatCompact(v))
                                        .font(.caption2)
                                }
                            }
                        }
                    }
                    .frame(height: 220)
                    .padding(16)
                    .background(.background)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.06), lineWidth: 1))
                }
            }
        }
    }

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Business Insights")
                .font(.headline)

            if insights.isEmpty {
                Text("Import more data to generate insights.")
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(insights) { insight in
                        InsightCard(insight: insight)
                    }
                }
            }
        }
    }

    private var alertsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Business Alerts")
                .font(.headline)

            VStack(spacing: 0) {
                if alerts.isEmpty {
                    Text("No active alerts")
                        .foregroundStyle(.secondary)
                        .padding()
                } else {
                    ForEach(alerts.prefix(6)) { alert in
                        AlertRow(alert: alert)
                        if alert.id != alerts.prefix(6).last?.id {
                            Divider()
                        }
                    }
                }
            }
            .padding(16)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.06), lineWidth: 1))
        }
    }

    private var rankingsSection: some View {
        HStack(alignment: .top, spacing: 16) {
            rankingCard(
                title: "Top Customers",
                items: AnalyticsService.topCustomers(from: sales, limit: 5).map {
                    ($0.name, CurrencyFormatter.formatCompact($0.totalPurchases))
                }
            )
            rankingCard(
                title: "Top Products",
                items: AnalyticsService.topProducts(from: sales, limit: 5).map {
                    ($0.name, CurrencyFormatter.formatCompact($0.revenue))
                }
            )
        }
    }

    private func rankingCard(title: String, items: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack {
                    Text("\(index + 1).")
                        .foregroundStyle(.secondary)
                        .frame(width: 20, alignment: .leading)
                    Text(item.0)
                        .lineLimit(1)
                    Spacer()
                    Text(item.1)
                        .font(.subheadline.weight(.medium))
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.06), lineWidth: 1))
    }
}
