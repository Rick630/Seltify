import Fluent

struct CreateChannelInstance: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("channel_instances")
            .id()
            .field("name", .string, .required)
            .field("channel_type", .int, .required)
            .field("config_string", .string, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .unique(on: "channel_type", "config_string")
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("channel_instances").delete()
    }
} 