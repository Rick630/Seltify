import NIOSSL
import Fluent
import FluentSQLiteDriver
import Leaf
import Vapor

// configures your application
public func configure(_ app: Application) async throws {
    // 注册 Session 中间件
    app.middleware.use(app.sessions.middleware)

    // uncomment to serve files from /Public folder
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    app.databases.use(DatabaseConfigurationFactory.sqlite(.file("database/db.sqlite")), as: .sqlite)

    // 注册迁移
    app.migrations.add(CreateChannelInstance())
    app.migrations.add(CreateNotifyTask())
    app.migrations.add(CreateNotifyTaskChannelInstancePivot())

    // 自动运行迁移
    try await app.autoMigrate()

    app.views.use(.leaf)

    // register routes
    try routes(app)
}
