import SwiftUI
import SwiftData

struct InventoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Product.name) private var products: [Product]
    @Query(sort: \PurchaseRecord.date, order: .reverse) private var purchases: [PurchaseRecord]
    @State private var showAddSheet = false

    private var lowStockCount: Int {
        products.filter(\.isLowStock).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    SectionHeader("Inventory", subtitle: "Stock levels and purchase history")
                    Spacer()
                    Button {
                        showAddSheet = true
                    } label: {
                        Label("Add Product", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }

                HStack(spacing: 16) {
                    MetricCard(title: "Total Products", value: "\(products.count)", icon: "shippingbox.fill")
                    MetricCard(
                        title: "Low Stock Alerts",
                        value: "\(lowStockCount)",
                        icon: "exclamationmark.triangle.fill"
                    )
                }
            }
            .padding(24)

            if products.isEmpty {
                EmptyStateView(
                    icon: "shippingbox",
                    title: "No Inventory",
                    message: "Import an inventory file or add products manually.",
                    actionTitle: "Add Product",
                    action: { showAddSheet = true }
                )
            } else {
                Table(products) {
                    TableColumn("Product") { product in
                        HStack {
                            Text(product.name)
                            if product.isLowStock {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                    .font(.caption)
                            }
                        }
                    }
                    TableColumn("Stock") { product in
                        Text("\(Int(product.currentStock))")
                            .foregroundStyle(product.isLowStock ? .orange : .primary)
                    }
                    TableColumn("Min Stock") { product in
                        Text("\(Int(product.minimumStock))")
                    }
                    TableColumn("Unit Cost") { product in
                        Text(CurrencyFormatter.format(product.unitCost))
                    }
                    TableColumn("Selling Price") { product in
                        Text(CurrencyFormatter.format(product.sellingPrice))
                    }
                    TableColumn("Margin") { product in
                        Text(String(format: "%.0f%%", product.margin))
                    }
                }

                if !purchases.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent Purchases")
                            .font(.headline)
                            .padding(.horizontal, 24)
                            .padding(.top, 16)

                        Table(purchases.prefix(10).map { $0 }) {
                            TableColumn("Date") { purchase in
                                Text(DateHelpers.displayFormatter.string(from: purchase.date))
                            }
                            TableColumn("Supplier") { purchase in
                                Text(purchase.supplierName)
                            }
                            TableColumn("Product") { purchase in
                                Text(purchase.productName)
                            }
                            TableColumn("Qty") { purchase in
                                Text("\(Int(purchase.quantity))")
                            }
                            TableColumn("Cost") { purchase in
                                Text(CurrencyFormatter.format(purchase.totalCost))
                            }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddProductSheet()
        }
    }
}

struct AddProductSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var stock = ""
    @State private var minStock = "10"
    @State private var cost = ""
    @State private var price = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Add Product")
                .font(.title2.weight(.bold))

            Form {
                TextField("Product Name", text: $name)
                TextField("Current Stock", text: $stock)
                TextField("Minimum Stock", text: $minStock)
                TextField("Unit Cost (₹)", text: $cost)
                TextField("Selling Price (₹)", text: $price)
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Save") { save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(name.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func save() {
        modelContext.insert(Product(
            name: name,
            currentStock: Double(stock) ?? 0,
            minimumStock: Double(minStock) ?? 10,
            unitCost: Double(cost) ?? 0,
            sellingPrice: Double(price) ?? 0
        ))
        try? modelContext.save()
        SampleDataLoader.refreshAlerts(context: modelContext)
        dismiss()
    }
}
