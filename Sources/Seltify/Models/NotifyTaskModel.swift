import Fluent
import Vapor

final class NotifyTaskModel: Model, Content, @unchecked Sendable {
    static let schema = "notify_tasks"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "name")
    var name: String
    
    @Field(key: "description")
    var description: String
    
    @Field(key: "secret")
    var secret: String
    
    @Field(key: "is_active")
    var isActive: Bool
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?
    
    // 多对多关系
    @Siblings(through: NotifyTaskChannelInstancePivot.self, from: \.$task, to: \.$channelInstance)
    var channelInstances: [ChannelInstanceModel]
    
    init() {}
    
    init(id: UUID? = nil, name: String, description: String, secret: String? = nil, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.description = description
        self.secret = secret ?? Self.generateSecret()
        self.isActive = isActive
    }
    
    // 生成唯一的 secret
    private static func generateSecret() -> String {
        let characters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        let length = 32
        return String((0..<length).map { _ in characters.randomElement()! })
    }
    
    // 生成并确保唯一的 secret
    static func generateUniqueSecret(on database: any Database) async throws -> String {
        var attempts = 0
        let maxAttempts = 10
        
        while attempts < maxAttempts {
            let secret = generateSecret()
            
            // 检查数据库中是否已存在
            let existing = try await NotifyTaskModel.query(on: database)
                .filter(\.$secret == secret)
                .first()
            
            if existing == nil {
                return secret
            }
            
            attempts += 1
        }
        
        throw NotifyTaskError.secretGenerationFailed
    }
    
    // 使用唯一 secret 创建任务
    static func createWithUniqueSecret(name: String, description: String, isActive: Bool = true, on database: any Database) async throws -> NotifyTaskModel {
        let secret = try await generateUniqueSecret(on: database)
        let task = NotifyTaskModel(name: name, description: description, isActive: isActive)
        task.secret = secret
        try await task.save(on: database)
        return task
    }
}

// 错误类型
enum NotifyTaskError: Error {
    case secretGenerationFailed
} 