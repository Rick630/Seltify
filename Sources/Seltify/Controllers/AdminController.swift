import Fluent
import Vapor
import Leaf

struct AdminController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        // 为所有admin路由添加认证中间件
        let admin = routes.grouped("admin")
            .grouped(AdminAuthMiddleware())
        
        // 管理后台页面路由
        admin.get(use: dashboard)           // 仪表板
        admin.get("channels", use: channels) // 渠道管理
        admin.get("tasks", use: tasks)      // 任务管理
        admin.get("account", use: account)  // 账号管理
    }
    
    // 仪表板页面
    func dashboard(req: Request) async throws -> View {
        return try await req.view.render("admin/index", [
            "currentPage": "dashboard"
        ])
    }
    
    // 渠道管理页面
    func channels(req: Request) async throws -> View {
        return try await req.view.render("admin/channels", [
            "currentPage": "channels"
        ])
    }
    
    // 任务管理页面
    func tasks(req: Request) async throws -> View {
        return try await req.view.render("admin/tasks", [
            "currentPage": "tasks"
        ])
    }

    // 账号管理页面
    func account(req: Request) async throws -> View {
        return try await req.view.render("admin/account", [
            "currentPage": "account"
        ])
    }
} 
