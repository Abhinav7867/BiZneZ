import Foundation
import SwiftData

@Model
final class Product {
    var id: UUID
    var name: String
    var currentStock: Double
    var minimumStock: Double
    var unitCost: Double
    var sellingPrice: Double

    init(
        name: String,
        currentStock: Double = 0,
        minimumStock: Double = 10,
        unitCost: Double = 0,
        sellingPrice: Double = 0
    ) {
        self.id = UUID()
        self.name = name
        self.currentStock = currentStock
        self.minimumStock = minimumStock
        self.unitCost = unitCost
        self.sellingPrice = sellingPrice
    }

    var isLowStock: Bool { currentStock <= minimumStock }
    var margin: Double {
        guard sellingPrice > 0 else { return 0 }
        return ((sellingPrice - unitCost) / sellingPrice) * 100
    }
}
