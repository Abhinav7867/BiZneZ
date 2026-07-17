import Foundation
import SwiftData

enum SampleDataLoader {
    static func loadIfEmpty(context: ModelContext) {
        let salesDescriptor = FetchDescriptor<SaleRecord>()
        let count = (try? context.fetchCount(salesDescriptor)) ?? 0
        guard count == 0 else { return }

        if let salesURL = Bundle.module.url(forResource: "sales", withExtension: "csv", subdirectory: "Resources") {
            loadSales(from: salesURL, context: context)
        }
        if let purchasesURL = Bundle.module.url(forResource: "purchases", withExtension: "csv", subdirectory: "Resources") {
            loadPurchases(from: purchasesURL, context: context)
        }
        if let expensesURL = Bundle.module.url(forResource: "expenses", withExtension: "csv", subdirectory: "Resources") {
            loadExpenses(from: expensesURL, context: context)
        }
        if let inventoryURL = Bundle.module.url(forResource: "inventory", withExtension: "csv", subdirectory: "Resources") {
            loadInventory(from: inventoryURL, context: context)
        }

        try? context.save()
        refreshAlerts(context: context)
    }

    static func loadSales(from url: URL, context: ModelContext) {
        guard let sales = try? CSVImporter.importSales(from: url) else { return }
        sales.forEach { context.insert($0) }
        syncCustomers(from: sales, context: context)
    }

    static func loadPurchases(from url: URL, context: ModelContext) {
        guard let purchases = try? CSVImporter.importPurchases(from: url) else { return }
        purchases.forEach { context.insert($0) }
    }

    static func loadExpenses(from url: URL, context: ModelContext) {
        guard let expenses = try? CSVImporter.importExpenses(from: url) else { return }
        expenses.forEach { context.insert($0) }
    }

    static func loadInventory(from url: URL, context: ModelContext) {
        guard let products = try? CSVImporter.importInventory(from: url) else { return }
        products.forEach { context.insert($0) }
    }

    static func syncCustomers(from sales: [SaleRecord], context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<Customer>())) ?? []
        let existingNames = Set(existing.map { $0.name.lowercased() })
        let grouped = Dictionary(grouping: sales, by: { $0.customerName })

        for (name, records) in grouped {
            guard !existingNames.contains(name.lowercased()) else { continue }
            let city = records.first?.city ?? ""
            context.insert(Customer(name: name, city: city))
        }
    }

    static func refreshAlerts(context: ModelContext) {
        let sales = (try? context.fetch(FetchDescriptor<SaleRecord>())) ?? []
        let products = (try? context.fetch(FetchDescriptor<Product>())) ?? []
        let alerts = InsightsEngine.generateAlerts(sales: sales, products: products)

        let existing = (try? context.fetch(FetchDescriptor<BusinessAlert>())) ?? []
        existing.forEach { context.delete($0) }

        for alert in alerts {
            context.insert(BusinessAlert(title: alert.title, message: alert.message, severity: alert.severity))
        }
        try? context.save()
    }
}
