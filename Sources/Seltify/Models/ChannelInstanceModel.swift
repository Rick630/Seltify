import Fluent
import Vapor

final class ChannelInstanceModel: Model, Content, @unchecked Sendable {
    static let schema = "channel_instances"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "name")
    var name: String
    
    @Field(key: "channel_type")
    var channelType: Int
    
    @Field(key: "config_string")
    var configString: String
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?
    
    // 反向多对多关系
    @Siblings(through: NotifyTaskChannelInstancePivot.self, from: \.$channelInstance, to: \.$task)
    var notifyTasks: [NotifyTaskModel]
    
    init() {}
    
    init(id: UUID? = nil, name: String, channelType: Int, configString: String) {
        self.id = id
        self.name = name
        self.channelType = channelType
        self.configString = configString
    }
} 
 