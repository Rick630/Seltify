import Fluent
import Vapor

// 分页响应结构
struct PaginatedResponse<T: Content>: Content {
    let items: [T]
    let page: Int
    let pageSize: Int
    let total: Int
    let totalPages: Int
}

struct NotifyTaskController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let notifyTasks = routes.grouped("api", "notify-tasks")
        
        // CRUD 路由
        notifyTasks.get(use: index)           // 获取所有任务
        notifyTasks.post(use: create)         // 创建任务
        notifyTasks.get(":id", use: show)     // 获取单个任务
        notifyTasks.put(":id", use: update)   // 更新任务
        notifyTasks.delete(":id", use: delete) // 删除任务
        
        // 特殊路由
        notifyTasks.get(":id", "channel-instances", use: getChannelInstances) // 获取任务的渠道实例
        notifyTasks.post(":id", "channel-instances", ":instanceId", use: attachChannelInstance) // 关联渠道实例
        notifyTasks.delete(":id", "channel-instances", ":instanceId", use: detachChannelInstance) // 解除关联
        notifyTasks.post(":id", "notify", use: sendNotification) // 发送通知
        notifyTasks.post(":id", "regenerate-secret", use: regenerateSecret) // 重新生成 secret
        notifyTasks.get("stats", use: getStats) // 获取统计信息
    }
    
    // 获取所有通知任务（支持分页）
    func index(req: Request) async throws -> PaginatedResponse<NotifyTaskModel> {
        let page = req.query[Int.self, at: "page"] ?? 1
        let pageSize = req.query[Int.self, at: "pageSize"] ?? 10
        
        // 验证分页参数
        guard page > 0 && pageSize > 0 && pageSize <= 100 else {
            throw NotifyTaskControllerError.invalidPagination
        }
        
        let total = try await NotifyTaskModel.query(on: req.db).count()
        let totalPages = (total + pageSize - 1) / pageSize
        
        let items = try await NotifyTaskModel.query(on: req.db)
            .with(\.$channelInstances)
            .range((page - 1) * pageSize..<page * pageSize)
            .all()
        
        return PaginatedResponse(
            items: items,
            page: page,
            pageSize: pageSize,
            total: total,
            totalPages: totalPages
        )
    }
    
    // 创建通知任务
    func create(req: Request) async throws -> NotifyTaskModel {
        struct CreateRequest: Content {
            let name: String
            let description: String
            let isActive: Bool?
            let channelInstanceIds: [UUID]?
        }
        
        let request = try req.content.decode(CreateRequest.self)
        
        // 验证名称不为空
        guard !request.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NotifyTaskControllerError.emptyName
        }
        
        // 使用唯一 secret 创建任务
        let task = try await NotifyTaskModel.createWithUniqueSecret(
            name: request.name,
            description: request.description,
            isActive: request.isActive ?? true,
            on: req.db
        )
        
        // 关联渠道实例
        if let ids = request.channelInstanceIds {
            let instances = try await ChannelInstanceModel.query(on: req.db).filter(\.$id ~~ ids).all()
            try await task.$channelInstances.attach(instances, on: req.db)
        }
        
        return task
    }
    
    // 获取单个通知任务
    func show(req: Request) async throws -> NotifyTaskModel {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let task = try await NotifyTaskModel.query(on: req.db)
            .with(\.$channelInstances)
            .filter(\.$id == id)
            .first()
        else {
            throw NotifyTaskControllerError.notFound
        }
        
        return task
    }
    
    // 更新通知任务
    func update(req: Request) async throws -> NotifyTaskModel {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let task = try await NotifyTaskModel.find(id, on: req.db) else {
            throw NotifyTaskControllerError.notFound
        }
        
        struct UpdateRequest: Content {
            let name: String?
            let description: String?
            let isActive: Bool?
            let channelInstanceIds: [UUID]?
        }
        
        let request = try req.content.decode(UpdateRequest.self)
        
        // 更新字段
        if let name = request.name {
            guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw NotifyTaskControllerError.emptyName
            }
            task.name = name
        }
        
        if let description = request.description {
            task.description = description
        }
        
        if let isActive = request.isActive {
            task.isActive = isActive
        }
        
        try await task.save(on: req.db)
        
        // 同步关联渠道实例
        if let ids = request.channelInstanceIds {
            let instances = try await ChannelInstanceModel.query(on: req.db).filter(\.$id ~~ ids).all()
            try await task.$channelInstances.detachAll(on: req.db)
            try await task.$channelInstances.attach(instances, on: req.db)
        }
        
        return task
    }
    
    // 删除通知任务
    func delete(req: Request) async throws -> HTTPStatus {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let task = try await NotifyTaskModel.find(id, on: req.db) else {
            throw NotifyTaskControllerError.notFound
        }
        
        try await task.delete(on: req.db)
        return .noContent
    }
    
    // 获取任务的渠道实例
    func getChannelInstances(req: Request) async throws -> [ChannelInstanceModel] {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let task = try await NotifyTaskModel.find(id, on: req.db) else {
            throw NotifyTaskControllerError.notFound
        }
        
        try await task.$channelInstances.load(on: req.db)
        return task.channelInstances
    }
    
    // 关联渠道实例
    func attachChannelInstance(req: Request) async throws -> HTTPStatus {
        guard let taskId = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let instanceId = req.parameters.get("instanceId", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidInstanceId
        }
        
        guard let task = try await NotifyTaskModel.find(taskId, on: req.db) else {
            throw NotifyTaskControllerError.notFound
        }
        
        guard let instance = try await ChannelInstanceModel.find(instanceId, on: req.db) else {
            throw NotifyTaskControllerError.instanceNotFound
        }
        
        try await task.$channelInstances.attach(instance, on: req.db)
        return .ok
    }
    
    // 解除渠道实例关联
    func detachChannelInstance(req: Request) async throws -> HTTPStatus {
        guard let taskId = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let instanceId = req.parameters.get("instanceId", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidInstanceId
        }
        
        guard let task = try await NotifyTaskModel.find(taskId, on: req.db) else {
            throw NotifyTaskControllerError.notFound
        }
        
        guard let instance = try await ChannelInstanceModel.find(instanceId, on: req.db) else {
            throw NotifyTaskControllerError.instanceNotFound
        }
        
        try await task.$channelInstances.detach(instance, on: req.db)
        return .noContent
    }
    
    // 发送通知
    func sendNotification(req: Request) async throws -> SendNotificationResponse {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let task = try await NotifyTaskModel.find(id, on: req.db) else {
            throw NotifyTaskControllerError.notFound
        }
        
        guard task.isActive else {
            throw NotifyTaskControllerError.taskInactive
        }
        
        struct SendRequest: Content {
            let message: String
            let title: String?
        }
        
        let request = try req.content.decode(SendRequest.self)
        
        // 加载关联的渠道实例
        try await task.$channelInstances.load(on: req.db)
        
        guard !task.channelInstances.isEmpty else {
            throw NotifyTaskControllerError.noChannelInstances
        }
        
        var results: [ChannelNotificationResult] = []
        
        // 向所有关联的渠道实例发送消息
        for instance in task.channelInstances {
            do {
                guard let channel = Channel(rawValue: instance.channelType) else {
                    throw NotifyTaskControllerError.invalidChannelType
                }
                let channelInstance = channel.instance(config: instance.configString)
                try await channelInstance.send(req: req, title: request.title ?? "通知", message: request.message)
                req.logger.info("任务内通知发送成功: \(instance.name)")
                results.append(ChannelNotificationResult(
                    channelInstanceId: instance.id,
                    channelType: instance.channelType,
                    success: true,
                    message: "消息已发送"
                ))
            } catch {
                req.logger.error("任务内通知发送失败: \(instance.name)，错误: \(error)")
                results.append(ChannelNotificationResult(
                    channelInstanceId: instance.id,
                    channelType: instance.channelType,
                    success: false,
                    message: "发送失败: \(error.localizedDescription)"
                ))
            }
        }
        
        return SendNotificationResponse(
            taskId: task.id,
            message: request.message,
            results: results
        )
    }
    
    // 重新生成 secret
    func regenerateSecret(req: Request) async throws -> NotifyTaskModel {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw NotifyTaskControllerError.invalidId
        }
        
        guard let task = try await NotifyTaskModel.find(id, on: req.db) else {
            throw NotifyTaskControllerError.notFound
        }
        
        // 生成新的唯一 secret
        let newSecret = try await NotifyTaskModel.generateUniqueSecret(on: req.db)
        task.secret = newSecret
        
        try await task.save(on: req.db)
        return task
    }
    
    // 获取通知任务统计信息
    func getStats(req: Request) async throws -> NotifyTaskStats {
        let total = try await NotifyTaskModel.query(on: req.db).count()
        let activeCount = try await NotifyTaskModel.query(on: req.db)
            .filter(\.$isActive == true)
            .count()
        let inactiveCount = total - activeCount
        
        return NotifyTaskStats(
            total: total,
            active: activeCount,
            inactive: inactiveCount
        )
    }
}

