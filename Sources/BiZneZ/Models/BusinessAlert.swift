import Foundation
import SwiftData

enum AlertSeverity: String, Codable {
    case info, warning, critical
}

@Model
final class BusinessAlert {
    var id: UUID
    var title: String
    var message: String
    var severityRaw: String
    var createdAt: Date
    var isRead: Bool

    init(title: String, message: String, severity: AlertSeverity) {
        self.id = UUID()
        self.title = title
        self.message = message
        self.severityRaw = severity.rawValue
        self.createdAt = Date()
        self.isRead = false
    }

    var severity: AlertSeverity {
        AlertSeverity(rawValue: severityRaw) ?? .info
    }
}
