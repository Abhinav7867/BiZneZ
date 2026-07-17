import Foundation
import SwiftData

@Model
final class Customer {
    var id: UUID
    var name: String
    var city: String
    var phone: String
    var email: String
    var notes: String

    init(
        name: String,
        city: String = "",
        phone: String = "",
        email: String = "",
        notes: String = ""
    ) {
        self.id = UUID()
        self.name = name
        self.city = city
        self.phone = phone
        self.email = email
        self.notes = notes
    }
}
