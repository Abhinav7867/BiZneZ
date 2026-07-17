import SwiftUI
import SwiftData

struct CustomersView: View {
    @Query(sort: \SaleRecord.date, order: .reverse) private var sales: [SaleRecord]
    @Query(sort: \Customer.name) private var customers: [Customer]
    @State private var searchText = ""

    private var summaries: [CustomerSummary] {
        AnalyticsService.topCustomers(from: sales, limit: Int.max)
    }

    private var filtered: [CustomerSummary] {
        if searchText.isEmpty { return summaries }
        return summaries.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeader("Customers", subtitle: "Customer database and payment tracking")
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search customers...", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(10)
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.08), lineWidth: 1))
            }
            .padding(24)

            if filtered.isEmpty {
                EmptyStateView(
                    icon: "person.2",
                    title: "No Customers",
                    message: "Import sales or customer data to build your customer database.",
                    actionTitle: nil,
                    action: nil
                )
            } else {
                Table(filtered) {
                    TableColumn("Customer") { customer in
                        VStack(alignment: .leading) {
                            Text(customer.name).fontWeight(.medium)
                            if let info = customers.first(where: { $0.name == customer.name }), !info.city.isEmpty {
                                Text(info.city).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    TableColumn("Total Purchases") { customer in
                        Text(CurrencyFormatter.format(customer.totalPurchases))
                    }
                    TableColumn("Outstanding") { customer in
                        Text(CurrencyFormatter.format(customer.outstanding))
                            .foregroundStyle(customer.outstanding > 0 ? .orange : .primary)
                    }
                    TableColumn("Orders") { customer in
                        Text("\(customer.transactionCount)")
                    }
                    TableColumn("Status") { customer in
                        if customer.outstanding > 0 {
                            let overdue = sales.filter { $0.customerName == customer.name && $0.isOverdue }
                            if !overdue.isEmpty {
                                Label("Overdue", systemImage: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                    .font(.caption)
                            } else {
                                Label("Pending", systemImage: "clock.fill")
                                    .foregroundStyle(.orange)
                                    .font(.caption)
                            }
                        } else {
                            Label("Clear", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                                .font(.caption)
                        }
                    }
                }
            }
        }
    }
}
