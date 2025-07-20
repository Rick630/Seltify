import Fluent
import Vapor

func routes(_ app: Application) throws {
    // 根路径重定向到admin
    app.get { req async throws -> Response in
        return req.redirect(to: "/admin/")
    }
    
    // 注册控制器
    try app.register(collection: ChannelInstanceController())
    try app.register(collection: NotifyTaskController())
    try app.register(collection: NotifyController())
    try app.register(collection: AdminController())
    try app.register(collection: AuthController())
}
