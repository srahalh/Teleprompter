import Foundation

struct Script: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var content: String
    var createdAt: Date
    var updatedAt: Date

    init(id: UUID = UUID(), name: String = "Sin título", content: String = "", createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.content = content
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
