import Foundation
import SwiftData

@Model
final class PurchaseRecord {
    var id: UUID
    var date: Date
    var supplierName: String
    var productName: String
    var quantity: Double
    var unitCost: Double

    init(
        date: Date = Date(),
        supplierName: String,
        productName: String,
        quantity: Double,
        unitCost: Double
    ) {
        self.id = UUID()
        self.date = date
        self.supplierName = supplierName
        self.productName = productName
        self.quantity = quantity
        self.unitCost = unitCost
    }

    var totalCost: Double { quantity * unitCost }
}
