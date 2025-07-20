import Fluent

struct CreateNotifyTaskChannelInstancePivot: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema("notify_task_channel_instance_pivot")
            .id()
            .field("notify_task_id", .uuid, .required, .references("notify_tasks", "id", onDelete: .cascade))
            .field("channel_instance_id", .uuid, .required, .references("channel_instances", "id", onDelete: .cascade))
            .field("created_at", .datetime)
            .unique(on: "notify_task_id", "channel_instance_id")
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema("notify_task_channel_instance_pivot").delete()
    }
} 