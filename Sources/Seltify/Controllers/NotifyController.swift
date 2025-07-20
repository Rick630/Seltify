import Vapor
import Fluent

struct NotifyController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let notify = routes.grouped("api", "notify")
        notify.post(use: sendNotify)
    }

    struct NotifyRequest: Content {
        let secret: String
        let title: String
        let content: String
    }

    struct NotifyResponse: Content {
        let success: Bool
        let message: String
    }

    func sendNotify(req: Request) async throws -> NotifyResponse {
        let notifyReq = try req.content.decode(NotifyRequest.self)
        // 查找任务
        guard let task = try await NotifyTaskModel.query(on: req.db)
            .filter(\.$secret == notifyReq.secret)
            .filter(\.$isActive == true)
            .with(\.$channelInstances)
            .first() else {
            return NotifyResponse(success: false, message: "无效的secret或任务未激活")
        }
        guard !task.channelInstances.isEmpty else {
            return NotifyResponse(success: false, message: "未关联任何通知渠道")
        }
        var successCount = 0
        var failCount = 0
        var lastError: String = ""
        for instanceModel in task.channelInstances {
            let channel = Channel(rawValue: instanceModel.channelType)
            guard let channel = channel else { continue }
            let instance = channel.instance(config: instanceModel.configString)
            do {
                try await instance.send(req: req, title: notifyReq.title, message: notifyReq.content)
                req.logger.info("通知发送成功: \(instanceModel.name)")
                successCount += 1
            } catch {
                req.logger.error("通知发送失败: \(instanceModel.name)，错误: \(error)")
                failCount += 1
                lastError = error.localizedDescription
            }
        }
        if successCount > 0 {
            return NotifyResponse(success: true, message: "发送成功，成功: \(successCount)，失败: \(failCount)")
        } else {
            return NotifyResponse(success: false, message: "全部发送失败: \(lastError)")
        }
    }
} 
