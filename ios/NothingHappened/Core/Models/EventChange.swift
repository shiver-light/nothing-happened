import Foundation

struct EventChange: Identifiable, Codable, Equatable {
    var id = UUID()
    var timestamp = Date()
    var content: String?
    var createdAt = Date()
}
