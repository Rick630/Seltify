import Fluent
import Vapor

struct AuthController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let auth = routes.grouped("auth")
        
        auth.get("login", use: loginPage)
        auth.post("login", use: login)
        auth.get("logout", use: logout)

        let adminApi = routes.grouped("api", "admin")
            .grouped(ApiAuthMiddleware())
        adminApi.post("change-username", use: changeUsername)
        adminApi.post("change-password", use: changePassword)
    }
    
    // 显示登录页面
    func loginPage(req: Request) async throws -> View {
        let loginError = req.session.data["loginError"]
        // 清除错误信息，避免重复显示
        req.session.data["loginError"] = nil
        
        var context: [String: String] = ["title": "管理员登录"]
        if let error = loginError {
            context["loginError"] = error
        }
        
        return try await req.view.render("admin/login", context)
    }
    
    // 处理登录
    func login(req: Request) async throws -> Response {
        struct LoginRequest: Content {
            let username: String
            let password: String
        }
        
        let loginData = try req.content.decode(LoginRequest.self)
        
        // 数据库校验用户名密码（明文，生产建议加密）
        if let admin = try await AdminUser.query(on: req.db).filter(\.$username == loginData.username).first(),
           try req.password.verify(loginData.password, created: admin.passwordHash) {
            // 设置会话
            req.session.data["isAuthenticated"] = "true"
            req.session.data["username"] = loginData.username
            return req.redirect(to: "/admin/")
        } else {
            // 登录失败，重定向回登录页
            req.session.data["loginError"] = "用户名或密码错误"
            return req.redirect(to: "/auth/login")
        }
    }
    
    // 处理登出
    func logout(req: Request) async throws -> Response {
        req.session.destroy()
        return req.redirect(to: "/auth/login")
    }

    // 修改管理员用户名
    func changeUsername(req: Request) async throws -> HTTPStatus {
        struct ChangeUsernameRequest: Content {
            let newUsername: String
        }
        let data = try req.content.decode(ChangeUsernameRequest.self)
        guard !data.newUsername.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Abort(.badRequest, reason: "新用户名不能为空")
        }
        guard let admin = try await AdminUser.query(on: req.db).first() else {
            throw Abort(.notFound, reason: "管理员不存在")
        }
        admin.username = data.newUsername
        try await admin.save(on: req.db)
        req.session.destroy() // 修改后销毁 session
        return .ok
    }

    // 修改管理员密码
    func changePassword(req: Request) async throws -> HTTPStatus {
        struct ChangePasswordRequest: Content {
            let oldPassword: String
            let newPassword: String
        }
        let data = try req.content.decode(ChangePasswordRequest.self)
        guard !data.newPassword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Abort(.badRequest, reason: "新密码不能为空")
        }
        guard let admin = try await AdminUser.query(on: req.db).first() else {
            throw Abort(.notFound, reason: "管理员不存在")
        }

        let verified = try req.password.verify(data.oldPassword, created: admin.passwordHash)
        if !verified {
            throw Abort(.unauthorized, reason: "原密码错误")
        }
        admin.passwordHash = try req.password.hash(data.newPassword)
        try await admin.save(on: req.db)
        req.session.destroy() // 修改后销毁 session
        return .ok
    }
}

// 中间件：检查用户是否已认证
struct AdminAuthMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        // 检查会话中是否有认证信息
        guard let isAuthenticated = request.session.data["isAuthenticated"],
              isAuthenticated == "true" else {
            // 未认证，重定向到登录页面
            return request.redirect(to: "/auth/login")
        }
        
        // 已认证，继续处理请求
        return try await next.respond(to: request)
    }
} 

// API 登录保护中间件
struct ApiAuthMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        guard let isAuthenticated = request.session.data["isAuthenticated"],
              isAuthenticated == "true" else {
            return Response(status: .unauthorized, body: .init(string: "未登录"))
        }
        return try await next.respond(to: request)
    }
} 
