import Fluent
import Vapor

struct ChannelInstanceController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let channelInstances = routes.grouped("api", "channel-instances")
            .grouped(ApiAuthMiddleware())
        
        // CRUD 路由
        channelInstances.get(use: index)           // 获取所有实例
        channelInstances.post(use: create)         // 创建实例
        channelInstances.get(":id", use: show)     // 获取单个实例
        channelInstances.put(":id", use: update)   // 更新实例
        channelInstances.delete(":id", use: delete) // 删除实例
        
        // 特殊路由
        channelInstances.get("type", ":type", use: findByType) // 根据类型查询
        channelInstances.get("all", use: getAll) // 获取所有渠道实例（不分页）
        channelInstances.get("stats", use: getStats) // 获取统计信息
    }
    
    // 分页响应结构
    struct PaginatedResponse<T: Content>: Content {
        let items: [T]
        let total: Int
        let page: Int
        let pageSize: Int
        let totalPages: Int
    }
    
    // 获取所有渠道实例（分页）
    func index(req: Request) async throws -> PaginatedResponse<ChannelInstanceModel> {
        do {
            // 获取查询参数
            let page = req.query[Int.self, at: "page"] ?? 1
            let pageSize = req.query[Int.self, at: "pageSize"] ?? 10
            let keyword = req.query[String.self, at: "keyword"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard page > 0 else {
                throw ChannelInstanceError.invalidPage
            }
            guard pageSize > 0 && pageSize <= 100 else {
                throw ChannelInstanceError.invalidPageSize
            }
            
            var query = ChannelInstanceModel.query(on: req.db)
            if let kw = keyword, !kw.isEmpty {
                query = query.filter(\.$name ~~ kw)
            }
            
            let total = try await query.count()
            let offset = (page - 1) * pageSize
            let instances = try await query
                .sort(\.$createdAt, .descending)
                .range(offset..<(offset + pageSize))
                .all()
            let totalPages = (total + pageSize - 1) / pageSize
            
            return PaginatedResponse(
                items: instances,
                total: total,
                page: page,
                pageSize: pageSize,
                totalPages: totalPages
            )
        } catch {
            req.logger.error("获取渠道实例失败: \(error)")
            throw error
        }
    }
    
    // 创建渠道实例
    func create(req: Request) async throws -> ChannelInstanceModel {
        struct CreateRequest: Content {
            let name: String
            let channelType: Int
            let configString: String
        }
        
        let request = try req.content.decode(CreateRequest.self)
        
        // 验证名称
        guard !request.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ChannelInstanceError.emptyName
        }
        
        // 验证渠道类型
        guard Channel(rawValue: request.channelType) != nil else {
            throw ChannelInstanceError.invalidChannelType
        }
        
        // 验证配置格式
        guard let _ = try? JSONSerialization.jsonObject(with: Data(request.configString.utf8)) else {
            throw ChannelInstanceError.invalidConfigFormat
        }
        
        // 检查是否已存在相同配置
        if try await ChannelInstanceModel.query(on: req.db)
            .filter(\.$channelType == request.channelType)
            .filter(\.$configString == request.configString)
            .first() != nil {
            throw ChannelInstanceError.duplicateConfig
        }
        
        let instance = ChannelInstanceModel(
            name: request.name,
            channelType: request.channelType,
            configString: request.configString
        )
        
        try await instance.save(on: req.db)
        return instance
    }
    
    // 获取单个渠道实例
    func show(req: Request) async throws -> ChannelInstanceModel {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw ChannelInstanceError.invalidId
        }
        
        guard let instance = try await ChannelInstanceModel.find(id, on: req.db) else {
            throw ChannelInstanceError.notFound
        }
        
        return instance
    }
    
    // 更新渠道实例
    func update(req: Request) async throws -> ChannelInstanceModel {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw ChannelInstanceError.invalidId
        }
        
        guard let instance = try await ChannelInstanceModel.find(id, on: req.db) else {
            throw ChannelInstanceError.notFound
        }
        
        struct UpdateRequest: Content {
            let name: String?
            let channelType: Int?
            let configString: String?
        }
        
        let request = try req.content.decode(UpdateRequest.self)
        
        // 更新字段
        if let name = request.name {
            guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ChannelInstanceError.emptyName
            }
            instance.name = name
        }
        
        if let channelType = request.channelType {
            guard Channel(rawValue: channelType) != nil else {
                throw ChannelInstanceError.invalidChannelType
            }
            instance.channelType = channelType
        }
        
        if let configString = request.configString {
            guard let _ = try? JSONSerialization.jsonObject(with: Data(configString.utf8)) else {
                throw ChannelInstanceError.invalidConfigFormat
            }
            instance.configString = configString
        }
        
        try await instance.save(on: req.db)
        return instance
    }
    
    // 删除渠道实例
    func delete(req: Request) async throws -> HTTPStatus {
        guard let id = req.parameters.get("id", as: UUID.self) else {
            throw ChannelInstanceError.invalidId
        }
        
        guard let instance = try await ChannelInstanceModel.find(id, on: req.db) else {
            throw ChannelInstanceError.notFound
        }
        
        try await instance.delete(on: req.db)
        return .noContent
    }
    
    // 根据类型查询渠道实例
    func findByType(req: Request) async throws -> [ChannelInstanceModel] {
        guard let typeString = req.parameters.get("type"),
              let type = Int(typeString) else {
            throw ChannelInstanceError.invalidChannelType
        }
        
        return try await ChannelInstanceModel.query(on: req.db)
            .filter(\.$channelType == type)
            .all()
    }
    
    // 获取所有渠道实例（不分页）
    func getAll(req: Request) async throws -> [ChannelInstanceModel] {
        return try await ChannelInstanceModel.query(on: req.db)
            .sort(\.$createdAt, .descending)
            .all()
    }
    
    // 获取渠道实例统计信息
    func getStats(req: Request) async throws -> ChannelInstanceStats {
        let total = try await ChannelInstanceModel.query(on: req.db).count()
        
        // 按类型统计
        let wecomCount = try await ChannelInstanceModel.query(on: req.db)
            .filter(\.$channelType == 1)
            .count()
        
        return ChannelInstanceStats(
            total: total,
            byType: [
                "wecom": wecomCount,
                "other": total - wecomCount
            ]
        )
    }
}

// 统计响应结构
struct ChannelInstanceStats: Content {
    let total: Int
    let byType: [String: Int]
}

// 错误类型
enum ChannelInstanceError: Error, LocalizedError {
    case invalidId
    case notFound
    case invalidChannelType
    case invalidConfigFormat
    case duplicateConfig
    case emptyName
    case invalidPage
    case invalidPageSize
    
    var errorDescription: String? {
        switch self {
        case .invalidId:
            return "无效的ID格式"
        case .notFound:
            return "渠道实例不存在"
        case .invalidChannelType:
            return "无效的渠道类型"
        case .invalidConfigFormat:
            return "配置格式无效，必须是有效的JSON"
        case .duplicateConfig:
            return "相同类型的配置已存在"
        case .emptyName:
            return "渠道名称不能为空"
        case .invalidPage:
            return "无效的页码"
        case .invalidPageSize:
            return "无效的页面大小"
        }
    }
} 