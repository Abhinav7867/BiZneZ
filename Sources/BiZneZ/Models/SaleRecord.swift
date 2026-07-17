import Foundation
import SwiftData

@Model
final class SaleRecord {
    var id: UUID
    var date: Date
    var customerName: String
    var productName: String
    var quantity: Double
    var unitPrice: Double
    var costPrice: Double
    var amountPaid: Double
    var paymentDueDate: Date?
    var city: String
    var invoiceNumber: String

    init(
        date: Date = Date(),
        customerName: String,
        productName: String,
        quantity: Double,
        unitPrice: Double,
        costPrice: Double = 0,
        amountPaid: Double = 0,
        paymentDueDate: Date? = nil,
        city: String = "",
        invoiceNumber: String = ""
    ) {
        self.id = UUID()
        self.date = date
        self.customerName = customerName
        self.productName = productName
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.costPrice = costPrice
        self.amountPaid = amountPaid
        self.paymentDueDate = paymentDueDate
        self.city = city
        self.invoiceNumber = invoiceNumber
    }

    var revenue: Double { quantity * unitPrice }
    var cost: Double { quantity * costPrice }
    var grossProfit: Double { revenue - cost }
    var outstanding: Double { max(0, revenue - amountPaid) }
    var isOverdue: Bool {
        guard outstanding > 0, let due = paymentDueDate else { return false }
        return due < Date()
    }
    var daysOverdue: Int {
        guard isOverdue, let due = paymentDueDate else { return 0 }
        return Calendar.current.dateComponents([.day], from: due, to: Date()).day ?? 0
    }
}
