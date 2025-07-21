import NIOSSL
import Fluent
import FluentSQLiteDriver
import Leaf
import Vapor
import Foundation

// configures your application
public func configure(_ app: Application) async throws {
    // 注册 Session 中间件
    app.middleware.use(app.sessions.middleware)

    // uncomment to serve files from /Public folder
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    app.databases.use(DatabaseConfigurationFactory.sqlite(.file("database/db.sqlite")), as: .sqlite)

    registerMigrations(app)
    // 自动运行迁移
    try await app.autoMigrate()
    try await performInitialize(app)
    
    app.views.use(.leaf)

    // register routes
    try routes(app)
}

func registerMigrations(_ app: Application) {
    // 注册迁移
    app.migrations.add(CreateChannelInstance())
    app.migrations.add(CreateNotifyTask())
    app.migrations.add(CreateNotifyTaskChannelInstancePivot())
    app.migrations.add(CreateAdminUser())
}

func performInitialize(_ app: Application) async throws {
    try await initAdmin(app)
}

func initAdmin(_ app: Application) async throws {
    // 初始化管理员账号（如不存在）
    let adminCount = try await AdminUser.query(on: app.db).count()
    if adminCount == 0 {
        let chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        let password = String((0..<32).map { _ in chars.randomElement()! })
        let passwordHash = try app.password.hash(password)
        let admin = AdminUser(username: "admin", passwordHash: passwordHash)
        try await admin.save(on: app.db)
        // 写入 password.txt
        let dbDir = app.directory.workingDirectory + "database/"
        try? FileManager.default.createDirectory(atPath: dbDir, withIntermediateDirectories: true)
        let pwPath = dbDir + "password.txt"
        try password.write(toFile: pwPath, atomically: true, encoding: .utf8)
        app.logger.notice("已初始化管理员账号：admin，初始密码已写入 database/password.txt")
    }

}