// 错误类型
enum NotifyTaskControllerError: Error, LocalizedError {
    case invalidId
    case notFound
    case emptyName
    case invalidInstanceId
    case instanceNotFound
    case taskInactive
    case noChannelInstances
    case invalidChannelType
    case invalidPagination
    
    var errorDescription: String? {
        switch self {
        case .invalidId:
            return "无效的任务ID格式"
        case .notFound:
            return "通知任务不存在"
        case .emptyName:
            return "任务名称不能为空"
        case .invalidInstanceId:
            return "无效的渠道实例ID格式"
        case .instanceNotFound:
            return "渠道实例不存在"
        case .taskInactive:
            return "任务已停用，无法发送通知"
        case .noChannelInstances:
            return "任务未关联任何渠道实例"
        case .invalidChannelType:
            return "无效的渠道类型"
        case .invalidPagination:
            return "无效的分页参数"
        }
    }
}

// 响应结构
struct SendNotificationResponse: Content {
    let taskId: UUID?
    let message: String
    let results: [ChannelNotificationResult]
}

struct ChannelNotificationResult: Content {
    let channelInstanceId: UUID?
    let channelType: Int
    let success: Bool
    let message: String
}

// 统计响应结构
struct NotifyTaskStats: Content {
    let total: Int
    let active: Int
    let inactive: Int
} 
