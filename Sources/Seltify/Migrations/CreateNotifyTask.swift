import Fluent

struct CreateNotifyTask: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("notify_tasks")
            .id()
            .field("name", .string, .required)
            .field("description", .string, .required)
            .field("secret", .string, .required)
            .field("is_active", .bool, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .unique(on: "secret")
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("notify_tasks").delete()
    }
} 