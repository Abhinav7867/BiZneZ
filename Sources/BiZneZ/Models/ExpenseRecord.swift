import Foundation
import SwiftData

@Model
final class ExpenseRecord {
    var id: UUID
    var date: Date
    var category: String
    var descriptionText: String
    var amount: Double

    init(
        date: Date = Date(),
        category: String,
        descriptionText: String = "",
        amount: Double
    ) {
        self.id = UUID()
        self.date = date
        self.category = category
        self.descriptionText = descriptionText
        self.amount = amount
    }
}
