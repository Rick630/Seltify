import Fluent
import Foundation

final class NotifyTaskChannelInstancePivot: Model, @unchecked Sendable {
    static let schema = "notify_task_channel_instance_pivot"
    
    @ID(key: .id)
    var id: UUID?
    
    @Parent(key: "notify_task_id")
    var task: NotifyTaskModel
    
    @Parent(key: "channel_instance_id")
    var channelInstance: ChannelInstanceModel
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    init() {}
    
    init(id: UUID? = nil, task: NotifyTaskModel, channelInstance: ChannelInstanceModel) throws {
        self.id = id
        self.$task.id = try task.requireID()
        self.$channelInstance.id = try channelInstance.requireID()
    }
} 